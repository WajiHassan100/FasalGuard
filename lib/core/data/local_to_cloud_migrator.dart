import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/cart/data/cart_firestore_mapper.dart';
import '../../features/cart/data/cart_repository.dart';
import '../../features/crop_doctor/data/local_scan_repository.dart';
import '../../features/crop_doctor/data/scan_firestore_mapper.dart';
import '../../features/crop_doctor/domain/scan_quota.dart';
import '../../features/mandi/data/price_alert_firestore_mapper.dart';
import '../../features/mandi/data/price_alert_repository.dart';
import '../../features/orders/data/order_firestore_mapper.dart';
import '../../features/orders/data/order_repository.dart';
import '../../features/profile/data/profile_firestore_mapper.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/scheduler/data/scheduler_firestore_mappers.dart';
import '../../features/scheduler/data/spray_schedule_repository.dart';
import '../../features/scheduler/domain/reschedule_event.dart';
import '../constants/app_constants.dart';
import 'firestore_paths.dart';

/// Outcome reported by [LocalToCloudMigrator.migrateIfNeeded].
enum CloudMigrationOutcome {
  alreadyMigrated,
  nothingToMigrate,
  skippedCloudHasData,
  migrated,
  deferredError,
}

/// One-time local-to-Firestore uploader scoped to a signed-in Firebase [uid].
///
/// Leaves local SharedPreferences data untouched as a safety backup, batches
/// writes cleanly under Firestore's 500-operation limit, and marks
/// `migratedToCloudV1` per UID only once the cloud commit completes cleanly.
class LocalToCloudMigrator {
  LocalToCloudMigrator({
    required this.firestore,
    required this.preferences,
    required this.uid,
    Future<Directory> Function()? documentsDirectoryProvider,
    DateTime Function()? now,
    this.ioTimeout = const Duration(seconds: 12),
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _now = now ?? DateTime.now;

  final FirebaseFirestore firestore;
  final SharedPreferences preferences;
  final String uid;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final DateTime Function() _now;
  final Duration ioTimeout;

  static String storageKeyForUid(String uid) =>
      '${AppStorageKeys.migratedToCloudV1Prefix}$uid';

  static bool isMigratedForUid(SharedPreferences? prefs, String? uid) {
    if (prefs == null || uid == null || uid.trim().isEmpty) return false;
    return prefs.getBool(storageKeyForUid(uid)) ?? false;
  }

  static bool isLegacyLocalMigrationDisabled(SharedPreferences? prefs) {
    return prefs?.getBool(AppStorageKeys.legacyLocalMigrationDisabled) ?? false;
  }

  /// Disables one-time legacy SharedPreferences migration permanently after any
  /// account switch or sign-out so an abandoned session's local cache can
  /// never copy into another account.
  static Future<void> disableLegacyLocalMigration(
    SharedPreferences? prefs,
  ) async {
    await prefs?.setBool(AppStorageKeys.legacyLocalMigrationDisabled, true);
  }

  /// Clears un-scoped legacy per-user keys from SharedPreferences on UID change.
  static Future<void> clearPerUserLocalCaches(SharedPreferences? prefs) async {
    if (prefs == null) return;
    await prefs.remove(AppStorageKeys.farmProfile);
    await prefs.remove(AppStorageKeys.sprayTasks);
    await prefs.remove(AppStorageKeys.sprayRescheduleLog);
    await prefs.remove(AppStorageKeys.priceAlerts);
    await prefs.remove(AppStorageKeys.cartItems);
    await prefs.remove(AppStorageKeys.demoOrders);
    await prefs.remove(AppStorageKeys.lastDeliveryAddress);
    await prefs.remove(AppStorageKeys.scanRecords);
    await prefs.remove(AppStorageKeys.scanMonthlyQuota);
  }

  Future<CloudMigrationOutcome> migrateIfNeeded() async {
    if (uid.trim().isEmpty) return CloudMigrationOutcome.deferredError;

    final flagKey = storageKeyForUid(uid);
    if (preferences.getBool(flagKey) == true) {
      return CloudMigrationOutcome.alreadyMigrated;
    }
    if (isLegacyLocalMigrationDisabled(preferences)) {
      await preferences.setBool(flagKey, true);
      return CloudMigrationOutcome.nothingToMigrate;
    }

    final currentTime = _now();
    final localProfile = SharedPreferencesProfileRepository(preferences).loadProfile();
    final schedulerLocal = SharedPreferencesSprayScheduleRepository(preferences);
    final localTasks = schedulerLocal.readTasksSync();
    final localEvents = schedulerLocal
        .readEventsSync()
        .take(RescheduleEvent.maxLogEntries)
        .toList(growable: false);
    final localAlerts = SharedPreferencesPriceAlertRepository(preferences).readSync();
    final localCart = SharedPreferencesCartRepository(preferences).loadItems();
    final localOrders = SharedPreferencesOrderRepository(preferences).loadOrders();
    final localScans = await LocalScanRepository(
      preferences: preferences,
      documentsDirectoryProvider: _documentsDirectoryProvider,
    ).getAll();
    final localQuotaStatus = ScanQuotaStore(preferences: preferences).readStatus(
      plan: SubscriptionPlan.free,
      now: currentTime,
    );

    final hasLocalData =
        localProfile != null ||
        localTasks.isNotEmpty ||
        localEvents.isNotEmpty ||
        localAlerts.isNotEmpty ||
        localCart.isNotEmpty ||
        localOrders.isNotEmpty ||
        localScans.isNotEmpty ||
        localQuotaStatus.usedThisMonth > 0;

    if (!hasLocalData) {
      await preferences.setBool(flagKey, true);
      return CloudMigrationOutcome.nothingToMigrate;
    }

    try {
      final cloudUserDoc = await firestore
          .doc(FirestorePaths.userDoc(uid))
          .get()
          .timeout(ioTimeout);

      final cloudData = cloudUserDoc.data();
      final hasCloudProfile =
          cloudUserDoc.exists && cloudData != null && cloudData['profile'] != null;
      if (hasCloudProfile) {
        await preferences.setBool(flagKey, true);
        return CloudMigrationOutcome.skippedCloudHasData;
      }

      final ops = <void Function(WriteBatch batch)>[];

      if (localProfile != null) {
        final userRef = firestore.doc(FirestorePaths.userDoc(uid));
        final payload = ProfileFirestoreMapper.profileToFirestore(
          localProfile,
          updatedAt: currentTime,
        );
        ops.add(
          (batch) => batch.set(userRef, payload, SetOptions(merge: true)),
        );
      }

      for (final task in localTasks) {
        final ref = firestore.doc(FirestorePaths.sprayTaskDoc(uid, task.id));
        final payload = SchedulerFirestoreMappers.taskToFirestore(task);
        ops.add((batch) => batch.set(ref, payload));
      }

      for (final event in localEvents) {
        final eventId = SchedulerFirestoreMappers.eventDocumentId(event);
        final ref = firestore.doc(FirestorePaths.rescheduleEventDoc(uid, eventId));
        final payload = SchedulerFirestoreMappers.eventToFirestore(event);
        ops.add((batch) => batch.set(ref, payload));
      }

      for (final alert in localAlerts) {
        final ref = firestore.doc(FirestorePaths.priceAlertDoc(uid, alert.id));
        final payload = PriceAlertFirestoreMapper.toFirestore(alert);
        ops.add((batch) => batch.set(ref, payload));
      }

      for (final item in localCart) {
        final ref = firestore.doc(FirestorePaths.cartItemDoc(uid, item.productId));
        final payload = CartFirestoreMapper.toFirestore(item);
        ops.add((batch) => batch.set(ref, payload));
      }

      for (final order in localOrders) {
        final ref = firestore.doc(FirestorePaths.orderDoc(uid, order.id));
        final payload = OrderFirestoreMapper.toFirestore(order);
        ops.add((batch) => batch.set(ref, payload));
      }

      for (final scan in localScans) {
        final ref = firestore.doc(FirestorePaths.scanDoc(uid, scan.id));
        final payload = ScanFirestoreMapper.toFirestore(scan);
        ops.add((batch) => batch.set(ref, payload));
      }

      // Commit deterministic writes cleanly in chunks strictly under 500 ops.
      const maxBatchOps = 450;
      for (var i = 0; i < ops.length; i += maxBatchOps) {
        final batch = firestore.batch();
        final end = (i + maxBatchOps < ops.length) ? i + maxBatchOps : ops.length;
        for (var j = i; j < end; j++) {
          ops[j](batch);
        }
        await batch.commit().timeout(ioTimeout);
      }

      // Preserve existing free-month quota strictly within security rule step (+1).
      if (localQuotaStatus.usedThisMonth > 0) {
        final quotaRef = firestore.doc(FirestorePaths.scanQuotaDoc(uid));
        final existingQuota = await quotaRef.get().timeout(ioTimeout);
        if (!existingQuota.exists) {
          final targetUsed = localQuotaStatus.usedThisMonth.clamp(
            0,
            FirestorePaths.freeMonthlyScanLimit,
          );
          for (var step = 1; step <= targetUsed; step++) {
            await quotaRef
                .set(<String, dynamic>{
                  'month': localQuotaStatus.monthKey,
                  'used': step,
                  'schemaVersion': FirestorePaths.schemaVersion,
                })
                .timeout(ioTimeout);
          }
        }
      }

      await preferences.setBool(flagKey, true);
      return CloudMigrationOutcome.migrated;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[CloudMigration] deferred (${e.runtimeType})');
      }
      return CloudMigrationOutcome.deferredError;
    }
  }
}
