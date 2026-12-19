import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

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
class FirestoreScanQuotaStore implements ScanQuotaStore {
  FirestoreScanQuotaStore({
    required this.firestore,
    required this.readUid,
    this.monthlyLimit = FirestorePaths.freeMonthlyScanLimit,
  });

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final UidScopeTracker _uidScope = UidScopeTracker();

  @override
  final int monthlyLimit;

  String? _cachedMonthKey;
  int _cachedUsed = 0;
  int _epoch = 0;
  int _inFlightWrites = 0;

  void resetCache() {
    _epoch += 1;
    _inFlightWrites = 0;
    _cachedMonthKey = null;
    _cachedUsed = 0;
  }

  void _syncScope() {
    if (_uidScope.didChange(readUid())) {
      resetCache();
    }
  }

  @override
  Never get preferences => throw UnsupportedError(
    'FirestoreScanQuotaStore does not expose SharedPreferences.',
  );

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
    required DateTime now,
  }) async {
    _syncScope();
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
      return readStatus(plan: plan, now: now);
    }

    final startEpoch = _epoch;
    final snap = await FirestoreSyncHelper.getDocCacheSafe(
      firestore.doc(FirestorePaths.scanQuotaDoc(uid)),
    );
    if (startEpoch != _epoch || snap == null) {
      return readStatus(plan: plan, now: now);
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
      usedThisMonth: resolvedUsed,
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  @override
  ScanQuotaStatus readStatus({
    required SubscriptionPlan plan,
    required DateTime now,
  }) {
    _syncScope();
    final currentMonthKey = ScanQuotaStore.monthKeyFor(now);
    final used = (_cachedMonthKey == currentMonthKey) ? _cachedUsed : 0;
    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: used,
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  @override
  Future<ScanQuotaStatus> incrementUsed({
    required SubscriptionPlan plan,
    required DateTime now,
  }) async {
    final uid = _requireUid('crop_doctor.incrementQuota');
    final currentMonthKey = ScanQuotaStore.monthKeyFor(now);
    final currentUsed =
        (_cachedMonthKey == currentMonthKey) ? _cachedUsed : 0;

    // Never send an invalid free-plan increment > monthlyLimit to Firestore rules.
    if (plan == SubscriptionPlan.free && currentUsed >= monthlyLimit) {
      return ScanQuotaStatus(
        plan: plan,
        usedThisMonth: currentUsed,
        monthKey: currentMonthKey,
        monthlyLimit: monthlyLimit,
      );
    }

    _epoch += 1;
    final nextUsed = currentUsed + 1;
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

    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: nextUsed,
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }
}
