import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/local_to_cloud_migrator.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/data/seed_validator.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/onboarding_redirect.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/cart/data/cart_repository.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/crop_doctor/data/local_scan_repository.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_quota.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/home/presentation/debug_data_screen.dart';
import 'package:fasalguard/features/mandi/data/price_alert_repository.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/orders/data/order_repository.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/profile/data/profile_repository.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/scheduler/data/spray_schedule_repository.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OfflineStubWeatherRepo implements WeatherRepository {
  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    throw const WeatherUnavailable(WeatherErrorReason.offline);
  }
}

class _FailingWriteBatch extends Fake implements WriteBatch {
  @override
  void set<T>(
    DocumentReference<T> document,
    T data, [
    SetOptions? options,
  ]) {}

  @override
  Future<void> commit() async {
    throw Exception('simulated offline failure');
  }
}

class _FailingCommitFirestore extends FakeFirebaseFirestore {
  @override
  WriteBatch batch() => _FailingWriteBatch();
}

class _RetryableStartupController extends FirebaseStartupController {
  _RetryableStartupController({required this.succeedOnRetry});

  final bool succeedOnRetry;
  int retryCalls = 0;

  @override
  FirebaseStartupStatus build() => const FirebaseStartupStatus(
        isInitialized: false,
        isAnonymousSignedIn: false,
        errorCode: 'network-request-failed',
      );

  @override
  Future<bool> retryAnonymousSignIn() async {
    retryCalls += 1;
    if (!succeedOnRetry) return false;
    state = const FirebaseStartupStatus(
      isInitialized: true,
      isAnonymousSignedIn: true,
      uid: 'uid_after_retry',
    );
    return true;
  }
}

void main() {
  const uid = 'uid_migrate_01';
  final now = DateTime.utc(2026, 6, 15, 10, 0);

  group('LocalToCloudMigrator', () {
    test('uploads local data once, preserves local backup, and is idempotent', () async {
      final tempDir = Directory.systemTemp.createTempSync('fg_migrate_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();

      await SharedPreferencesProfileRepository(prefs).saveProfile(
        FarmProfile(
          fullName: 'Hassan Raza',
          cityId: 'multan',
          landAcres: 4.0,
          crops: const ['wheat'],
          createdAt: now,
        ),
      );
      await SharedPreferencesSprayScheduleRepository(prefs).saveTasks([
        SprayTask(
          id: 'task_local_1',
          cropId: 'wheat',
          acres: 4.0,
          scheduledDate: now.add(const Duration(days: 1)),
          window: SprayWindowSlot.morning,
          status: SprayTaskStatus.scheduled,
          originalDate: now.add(const Duration(days: 1)),
          createdBy: SprayTaskSource.user,
          createdAt: now,
        ),
      ]);
      await SharedPreferencesSprayScheduleRepository(prefs).saveRescheduleEvents([
        RescheduleEvent(
          taskId: 'task_local_1',
          cropId: 'wheat',
          oldDate: now,
          newDate: now.add(const Duration(days: 1)),
          reason: RescheduleReason.rain,
          at: now,
        ),
      ]);
      await SharedPreferencesPriceAlertRepository(prefs).saveAll([
        PriceAlert(
          id: 'alert_local_1',
          cropId: 'wheat',
          cityId: 'multan',
          targetPrice: 3900,
          createdAt: now,
          status: PriceAlertStatus.active,
        ),
      ]);
      await SharedPreferencesCartRepository(prefs).saveItems([
        CartItem(productId: 'prod_1', quantity: 2, addedAt: now),
      ]);
      await SharedPreferencesOrderRepository(prefs).saveOrder(
        Order(
          id: 'FG-888999',
          placedAt: now,
          items: const [
            OrderLineSnapshot(
              productId: 'prod_1',
              names: LocalizedText(en: 'Spray', ur: 'سپرے', urLatn: 'Spray'),
              unitPricePkr: 1000,
              quantity: 2,
              source: CartItemSource.user,
            ),
          ],
          subtotal: 2000,
          deliveryFee: 150,
          total: 2150,
          deliveryAddress: 'Chak 7, Multan',
          city: 'Multan',
          contactPhoneMasked: '+92 3** ***0001',
        ),
      );
      final localScanRepo = LocalScanRepository(
        preferences: prefs,
        documentsDirectoryProvider: () async => tempDir,
      );
      final savedPhotoPath = await localScanRepo.savePhotoBytes(
        'scan_local_1',
        Uint8List.fromList([9, 8, 7]),
      );
      await localScanRepo.upsert(
        ScanRecord(
          id: 'scan_local_1',
          cropId: 'wheat',
          outcome: DiagnosisOutcome.healthy,
          label: 'healthy',
          confidence: 0.91,
          severity: DiagnosisSeverity.low,
          createdAt: now,
          photoPath: savedPhotoPath,
          planStatus: PlanStatus.notNeeded,
        ),
      );
      final quotaStore = ScanQuotaStore(preferences: prefs);
      await quotaStore.incrementUsed(plan: SubscriptionPlan.free, now: now);
      await quotaStore.incrementUsed(plan: SubscriptionPlan.free, now: now);
      await quotaStore.incrementUsed(plan: SubscriptionPlan.free, now: now);

      final migrator = LocalToCloudMigrator(
        firestore: firestore,
        preferences: prefs,
        uid: uid,
        documentsDirectoryProvider: () async => tempDir,
        now: () => now,
      );

      final firstOutcome = await migrator.migrateIfNeeded();
      expect(firstOutcome, CloudMigrationOutcome.migrated);
      expect(LocalToCloudMigrator.isMigratedForUid(prefs, uid), isTrue);

      final userDoc = await firestore.doc(FirestorePaths.userDoc(uid)).get();
      expect(userDoc.exists, isTrue);
      expect(
        (await firestore.collection(FirestorePaths.sprayTasks(uid)).get()).docs.length,
        1,
      );
      expect(
        (await firestore.collection(FirestorePaths.rescheduleEvents(uid)).get())
            .docs
            .length,
        1,
      );
      expect(
        (await firestore.collection(FirestorePaths.priceAlerts(uid)).get()).docs.length,
        1,
      );
      expect(
        (await firestore.collection(FirestorePaths.cartItems(uid)).get()).docs.length,
        1,
      );
      expect(
        (await firestore.collection(FirestorePaths.orders(uid)).get()).docs.length,
        1,
      );
      final scanDocs =
          await firestore.collection(FirestorePaths.scans(uid)).get();
      expect(scanDocs.docs.single.data().containsKey('photoPath'), isFalse);

      final quotaDoc =
          await firestore.doc(FirestorePaths.scanQuotaDoc(uid)).get();
      expect(quotaDoc.data()?['used'], 3);

      // Local SharedPreferences backup stays intact.
      expect(
        SharedPreferencesProfileRepository(prefs).loadProfile()?.fullName,
        'Hassan Raza',
      );
      expect(prefs.getString(AppStorageKeys.sprayTasks), isNotEmpty);

      // Re-running does not duplicate or re-upload.
      final secondOutcome = await migrator.migrateIfNeeded();
      expect(secondOutcome, CloudMigrationOutcome.alreadyMigrated);
    });

    test('skips when cloud profile exists, marks empty local state cleanly, and batches >450 ops', () async {
      SharedPreferences.setMockInitialValues({});
      final emptyPrefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();

      final emptyMigrator = LocalToCloudMigrator(
        firestore: firestore,
        preferences: emptyPrefs,
        uid: 'uid_empty',
        now: () => now,
      );
      expect(
        await emptyMigrator.migrateIfNeeded(),
        CloudMigrationOutcome.nothingToMigrate,
      );
      expect(LocalToCloudMigrator.isMigratedForUid(emptyPrefs, 'uid_empty'), isTrue);

      // Existing cloud profile must NOT be overwritten.
      SharedPreferences.setMockInitialValues({});
      final conflictPrefs = await SharedPreferences.getInstance();
      await SharedPreferencesProfileRepository(conflictPrefs).saveProfile(
        FarmProfile(
          fullName: 'Local Name',
          cityId: 'lahore',
          landAcres: 2,
          crops: const ['rice'],
          createdAt: now,
        ),
      );
      await firestore.doc(FirestorePaths.userDoc('uid_cloud_wins')).set({
        'profile': {
          'fullName': 'Cloud Name',
          'cityId': 'multan',
          'landAcres': 5.0,
          'crops': ['wheat'],
          'createdAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
          'schemaVersion': 1,
        },
        'schemaVersion': 1,
      });

      final conflictOutcome = await LocalToCloudMigrator(
        firestore: firestore,
        preferences: conflictPrefs,
        uid: 'uid_cloud_wins',
        now: () => now,
      ).migrateIfNeeded();
      expect(conflictOutcome, CloudMigrationOutcome.skippedCloudHasData);
      final keptProfile =
          (await firestore.doc(FirestorePaths.userDoc('uid_cloud_wins')).get())
              .data()?['profile'] as Map<String, dynamic>;
      expect(keptProfile['fullName'], 'Cloud Name');

      // Batch split > 450 ops stays strictly under Firestore 500 batch cap.
      SharedPreferences.setMockInitialValues({});
      final largePrefs = await SharedPreferences.getInstance();
      await SharedPreferencesSprayScheduleRepository(largePrefs).saveTasks(
        List<SprayTask>.generate(
          465,
          (i) => SprayTask(
            id: 'bulk_$i',
            cropId: 'wheat',
            acres: 2,
            scheduledDate: now.add(Duration(days: i % 5)),
            window: SprayWindowSlot.morning,
            status: SprayTaskStatus.scheduled,
            originalDate: now,
            createdBy: SprayTaskSource.user,
            createdAt: now,
          ),
        ),
      );
      final bulkOutcome = await LocalToCloudMigrator(
        firestore: firestore,
        preferences: largePrefs,
        uid: 'uid_bulk',
        now: () => now,
      ).migrateIfNeeded();
      expect(bulkOutcome, CloudMigrationOutcome.migrated);
      expect(
        (await firestore.collection(FirestorePaths.sprayTasks('uid_bulk')).get())
            .docs
            .length,
        465,
      );
    });

    test('defers without setting flag when Firestore commit fails', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await SharedPreferencesProfileRepository(prefs).saveProfile(
        FarmProfile(
          fullName: 'Retry Farmer',
          cityId: 'karachi',
          landAcres: 2.5,
          crops: const ['cotton'],
          createdAt: now,
        ),
      );

      final outcome = await LocalToCloudMigrator(
        firestore: _FailingCommitFirestore(),
        preferences: prefs,
        uid: 'uid_retry',
        now: () => now,
      ).migrateIfNeeded();

      expect(outcome, CloudMigrationOutcome.deferredError);
      expect(LocalToCloudMigrator.isMigratedForUid(prefs, 'uid_retry'), isFalse);
    });
  });

  group('Cloud sign-in gate and Splash retry flow', () {
    test('resolveOnboardingRedirect forces splash when cloudAuthBlocked is true', () {
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.home,
          step: OnboardingStep.done,
          splashCompleted: true,
          cloudAuthBlocked: true,
        ),
        AppRoutes.splash,
      );
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.splash,
          step: OnboardingStep.done,
          splashCompleted: true,
          cloudAuthBlocked: true,
        ),
        isNull,
      );
    });

    testWidgets('SplashScreen shows offline sign-in gate when UID is null and recovers on Retry', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final startupCtrl = _RetryableStartupController(succeedOnRetry: true);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          requiresCloudAuthGateProvider.overrideWithValue(true),
          firebaseFirestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          firebaseStartupControllerProvider.overrideWith(() => startupCtrl),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );

      // Minimum 1.2 s splash delay elapses -> offline sign-in gate displays.
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      expect(
        find.text('Connect to the internet to set up FasalGuard'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('splash_retry_signin_btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('splash_retry_signin_btn')));
      await tester.pumpAndSettle();

      expect(startupCtrl.retryCalls, 1);
      expect(find.text('Choose Language'), findsOneWidget);
    });

    testWidgets('Cached UID launches offline past Splash directly to home', (
      WidgetTester tester,
    ) async {
      final prefsData = <String, Object>{
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.preferredLocale: 'en',
        AppStorageKeys.authSession:
            '{"phoneE164":"+923001234567","loggedIn":true,"loggedInAt":"2026-06-15T10:00:00.000Z"}',
        LocalToCloudMigrator.storageKeyForUid('uid_cached_01'): true,
      };
      SharedPreferences.setMockInitialValues(prefsData);
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      await firestore.doc(FirestorePaths.userDoc('uid_cached_01')).set({
        'profile': {
          'fullName': 'Cached Farmer',
          'cityId': 'multan',
          'landAcres': 3.0,
          'crops': ['wheat'],
          'createdAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
          'schemaVersion': 1,
        },
        'schemaVersion': 1,
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          requiresCloudAuthGateProvider.overrideWithValue(true),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue('uid_cached_01'),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsWidgets);
      expect(
        find.text('Connect to the internet to set up FasalGuard'),
        findsNothing,
      );
    });

    testWidgets('DebugDataScreen displays cloud sync status line', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        LocalToCloudMigrator.storageKeyForUid('uid_debug_01'): true,
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUidProvider.overrideWithValue('uid_debug_01'),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          seedBundleProvider.overrideWith(
            (ref) => const SeedBundle(
              crops: [],
              diseases: [],
              treatments: [],
              products: [],
              mandiSeeds: [],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DebugDataScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byKey(const ValueKey('debug_cloud_sync_status')),
        findsOneWidget,
      );
      expect(
        find.text('Cloud sync: signed in / migrated / pending writes: 0'),
        findsOneWidget,
      );
    });
  });
}
