import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../crop_doctor/domain/scan_quota.dart';
import 'farm_profile_provider.dart';

/// Effective subscription tier combining the immutable server-side `plan`
/// (`users/{uid}.plan`) with the local per-account Demo Pro toggle.
@immutable
class EffectiveUserPlan {
  const EffectiveUserPlan({
    required this.cloudPlan,
    required this.isDemoPro,
  });

  final SubscriptionPlan cloudPlan;
  final bool isDemoPro;

  bool get isCloudPro => cloudPlan == SubscriptionPlan.pro;

  bool get isDemoProActive => !isCloudPro && isDemoPro;

  SubscriptionPlan get effectivePlan =>
      (isCloudPro || isDemoPro) ? SubscriptionPlan.pro : SubscriptionPlan.free;

  bool get isUnlimited => effectivePlan == SubscriptionPlan.pro;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is EffectiveUserPlan &&
            other.cloudPlan == cloudPlan &&
            other.isDemoPro == isDemoPro);
  }

  @override
  int get hashCode => Object.hash(cloudPlan, isDemoPro);
}

/// Persists a device-local Demo Pro flag scoped per signed-in UID in
/// [SharedPreferences] so account switching starts clean and never writes to
/// the immutable cloud `plan` field.
class DemoProController extends Notifier<bool> {
  static String scopeKeyForUid(String? uid) {
    final trimmed = uid?.trim();
    return (trimmed == null || trimmed.isEmpty) ? 'anonymous' : trimmed;
  }

  static String storageKeyForUid(String? uid) =>
      '${AppStorageKeys.demoProPrefix}${scopeKeyForUid(uid)}';

  static String quotaStorageKeyForUid(String? uid) =>
      '${AppStorageKeys.scanDemoProQuotaPrefix}${scopeKeyForUid(uid)}';

  @override
  bool build() {
    final uid = ref.watch(currentUidProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getBool(storageKeyForUid(uid)) ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final uid = ref.read(currentUidProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    state = enabled;
    if (prefs == null) return;
    final key = storageKeyForUid(uid);
    if (enabled) {
      await prefs.setBool(key, true);
    } else {
      await prefs.remove(key);
    }
  }

  /// Clears stored Demo Pro state and local Demo Pro scan display count for
  /// [uid] when switching accounts or signing out.
  Future<void> clearForUid(String? uid) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final currentScope = scopeKeyForUid(ref.read(currentUidProvider));
    final targetScope = scopeKeyForUid(uid);
    if (targetScope == currentScope) {
      state = false;
    }
    if (prefs == null) return;
    await prefs.remove(storageKeyForUid(uid));
    await prefs.remove(quotaStorageKeyForUid(uid));
  }
}

final demoProProvider = NotifierProvider<DemoProController, bool>(
  DemoProController.new,
);

/// Combines server `users/{uid}.plan` and device-local [demoProProvider].
final effectiveUserPlanProvider = Provider<EffectiveUserPlan>((ref) {
  final cloudPlan = ref.watch(cloudUserPlanProvider);
  final isDemoPro = ref.watch(demoProProvider);
  return EffectiveUserPlan(cloudPlan: cloudPlan, isDemoPro: isDemoPro);
});
