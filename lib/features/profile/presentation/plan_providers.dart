import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../crop_doctor/domain/scan_quota.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/payment_verification.dart';
import '../domain/plan_pricing.dart';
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

/// Outcome returned when submitting a JazzCash / EasyPaisa Pro upgrade request.
@immutable
class ProUpgradeSubmitResult {
  const ProUpgradeSubmitResult.ok(this.record) : errorMessage = null;
  const ProUpgradeSubmitResult.error(this.errorMessage) : record = null;

  final PaymentVerificationRecord? record;
  final String? errorMessage;

  bool get isOk => record != null && errorMessage == null;
}

/// Manages the farmer's latest JazzCash / EasyPaisa Pro upgrade verification
/// request across local cache and Cloud Firestore (`payment_verifications`).
class ProUpgradeController extends Notifier<PaymentVerificationRecord?> {
  static String storageKeyForUid(String? uid) =>
      '${AppStorageKeys.proUpgradeRequestPrefix}${DemoProController.scopeKeyForUid(uid)}';

  @override
  PaymentVerificationRecord? build() {
    final uid = ref.watch(currentUidProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    if (uid != null &&
        uid.trim().isNotEmpty &&
        ref.watch(firebaseFirestoreProvider) != null) {
      Future.microtask(refreshFromCloud);
    }
    final raw = prefs?.getString(storageKeyForUid(uid));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final parsed = PaymentVerificationRecord.fromJson(decoded);
        return parsed.orderId.isEmpty ? null : parsed;
      }
    } catch (_) {
      // Ignore corrupt local cache safely.
    }
    return null;
  }

  Future<void> _persistLocal(String? uid, PaymentVerificationRecord record) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    await prefs.setString(
      storageKeyForUid(uid),
      jsonEncode(record.toJson()),
    );
  }

  /// Submits a pending `Rs. 299` Pro upgrade verification request to Firestore.
  Future<ProUpgradeSubmitResult> submitRequest({
    required PaymentMethod method,
  }) async {
    if (!method.requiresManualVerification) {
      return const ProUpgradeSubmitResult.error('invalid_method');
    }
    final uid = ref.read(currentUidProvider)?.trim() ?? '';
    final effectiveUid = uid.isEmpty ? 'local_guest' : uid;
    final cityId = ref.read(farmProfileProvider)?.cityId ?? 'pakistan';
    final requestId = generateOrderId().replaceFirst('FG-', 'PRO-');
    final record = PaymentVerificationRecord.forProPlan(
      requestId: requestId,
      userUid: effectiveUid,
      paymentMethod: method,
      amountPkr: PlanPricing.plannedProMonthlyPkr,
      city: cityId,
      createdAt: DateTime.now().toUtc(),
    );

    final firestore = ref.read(firebaseFirestoreProvider);
    if (firestore != null && uid.isNotEmpty) {
      try {
        await firestore
            .doc(FirestorePaths.paymentVerificationDoc(record.orderId))
            .set(record.toFirestore())
            .timeout(const Duration(seconds: 10));
      } catch (e) {
        return ProUpgradeSubmitResult.error('$e');
      }
    }

    state = record;
    await _persistLocal(uid.isEmpty ? null : uid, record);
    return ProUpgradeSubmitResult.ok(record);
  }

  /// Refreshes the user's Pro payment status and reloads cloud subscription tier.
  Future<void> refreshFromCloud() async {
    final uid = ref.read(currentUidProvider)?.trim();
    final firestore = ref.read(firebaseFirestoreProvider);
    if (uid == null || uid.isEmpty || firestore == null) return;

    await ref.read(farmProfileProvider.notifier).reload();
    if (!ref.mounted) return;

    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore
          .collection(FirestorePaths.paymentVerificationsCollection)
          .where('userUid', isEqualTo: uid),
    );
    if (!ref.mounted) return;

    final proRequests = <PaymentVerificationRecord>[];
    for (final doc in snap.docs) {
      final parsed = PaymentVerificationRecord.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null && parsed.isProPlan) {
        proRequests.add(parsed);
      }
    }
    if (proRequests.isEmpty) return;

    proRequests.sort((a, b) => b.placedAt.compareTo(a.placedAt));
    final latest = proRequests.first;
    state = latest;
    await _persistLocal(uid, latest);
  }
}

final proUpgradeRequestProvider =
    NotifierProvider<ProUpgradeController, PaymentVerificationRecord?>(
  ProUpgradeController.new,
);
