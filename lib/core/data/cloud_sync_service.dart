import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/cart/data/firestore_cart_repository.dart';
import '../../features/cart/presentation/cart_providers.dart';
import '../../features/crop_doctor/data/firestore_scan_quota_store.dart';
import '../../features/crop_doctor/data/firestore_scan_repository.dart';
import '../../features/crop_doctor/domain/scan_quota.dart';
import '../../features/crop_doctor/presentation/crop_doctor_providers.dart';
import '../../features/mandi/data/firestore_price_alert_repository.dart';
import '../../features/mandi/domain/price_alert_evaluator.dart';
import '../../features/orders/data/firestore_order_repository.dart';
import '../../features/orders/presentation/orders_providers.dart';
import '../../features/profile/data/firestore_profile_repository.dart';
import '../../features/profile/presentation/farm_profile_provider.dart';
import '../../features/profile/presentation/plan_providers.dart';
import '../../features/scheduler/data/firestore_spray_schedule_repository.dart';
import '../../features/scheduler/domain/spray_scheduler_service.dart';
import '../../features/scheduler/presentation/scheduler_providers.dart';
import '../l10n/locale_provider.dart';
import 'firestore_providers.dart';
import 'local_to_cloud_migrator.dart';

/// Diagnostic summary of cloud sync state shown on the debug data screen.
@immutable
class CloudSyncStatus {
  const CloudSyncStatus({
    required this.isSignedIn,
    required this.isMigrated,
    this.lastOutcome,
  });

  final bool isSignedIn;
  final bool isMigrated;
  final CloudMigrationOutcome? lastOutcome;
}

/// Coordinates one-time local->Firestore migration, account-change cache reset,
/// and post-sign-in hydration.
class CloudSyncController extends Notifier<CloudSyncStatus> {
  String? _inFlightUid;
  Future<void>? _inFlightFuture;
  Future<void>? _pendingSwitchFuture;

  @override
  CloudSyncStatus build() {
    ref.listen<String?>(currentUidProvider, (prev, next) {
      if (prev != null && prev.trim().isNotEmpty && prev != next) {
        _pendingSwitchFuture = handleAccountSwitchOrSignOut(nextUid: next);
      } else if (next != null && next.trim().isNotEmpty && prev != next) {
        unawaited(syncForCurrentUser());
      }
    });

    final uid = ref.watch(currentUidProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final isSignedIn = uid != null && uid.trim().isNotEmpty;
    final isMigrated = LocalToCloudMigrator.isMigratedForUid(prefs, uid);
    return CloudSyncStatus(
      isSignedIn: isSignedIn,
      isMigrated: isMigrated,
    );
  }

  /// Waits for any triggered account-switch reload/sync to finish, or runs a
  /// non-migrating cloud sync for the active user if none has started yet.
  Future<void> waitForSwitchAndSync() async {
    final pendingSwitch = _pendingSwitchFuture;
    if (pendingSwitch != null) {
      await pendingSwitch;
      return;
    }
    final inFlight = _inFlightFuture;
    if (inFlight != null) {
      await inFlight;
      return;
    }
    await syncForCurrentUser(allowLocalMigration: false);
  }

  /// Disables legacy local migration and clears local/in-memory per-user caches
  /// BEFORE switching to another account or signing out.
  Future<void> prepareForUidChange() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final outgoingUid = ref.read(currentUidProvider);
    await LocalToCloudMigrator.disableLegacyLocalMigration(prefs);
    await LocalToCloudMigrator.clearPerUserLocalCaches(prefs);
    await ref.read(demoProProvider.notifier).clearForUid(outgoingUid);
    _resetInMemoryPerUserCaches();
  }

  Future<void> handleAccountSwitchOrSignOut({required String? nextUid}) async {
    try {
      await prepareForUidChange();
      if (!ref.mounted) return;
      if (nextUid == null || nextUid.trim().isNotEmpty == false) {
        state = const CloudSyncStatus(isSignedIn: false, isMigrated: false);
        return;
      }
      await syncForCurrentUser(allowLocalMigration: false);
    } finally {
      _pendingSwitchFuture = null;
    }
  }

  void _resetInMemoryPerUserCaches() {
    ref.read(cloudUserPlanProvider.notifier).setPlan(SubscriptionPlan.free);

    final profileRepo = ref.read(profileRepositoryProvider);
    if (profileRepo is FirestoreProfileRepository) {
      profileRepo.resetCache();
    }
    final cartRepo = ref.read(cartRepositoryProvider);
    if (cartRepo is FirestoreCartRepository) {
      cartRepo.resetCache();
    }
    final orderRepo = ref.read(orderRepositoryProvider);
    if (orderRepo is FirestoreOrderRepository) {
      orderRepo.resetCache();
    }
    final scheduleRepo = ref.read(sprayScheduleRepositoryProvider);
    if (scheduleRepo is FirestoreSprayScheduleRepository) {
      scheduleRepo.resetCache();
    }
    final alertRepo = ref.read(priceAlertRepositoryProvider);
    if (alertRepo is FirestorePriceAlertRepository) {
      alertRepo.resetCache();
    }
    final scanRepo = ref.read(scanRepositoryProvider);
    if (scanRepo is FirestoreScanRepository) {
      scanRepo.resetCache();
    }
    final quotaStore = ref.read(scanQuotaStoreProvider);
    if (quotaStore is FirestoreScanQuotaStore) {
      quotaStore.resetCache();
    }
    ref.invalidate(lastDeliveryAddressProvider);
  }

  Future<void> syncForCurrentUser({bool allowLocalMigration = true}) {
    final uid = ref.read(currentUidProvider);
    final firestore = ref.read(firebaseFirestoreProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    if (uid == null || uid.trim().isEmpty || firestore == null) {
      return Future<void>.value();
    }
    if (_inFlightUid == uid && _inFlightFuture != null) {
      return _inFlightFuture!;
    }
    _inFlightUid = uid;
    final future = _runSyncForUser(
      uid,
      firestore,
      prefs,
      allowLocalMigration: allowLocalMigration,
    );
    _inFlightFuture = future;
    return future;
  }

  Future<void> _runSyncForUser(
    String uid,
    FirebaseFirestore firestore,
    SharedPreferences? prefs, {
    required bool allowLocalMigration,
  }) async {
    try {
      CloudMigrationOutcome? outcome;
      if (prefs != null) {
        if (!allowLocalMigration ||
            LocalToCloudMigrator.isLegacyLocalMigrationDisabled(prefs)) {
          await prefs.setBool(LocalToCloudMigrator.storageKeyForUid(uid), true);
          outcome = CloudMigrationOutcome.nothingToMigrate;
        } else {
          final migrator = LocalToCloudMigrator(
            firestore: firestore,
            preferences: prefs,
            uid: uid,
            documentsDirectoryProvider: ref.read(cropDoctorDocumentsDirProvider),
            now: ref.read(cropDoctorNowProvider),
          );
          outcome = await migrator.migrateIfNeeded();
        }
      }

      if (!ref.mounted) return;
      await Future.wait(<Future<void>>[
        ref.read(farmProfileProvider.notifier).reload(),
        ref.read(sprayTasksProvider.notifier).reload(),
        ref.read(rescheduleEventsProvider.notifier).reload(),
        ref.read(priceAlertsProvider.notifier).reload(),
        ref.read(cartProvider.notifier).reload(),
        ref.read(ordersProvider.notifier).reload(),
        ref.read(scanRecordsProvider.notifier).reload(),
        ref.read(scanQuotaProvider.notifier).hydrate(),
      ]);

      if (!ref.mounted) return;
      await ref.read(priceAlertEvaluatorProvider).evaluateAll();
      if (!ref.mounted) return;
      await ref.read(spraySchedulerServiceProvider).evaluateReschedules();

      if (!ref.mounted) return;
      state = CloudSyncStatus(
        isSignedIn: true,
        isMigrated: LocalToCloudMigrator.isMigratedForUid(prefs, uid),
        lastOutcome: outcome,
      );
    } finally {
      if (_inFlightUid == uid) {
        _inFlightUid = null;
        _inFlightFuture = null;
      }
    }
  }
}

final cloudSyncControllerProvider =
    NotifierProvider<CloudSyncController, CloudSyncStatus>(
      CloudSyncController.new,
    );
