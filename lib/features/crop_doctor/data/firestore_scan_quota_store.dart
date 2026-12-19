import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../domain/scan_quota.dart';

/// Cloud Firestore implementation of [ScanQuotaStore] backed by
/// `users/{uid}/meta/scanQuota`.
///
/// Enforces the exact server-side rule constraints:
/// - `month` is `YYYY-MM` in Asia/Karachi.
/// - Same month increments by strictly `+1` and never decreases.
/// - Free plan cannot write `used > monthlyLimit`.
/// - When Demo Pro is enabled over a Free cloud plan, Firestore is advanced at
///   most up to `monthlyLimit` and scans beyond `monthlyLimit` are counted
///   locally so server rules are never violated.
class FirestoreScanQuotaStore implements ScanQuotaStore {
  FirestoreScanQuotaStore({
    required this.firestore,
    required this.readUid,
    this.preferences,
    this.monthlyLimit = FirestorePaths.freeMonthlyScanLimit,
  });

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  @override
  final SharedPreferences? preferences;
  final UidScopeTracker _uidScope = UidScopeTracker();

  @override
  final int monthlyLimit;

  String? _cachedMonthKey;
  int _cachedUsed = 0;
  int _epoch = 0;
  int _inFlightWrites = 0;
  final Map<String, ({String monthKey, int used})> _demoUsedFallback =
      <String, ({String monthKey, int used})>{};

  void resetCache() {
    _epoch += 1;
    _inFlightWrites = 0;
    _cachedMonthKey = null;
    _cachedUsed = 0;
    _demoUsedFallback.clear();
  }

  void _syncScope() {
    if (_uidScope.didChange(readUid())) {
      resetCache();
    }
  }

  static String _scopeKey(String? uid) {
    final trimmed = uid?.trim();
    return (trimmed == null || trimmed.isEmpty) ? 'anonymous' : trimmed;
  }

  static String _demoLocalKey(String? uid) =>
      '${AppStorageKeys.scanDemoProQuotaPrefix}${_scopeKey(uid)}';

  int _readDemoLocalUsed(String monthKey, String? uid) {
    final prefs = preferences;
    if (prefs == null) {
      final entry = _demoUsedFallback[_scopeKey(uid)];
      if (entry != null && entry.monthKey == monthKey) {
        return entry.used;
      }
      return 0;
    }
    final raw = prefs.getString(_demoLocalKey(uid));
    if (raw == null || raw.isEmpty) return 0;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return 0;
      if (decoded['monthKey'] != monthKey) return 0;
      final used = decoded['used'];
      if (used is! int || used < 0) return 0;
      return used;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _writeDemoLocalUsed(
    String monthKey,
    int used,
    String? uid,
  ) async {
    final prefs = preferences;
    if (prefs == null) {
      _demoUsedFallback[_scopeKey(uid)] = (monthKey: monthKey, used: used);
      return;
    }
    await prefs.setString(
      _demoLocalKey(uid),
      jsonEncode(<String, Object>{
        'monthKey': monthKey,
        'used': used,
      }),
    );
  }

  int _resolvedUsed({
    required SubscriptionPlan plan,
    required SubscriptionPlan effectiveCloudPlan,
    required String currentMonthKey,
    required String? uid,
  }) {
    final cloudUsed = (_cachedMonthKey == currentMonthKey) ? _cachedUsed : 0;
    if (plan == SubscriptionPlan.pro &&
        effectiveCloudPlan == SubscriptionPlan.free) {
      return math.max(cloudUsed, _readDemoLocalUsed(currentMonthKey, uid));
    }
    return cloudUsed;
  }

  String _requireUid(String operation) {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      throw NotSignedIn(operation);
    }
    return uid;
  }

  static final RegExp _monthRegex = RegExp(r'^\d{4}-\d{2}$');

  /// Hydrates quota counter from Firestore (or offline cache) for [now].
  Future<ScanQuotaStatus> hydrate({
    required SubscriptionPlan plan,
    SubscriptionPlan? cloudPlan,
    required DateTime now,
  }) async {
    _syncScope();
    final effectiveCloudPlan = cloudPlan ?? plan;
    final uid = readUid();
    final currentMonthKey = ScanQuotaStore.monthKeyFor(now);
    if (uid == null || uid.trim().isEmpty) {
      return ScanQuotaStatus(
        plan: plan,
        usedThisMonth: 0,
        monthKey: currentMonthKey,
        monthlyLimit: monthlyLimit,
      );
    }

    if (_inFlightWrites > 0) {
      return readStatus(
        plan: plan,
        cloudPlan: effectiveCloudPlan,
        now: now,
      );
    }

    final startEpoch = _epoch;
    final snap = await FirestoreSyncHelper.getDocCacheSafe(
      firestore.doc(FirestorePaths.scanQuotaDoc(uid)),
    );
    if (startEpoch != _epoch || snap == null) {
      return readStatus(
        plan: plan,
        cloudPlan: effectiveCloudPlan,
        now: now,
      );
    }

    final data = snap.data();
    var resolvedUsed = 0;
    if (data != null && FirestoreSyncHelper.isSupportedSchema(data)) {
      final rawMonth = data['month'];
      final rawUsed = data['used'];
      if (rawMonth is String &&
          _monthRegex.hasMatch(rawMonth) &&
          rawUsed is int &&
          rawUsed >= 0) {
        if (rawMonth == currentMonthKey) {
          resolvedUsed = rawUsed;
        }
      } else if (kDebugMode) {
        debugPrint('[FirestoreQuota] ignored malformed scanQuota payload');
      }
    }

    _cachedMonthKey = currentMonthKey;
    _cachedUsed = resolvedUsed;
    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: _resolvedUsed(
        plan: plan,
        effectiveCloudPlan: effectiveCloudPlan,
        currentMonthKey: currentMonthKey,
        uid: uid,
      ),
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  @override
  ScanQuotaStatus readStatus({
    required SubscriptionPlan plan,
    SubscriptionPlan? cloudPlan,
    required DateTime now,
  }) {
    _syncScope();
    final effectiveCloudPlan = cloudPlan ?? plan;
    final uid = readUid();
    final currentMonthKey = ScanQuotaStore.monthKeyFor(now);
    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: _resolvedUsed(
        plan: plan,
        effectiveCloudPlan: effectiveCloudPlan,
        currentMonthKey: currentMonthKey,
        uid: uid,
      ),
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  @override
  Future<ScanQuotaStatus> incrementUsed({
    required SubscriptionPlan plan,
    SubscriptionPlan? cloudPlan,
    required DateTime now,
  }) async {
    final uid = _requireUid('crop_doctor.incrementQuota');
    final effectiveCloudPlan = cloudPlan ?? plan;
    final currentMonthKey = ScanQuotaStore.monthKeyFor(now);
    final currentCloudUsed =
        (_cachedMonthKey == currentMonthKey) ? _cachedUsed : 0;

    // Never send an invalid free-plan increment > monthlyLimit to Firestore rules.
    if (plan == SubscriptionPlan.free && currentCloudUsed >= monthlyLimit) {
      return ScanQuotaStatus(
        plan: plan,
        usedThisMonth: currentCloudUsed,
        monthKey: currentMonthKey,
        monthlyLimit: monthlyLimit,
      );
    }

    final isDemoPro = plan == SubscriptionPlan.pro &&
        effectiveCloudPlan == SubscriptionPlan.free;
    if (isDemoPro) {
      final currentDisplayed = math.max(
        currentCloudUsed,
        _readDemoLocalUsed(currentMonthKey, uid),
      );
      final nextDisplayed = currentDisplayed + 1;
      await _writeDemoLocalUsed(currentMonthKey, nextDisplayed, uid);

      // Keep cloud quota in sync up to monthlyLimit; skip Firestore writes above
      // monthlyLimit because server rules reject used > 5 for free accounts.
      if (currentCloudUsed < monthlyLimit) {
        _dispatchCloudIncrement(
          uid: uid,
          currentMonthKey: currentMonthKey,
          nextUsed: currentCloudUsed + 1,
        );
      }

      return ScanQuotaStatus(
        plan: plan,
        usedThisMonth: nextDisplayed,
        monthKey: currentMonthKey,
        monthlyLimit: monthlyLimit,
      );
    }

    final nextUsed = currentCloudUsed + 1;
    _dispatchCloudIncrement(
      uid: uid,
      currentMonthKey: currentMonthKey,
      nextUsed: nextUsed,
    );

    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: nextUsed,
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  void _dispatchCloudIncrement({
    required String uid,
    required String currentMonthKey,
    required int nextUsed,
  }) {
    _epoch += 1;
    _cachedMonthKey = currentMonthKey;
    _cachedUsed = nextUsed;

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await firestore.doc(FirestorePaths.scanQuotaDoc(uid)).set(
            <String, dynamic>{
              'month': currentMonthKey,
              'used': nextUsed,
              'schemaVersion': FirestorePaths.schemaVersion,
            },
          );
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'crop_doctor.incrementQuota',
    );
  }
}
