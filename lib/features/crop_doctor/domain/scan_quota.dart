import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../weather/domain/karachi_time.dart';
import 'diagnosis_rules.dart';

/// Subscription tier controlling Crop Doctor monthly scan allowance (UI added in M11).
enum SubscriptionPlan { free, pro }

/// Snapshot of monthly AI scan usage anchored to the Asia/Karachi calendar month.
@immutable
class ScanQuotaStatus {
  const ScanQuotaStatus({
    required this.plan,
    required this.usedThisMonth,
    required this.monthKey,
    this.monthlyLimit = DiagnosisRules.freeMonthlyScanLimit,
  });

  final SubscriptionPlan plan;
  final int usedThisMonth;
  final String monthKey;
  final int monthlyLimit;

  bool get isUnlimited => plan == SubscriptionPlan.pro;

  int get remaining =>
      isUnlimited ? monthlyLimit : (monthlyLimit - usedThisMonth).clamp(0, monthlyLimit);

  bool get canScan => isUnlimited || remaining > 0;
}

/// Manages monthly scan consumption in local persistence.
///
/// NOTE: This local counter can be reset by clearing app data and is planned
/// to move to backend enforcement in a later live-data module (L1).
class ScanQuotaStore {
  const ScanQuotaStore({
    required this.preferences,
    this.monthlyLimit = DiagnosisRules.freeMonthlyScanLimit,
  });

  final SharedPreferences? preferences;
  final int monthlyLimit;

  static String monthKeyFor(DateTime instant) {
    final wall = KarachiTime.wallClock(instant);
    final month = wall.month.toString().padLeft(2, '0');
    return '${wall.year}-$month';
  }

  ScanQuotaStatus readStatus({
    required SubscriptionPlan plan,
    SubscriptionPlan? cloudPlan,
    required DateTime now,
  }) {
    final currentMonthKey = monthKeyFor(now);
    final used = _readUsedCountForMonth(currentMonthKey);
    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: used,
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  /// Records one consumed diagnosis call for the active Asia/Karachi month.
  Future<ScanQuotaStatus> incrementUsed({
    required SubscriptionPlan plan,
    SubscriptionPlan? cloudPlan,
    required DateTime now,
  }) async {
    final currentMonthKey = monthKeyFor(now);
    final currentUsed = _readUsedCountForMonth(currentMonthKey);
    final nextUsed = currentUsed + 1;
    await preferences?.setString(
      AppStorageKeys.scanMonthlyQuota,
      jsonEncode(<String, Object>{
        'monthKey': currentMonthKey,
        'used': nextUsed,
      }),
    );
    return ScanQuotaStatus(
      plan: plan,
      usedThisMonth: nextUsed,
      monthKey: currentMonthKey,
      monthlyLimit: monthlyLimit,
    );
  }

  int _readUsedCountForMonth(String expectedMonthKey) {
    final raw = preferences?.getString(AppStorageKeys.scanMonthlyQuota);
    if (raw == null || raw.isEmpty) return 0;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return 0;
      if (decoded['monthKey'] != expectedMonthKey) return 0;
      final used = decoded['used'];
      if (used is! int || used < 0) return 0;
      return used;
    } catch (_) {
      return 0;
    }
  }
}
