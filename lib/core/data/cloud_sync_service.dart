import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/cart/presentation/cart_providers.dart';
import '../../features/crop_doctor/presentation/crop_doctor_providers.dart';
import '../../features/mandi/domain/price_alert_evaluator.dart';
import '../../features/orders/presentation/orders_providers.dart';
import '../../features/profile/presentation/farm_profile_provider.dart';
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

/// Coordinates one-time local->Firestore migration and post-sign-in hydration.
class CloudSyncController extends Notifier<CloudSyncStatus> {
  String? _inFlightUid;
  Future<void>? _inFlightFuture;

  @override
  CloudSyncStatus build() {
    final uid = ref.watch(currentUidProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final isSignedIn = uid != null && uid.trim().isNotEmpty;
    final isMigrated = LocalToCloudMigrator.isMigratedForUid(prefs, uid);
    return CloudSyncStatus(
      isSignedIn: isSignedIn,
      isMigrated: isMigrated,
    );
  }

  Future<void> syncForCurrentUser() {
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
    final future = _runSyncForUser(uid, firestore, prefs);
    _inFlightFuture = future;
    return future;
  }

  Future<void> _runSyncForUser(
    String uid,
    FirebaseFirestore firestore,
    SharedPreferences? prefs,
  ) async {
    try {
      CloudMigrationOutcome? outcome;
      if (prefs != null) {
        final migrator = LocalToCloudMigrator(
          firestore: firestore,
          preferences: prefs,
          uid: uid,
          documentsDirectoryProvider: ref.read(cropDoctorDocumentsDirProvider),
          now: ref.read(cropDoctorNowProvider),
        );
        outcome = await migrator.migrateIfNeeded();
      }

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

      await ref.read(priceAlertEvaluatorProvider).evaluateAll();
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
