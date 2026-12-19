import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/cloud_sync_service.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/local_to_cloud_migrator.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/account/presentation/account_providers.dart';
import 'package:fasalguard/features/account/presentation/account_screen.dart';
import 'package:fasalguard/features/admin/presentation/admin_providers.dart';
import 'package:fasalguard/features/auth/data/auth_repository.dart';
import 'package:fasalguard/features/auth/data/firebase_auth_gateway.dart';
import 'package:fasalguard/features/auth/data/google_sign_in_client.dart';
import 'package:fasalguard/features/auth/domain/account_auth.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/cart/data/cart_firestore_mapper.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/crop_doctor/data/scan_firestore_mapper.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_quota.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/mandi/data/price_alert_firestore_mapper.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/orders/data/order_firestore_mapper.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/orders/presentation/orders_providers.dart';
import 'package:fasalguard/features/profile/data/profile_firestore_mapper.dart';
import 'package:fasalguard/features/profile/data/profile_repository.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/data/scheduler_firestore_mappers.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_auth_repository.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _OfflineStubWeatherRepo implements WeatherRepository {
  @override
  Future<WeatherForecast> getForecast(
    dynamic city, {
    bool forceRefresh = false,
  }) async {
    throw const WeatherUnavailable(WeatherErrorReason.offline);
  }
}

Future<void> _seedUserFirestoreDoc(
  FakeFirebaseFirestore firestore, {
  required String uid,
  required String fullName,
  required String cityId,
  required bool isAdmin,
  String plan = 'free',
  String productId = 'prod_rust_01',
  String taskId = 'task_1',
  String alertId = 'alert_1',
  String orderId = 'FG-111111',
  String scanId = 'scan_1',
  int quotaUsed = 1,
}) async {
  final now = DateTime.utc(2026, 12, 18, 9);
  final userPayload = ProfileFirestoreMapper.profileToFirestore(
    FarmProfile(
      fullName: fullName,
      cityId: cityId,
      landAcres: 5.0,
      crops: const ['wheat'],
      createdAt: now,
    ),
    updatedAt: now,
  );
  userPayload['plan'] = plan;
  await firestore.doc(FirestorePaths.userDoc(uid)).set(userPayload);

  if (isAdmin) {
    await firestore.doc(FirestorePaths.adminDoc(uid)).set({'role': 'admin'});
  }

  await firestore
      .doc(FirestorePaths.cartItemDoc(uid, productId))
      .set(
        CartFirestoreMapper.toFirestore(
          CartItem(
            productId: productId,
            quantity: 2,
            addedAt: now,
            source: CartItemSource.user,
          ),
        ),
      );

  await firestore
      .doc(FirestorePaths.sprayTaskDoc(uid, taskId))
      .set(
        SchedulerFirestoreMappers.taskToFirestore(
          SprayTask(
            id: taskId,
            cropId: 'wheat',
            acres: 5.0,
            scheduledDate: DateTime.utc(2026, 12, 20),
            window: SprayWindowSlot.morning,
            status: SprayTaskStatus.scheduled,
            originalDate: DateTime.utc(2026, 12, 20),
            createdBy: SprayTaskSource.user,
            createdAt: now,
          ),
        ),
      );

  await firestore
      .doc(FirestorePaths.priceAlertDoc(uid, alertId))
      .set(
        PriceAlertFirestoreMapper.toFirestore(
          PriceAlert(
            id: alertId,
            cropId: 'wheat',
            cityId: cityId,
            targetPrice: 4100,
            createdAt: now,
            status: PriceAlertStatus.active,
          ),
        ),
      );

  await firestore
      .doc(FirestorePaths.orderDoc(uid, orderId))
      .set(
        OrderFirestoreMapper.toFirestore(
          Order(
            id: orderId,
            placedAt: now,
            items: const [
              OrderLineSnapshot(
                productId: 'prod_rust_01',
                names: LocalizedText(
                  en: 'Fungicide',
                  ur: 'دوا',
                  urLatn: 'Dawa',
                ),
                unitPricePkr: 1200,
                quantity: 1,
                source: CartItemSource.user,
              ),
            ],
            subtotal: 1200,
            deliveryFee: 150,
            total: 1350,
            paymentMethod: PaymentMethod.cashOnDelivery,
            deliveryAddress: 'Chak 45, Multan Road',
            city: cityId,
            contactPhoneMasked: '+923***4567',
            manualAdvanceSteps: 0,
            isDemo: true,
          ),
        ),
      );

  await firestore
      .doc(FirestorePaths.scanDoc(uid, scanId))
      .set(
        ScanFirestoreMapper.toFirestore(
          ScanRecord(
            id: scanId,
            cropId: 'wheat',
            outcome: DiagnosisOutcome.healthy,
            label: 'healthy',
            confidence: 0.9,
            severity: DiagnosisSeverity.low,
            createdAt: now,
            photoPath: '',
            planStatus: PlanStatus.notNeeded,
          ),
        ),
      );

  await firestore.doc(FirestorePaths.scanQuotaDoc(uid)).set({
    'month': '2026-12',
    'used': quotaUsed,
    'schemaVersion': FirestorePaths.schemaVersion,
  });
}

void main() {
  group('FirebaseAuthRepository & AuthAccountState unit tests', () {
    test('maskEmail formats email safely and toString never exposes PII', () {
      expect(AuthAccountState.maskEmail('wajihassan100@gmail.com'), 'w***@gmail.com');
      expect(AuthAccountState.maskEmail('a@example.com'), 'a***@example.com');
      expect(AuthAccountState.maskEmail('invalid-email'), isNull);
      expect(AuthAccountState.maskEmail(''), isNull);

      const state = AuthAccountState(
        status: AccountLinkStatus.google,
        uid: 'secret_uid_123',
        maskedEmail: 'w***@gmail.com',
      );
      expect(state.toString().contains('secret_uid_123'), isFalse);
      expect(state.toString().contains('gmail'), isFalse);
      expect(const PendingGoogleCredential('secret_tok').toString(), 'PendingGoogleCredential()');
    });

    test('linkWithGoogle keeps the same UID on success and handles cancelled, network, playServices, alreadyInUse, signOut', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final googleClient = FakeGoogleSignInClient();
      final gateway = FakeFirebaseAuthGateway(
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_1'),
        email: 'waji@gmail.com',
        existingUid: 'old_google_uid',
      );
      addTearDown(gateway.dispose);

      var online = true;
      final repo = FirebaseAuthRepository(
        preferences: prefs,
        authGateway: gateway,
        googleClient: googleClient,
        isOnline: () async => online,
      );

      // Cancelled
      googleClient.errorToThrow =
          const GoogleSignInClientException(GoogleSignInFailureKind.cancelled);
      expect(await repo.linkWithGoogle(), isA<GoogleLinkCancelled>());
      expect(repo.currentAccount.uid, 'anon_1');
      expect(repo.currentAccount.isAnonymous, isTrue);

      // Play services unavailable
      googleClient.errorToThrow = const GoogleSignInClientException(
        GoogleSignInFailureKind.playServicesUnavailable,
      );
      expect(
        await repo.linkWithGoogle(),
        isA<GoogleLinkPlayServicesUnavailable>(),
      );

      // Network error (via FirebaseAuthException)
      googleClient.errorToThrow = null;
      gateway.linkError = FirebaseAuthException(code: 'network-request-failed');
      expect(await repo.linkWithGoogle(), isA<GoogleLinkNetworkError>());

      // Offline gate before hitting Google/Firebase
      gateway.linkError = null;
      online = false;
      expect(await repo.linkWithGoogle(), isA<GoogleLinkNetworkError>());
      expect(await repo.signOutToNewAnonymous(), isA<SignOutNetworkError>());
      expect(googleClient.signOutCalls, 0);

      // Success keeps exact same UID
      online = true;
      final events = <AuthAccountState>[];
      final sub = repo.accountChanges.listen(events.add);
      addTearDown(sub.cancel);

      final linked = await repo.linkWithGoogle();
      expect(linked, isA<GoogleLinkSuccess>());
      final linkedAccount = (linked as GoogleLinkSuccess).account;
      expect(linkedAccount.uid, 'anon_1');
      expect(linkedAccount.status, AccountLinkStatus.google);
      expect(linkedAccount.maskedEmail, 'w***@gmail.com');

      // Simulate already-in-use on a fresh install anon account -> cancel vs switch
      gateway.linkError = const AuthCredentialAlreadyInUseException(
        PendingGoogleCredential('cred_token'),
      );
      final collision = await repo.linkWithGoogle();
      expect(collision, isA<GoogleLinkAlreadyInUse>());

      // Confirm switch restores old UID
      final pending = (collision as GoogleLinkAlreadyInUse).pendingCredential;
      final switched = await repo.signInWithGoogleReplacingSession(
        pendingCredential: pending,
      );
      expect(switched, isA<GoogleSwitchSuccess>());
      expect((switched as GoogleSwitchSuccess).account.uid, 'old_google_uid');

      // Sign out creates new anonymous UID and clears Google session
      final signedOut = await repo.signOutToNewAnonymous();
      expect(signedOut, isA<SignOutSuccess>());
      final outAccount = (signedOut as SignOutSuccess).account;
      expect(outAccount.status, AccountLinkStatus.anonymous);
      expect(outAccount.uid, isNot('old_google_uid'));
      expect(googleClient.signOutCalls, 1);

      await Future<void>.delayed(Duration.zero);
      expect(events.length, greaterThanOrEqualTo(3));
    });
  });

  group('Per-user provider reload & migrator isolation on UID change', () {
    test('switching UID reloads cart/tasks/alerts/orders/scans/quota/profile, recomputes isAdmin, and blocks legacy migrator', () async {
      final firestore = FakeFirebaseFirestore();
      await _seedUserFirestoreDoc(
        firestore,
        uid: 'anon_1',
        fullName: 'Temp Farmer',
        cityId: 'lahore',
        isAdmin: false,
        plan: 'free',
        productId: 'prod_anon_temp',
        taskId: 'task_anon_temp',
        alertId: 'alert_anon_temp',
        orderId: 'FG-000001',
        scanId: 'scan_anon_temp',
        quotaUsed: 1,
      );
      await _seedUserFirestoreDoc(
        firestore,
        uid: 'google_old',
        fullName: 'Waji Owner',
        cityId: 'multan',
        isAdmin: true,
        plan: 'pro',
        productId: 'prod_old_saved',
        taskId: 'task_old_saved',
        alertId: 'alert_old_saved',
        orderId: 'FG-999999',
        scanId: 'scan_old_saved',
        quotaUsed: 4,
      );

      // Put legacy un-scoped local data in SharedPreferences (must NEVER migrate
      // into google_old or google_empty or signed-out anon user).
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();
      await SharedPreferencesProfileRepository(prefs).saveProfile(
        FarmProfile(
          fullName: 'Abandoned Local Data',
          cityId: 'karachi',
          landAcres: 9.0,
          crops: const ['rice'],
          createdAt: DateTime.utc(2026),
        ),
      );
      // Mark anon_1 already migrated so we isolate the switch behavior cleanly.
      await prefs.setBool(LocalToCloudMigrator.storageKeyForUid('anon_1'), true);

      final tempDir = Directory.systemTemp.createTempSync('fg_a1_uid_reload_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_1'),
        existingGoogleUid: 'google_old',
        linkBehavior: FakeGoogleLinkBehavior.alreadyInUse,
      );
      addTearDown(fakeAuth.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
          cropDoctorNowProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 19, 10),
          ),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
        ],
      );
      addTearDown(container.dispose);

      // Keep CloudSyncController and per-user providers active.
      container.listen(cloudSyncControllerProvider, (_, _) {});
      container.listen(farmProfileProvider, (_, _) {});
      container.listen(cartProvider, (_, _) {});
      container.listen(sprayTasksProvider, (_, _) {});
      container.listen(priceAlertsProvider, (_, _) {});
      container.listen(ordersProvider, (_, _) {});
      container.listen(scanRecordsProvider, (_, _) {});
      container.listen(scanQuotaProvider, (_, _) {});

      await container.read(cloudSyncControllerProvider.notifier).syncForCurrentUser();
      await container.read(authUidStreamProvider.future);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(currentUidProvider), 'anon_1');
      expect(await container.read(isAdminProvider.future), isFalse);
      expect(container.read(farmProfileProvider)?.fullName, 'Temp Farmer');
      expect(container.read(cartProvider).single.productId, 'prod_anon_temp');
      expect(container.read(scanQuotaProvider).usedThisMonth, 1);

      // Simulate user confirming switch after credential-already-in-use.
      final linkRes = await fakeAuth.linkWithGoogle();
      expect(linkRes, isA<GoogleLinkAlreadyInUse>());
      await container.read(cloudSyncControllerProvider.notifier).prepareForUidChange();
      await fakeAuth.signInWithGoogleReplacingSession(
        pendingCredential: (linkRes as GoogleLinkAlreadyInUse).pendingCredential,
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(container.read(currentUidProvider), 'google_old');
      expect(await container.read(isAdminProvider.future), isTrue);
      expect(container.read(farmProfileProvider)?.fullName, 'Waji Owner');
      expect(container.read(subscriptionPlanProvider), SubscriptionPlan.pro);
      expect(container.read(cartProvider).single.productId, 'prod_old_saved');
      expect(container.read(sprayTasksProvider).single.id, 'task_old_saved');
      expect(container.read(priceAlertsProvider).single.id, 'alert_old_saved');
      expect(container.read(ordersProvider).single.id, 'FG-999999');
      expect(
        (await container.read(scanRecordsProvider.future)).single.id,
        'scan_old_saved',
      );
      expect(container.read(scanQuotaProvider).usedThisMonth, 4);

      // Verify abandoned legacy local profile was cleared and migration is disabled.
      expect(
        LocalToCloudMigrator.isLegacyLocalMigrationDisabled(prefs),
        isTrue,
      );
      expect(
        SharedPreferencesProfileRepository(prefs).loadProfile(),
        isNull,
      );

      // Sign out -> starts new empty anonymous UID without copying anything.
      await container.read(cloudSyncControllerProvider.notifier).prepareForUidChange();
      await fakeAuth.signOutToNewAnonymous();
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final signedOutUid = container.read(currentUidProvider);
      expect(signedOutUid, 'anon_signed_out_1');
      expect(await container.read(isAdminProvider.future), isFalse);
      expect(container.read(farmProfileProvider), isNull);
      expect(container.read(subscriptionPlanProvider), SubscriptionPlan.free);
      expect(container.read(cartProvider), isEmpty);
      expect(container.read(sprayTasksProvider), isEmpty);
      expect(container.read(priceAlertsProvider), isEmpty);
      expect(container.read(ordersProvider), isEmpty);
      expect(await container.read(scanRecordsProvider.future), isEmpty);
      expect(container.read(scanQuotaProvider).usedThisMonth, 0);

      // Verify Firestore doc for the new empty anonymous user stayed untouched.
      final newAnonDoc = await firestore
          .doc(FirestorePaths.userDoc('anon_signed_out_1'))
          .get();
      expect(newAnonDoc.exists, isFalse);

      // Running LocalToCloudMigrator directly after switch must be a no-op even if
      // legacy prefs were somehow still present.
      await SharedPreferencesProfileRepository(prefs).saveProfile(
        FarmProfile(
          fullName: 'Stray Legacy Profile',
          cityId: 'lahore',
          landAcres: 2.0,
          crops: const ['wheat'],
          createdAt: DateTime.utc(2026),
        ),
      );
      final migrator = LocalToCloudMigrator(
        firestore: firestore,
        preferences: prefs,
        uid: 'brand_new_uid',
        documentsDirectoryProvider: () async => tempDir,
      );
      final outcome = await migrator.migrateIfNeeded();
      expect(outcome, CloudMigrationOutcome.nothingToMigrate);
      expect(
        (await firestore.doc(FirestorePaths.userDoc('brand_new_uid')).get()).exists,
        isFalse,
      );
    });
  });

  group('AccountScreen, Home banner, Profile card, DebugData & Urdu RTL widget tests', () {
    Future<ProviderContainer> pumpShellApp(
      WidgetTester tester, {
      required SharedPreferences prefs,
      required FakeAuthRepository fakeAuth,
      required FakeFirebaseFirestore firestore,
      required Directory tempDir,
      DateTime Function()? bannerNow,
      double textScale = 1.0,
      String localeCode = 'en',
    }) async {
      await prefs.setBool(AppStorageKeys.languageChosen, true);
      await prefs.setString(AppStorageKeys.preferredLocale, localeCode);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
          cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          if (bannerNow != null)
            accountBannerNowProvider.overrideWithValue(bannerNow),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      await container
          .read(cloudSyncControllerProvider.notifier)
          .syncForCurrentUser();
      await tester.runAsync(() => container.read(seedBundleProvider.future));

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: FasalGuardApp(key: UniqueKey()),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('Home banner shows only when anonymous, remembers 7-day dismiss, Profile opens /account, switch dialog & sign-out work end-to-end', (
      WidgetTester tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      await _seedUserFirestoreDoc(
        firestore,
        uid: 'anon_w_1',
        fullName: 'Bilal Ahmad',
        cityId: 'lahore',
        isAdmin: false,
      );
      await _seedUserFirestoreDoc(
        firestore,
        uid: 'google_w_old',
        fullName: 'Waji Owner',
        cityId: 'multan',
        isAdmin: true,
        plan: 'pro',
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tempDir = Directory.systemTemp.createTempSync('fg_a1_widget_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_w_1'),
        linkedEmail: 'wajihassan100@gmail.com',
        existingGoogleUid: 'google_w_old',
        linkBehavior: FakeGoogleLinkBehavior.alreadyInUse,
      );
      addTearDown(fakeAuth.dispose);

      var now = DateTime.utc(2026, 12, 19, 12);
      await pumpShellApp(
        tester,
        prefs: prefs,
        fakeAuth: fakeAuth,
        firestore: firestore,
        tempDir: tempDir,
        bannerNow: () => now,
      );

      // Home shows dismissable backup card while anonymous.
      expect(find.byKey(const ValueKey('home_account_link_banner')), findsOneWidget);
      expect(find.text('Keep your data safe: sign in with Google'), findsOneWidget);

      // Dismiss persists for 7 days.
      await tester.tap(find.byKey(const ValueKey('home_account_banner_dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_account_link_banner')), findsNothing);
      expect(
        prefs.getString(AppStorageKeys.accountLinkBannerDismissedAt),
        isNotNull,
      );

      // Open Profile tab -> scroll to Account card -> /account.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_account_card')),
        250,
      );
      expect(find.byKey(const ValueKey('profile_account_card')), findsOneWidget);
      expect(find.text('Temporary session (not linked)'), findsOneWidget);
      // Never leak email on Profile tab.
      expect(find.textContaining('@gmail.com'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const ValueKey('profile_account_card')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('profile_account_card')));
      await tester.pumpAndSettle();

      // Now on /account in anonymous state.
      expect(find.byKey(const ValueKey('account_continue_google_button')), findsOneWidget);

      // Cancel switch dialog -> nothing changes.
      await tester.tap(find.byKey(const ValueKey('account_continue_google_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account_switch_dialog')), findsOneWidget);
      expect(
        find.textContaining('This Google account already has FasalGuard data. Switch to it?'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('account_switch_data_warning')),
        findsOneWidget,
      );
      expect(find.textContaining('5 saved items'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account_continue_google_button')), findsOneWidget);

      // Confirm switch -> restores Google account, masked email & Admin status.
      await tester.tap(find.byKey(const ValueKey('account_continue_google_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account_confirm_switch')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('account_sign_out_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('account_masked_email')), findsOneWidget);
      expect(find.text('w***@gmail.com'), findsOneWidget);
      expect(find.text('wajihassan100@gmail.com'), findsNothing);

      // Back to Profile & Home -> banner hidden because Google-linked; Admin card visible.
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_account_card')),
        250,
      );
      expect(find.text('Google account linked'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_account_link_banner')), findsNothing);
      await tester.ensureVisible(find.byKey(const ValueKey('home_admin_tools_tile')));
      expect(find.byKey(const ValueKey('home_admin_tools_tile')), findsOneWidget);

      // Open Debug Data screen -> shows "Account: Google" (no email).
      await tester.ensureVisible(find.byKey(const ValueKey('debug_data_btn')));
      await tester.tap(find.byKey(const ValueKey('debug_data_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Account: Google'), findsOneWidget);
      expect(find.textContaining('@gmail.com'), findsNothing);

      // Return to Home -> Profile -> /account -> Sign out.
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_account_card')),
        250,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('profile_account_card')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('profile_account_card')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('account_sign_out_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account_sign_out_dialog')), findsOneWidget);
      expect(
        find.text('Your data stays in your Google account. This phone will start a new empty session.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('account_confirm_sign_out')));
      await tester.pumpAndSettle();

      // Stays cleanly on /account in new empty anonymous state.
      expect(find.byKey(const ValueKey('account_continue_google_button')), findsOneWidget);
      expect(find.text('Temporary session'), findsOneWidget);
    });

    testWidgets('7-day banner dismissal expires after 7 days and offline Account shows error calmly', (
      WidgetTester tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      await _seedUserFirestoreDoc(
        firestore,
        uid: 'anon_off_1',
        fullName: 'Sara',
        cityId: 'multan',
        isAdmin: false,
      );

      final clockNow = DateTime.utc(2026, 12, 10);
      final sixDaysAgo = clockNow.subtract(const Duration(days: 6));
      final eightDaysAgo = clockNow.subtract(const Duration(days: 8));

      // Dismissed 6 days ago -> still hidden.
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.accountLinkBannerDismissedAt: sixDaysAgo.toIso8601String(),
      });
      var prefs = await SharedPreferences.getInstance();
      final tempDir = Directory.systemTemp.createTempSync('fg_a1_7d_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_off_1'),
        linkBehavior: FakeGoogleLinkBehavior.network,
      );
      addTearDown(fakeAuth.dispose);

      final container1 = await pumpShellApp(
        tester,
        prefs: prefs,
        fakeAuth: fakeAuth,
        firestore: firestore,
        tempDir: tempDir,
        bannerNow: () => clockNow,
      );
      expect(find.byKey(const ValueKey('home_account_link_banner')), findsNothing);

      // Unmount first app/container cleanly before simulating day-8 relaunch.
      await tester.pumpWidget(const SizedBox.shrink());
      container1.dispose();

      // Dismissed 8 days ago -> reappears.
      await prefs.setString(
        AppStorageKeys.accountLinkBannerDismissedAt,
        eightDaysAgo.toIso8601String(),
      );
      await pumpShellApp(
        tester,
        prefs: prefs,
        fakeAuth: fakeAuth,
        firestore: firestore,
        tempDir: tempDir,
        bannerNow: () => clockNow,
      );
      expect(find.byKey(const ValueKey('home_account_link_banner')), findsOneWidget);

      // Tap banner CTA to open /account, tap Continue with Google offline -> clear message.
      await tester.tap(find.byKey(const ValueKey('home_account_banner_cta')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account_continue_google_button')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('account_feedback_banner')),
          matching: find.textContaining('No internet connection'),
        ),
        findsOneWidget,
      );

      // Check DebugDataScreen shows "Account: anonymous" cleanly.
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('debug_data_btn')));
      await tester.tap(find.byKey(const ValueKey('debug_data_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Account: anonymous'), findsOneWidget);
    });

    testWidgets('AccountScreen, dialogs, Home banner, and Profile card render cleanly in Urdu RTL at 1.3x font scale without overflow', (
      WidgetTester tester,
    ) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
        oldHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      final firestore = FakeFirebaseFirestore();
      await _seedUserFirestoreDoc(
        firestore,
        uid: 'anon_ur_1',
        fullName: 'Tariq',
        cityId: 'multan',
        isAdmin: false,
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tempDir = Directory.systemTemp.createTempSync('fg_a1_rtl_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_ur_1'),
        linkBehavior: FakeGoogleLinkBehavior.alreadyInUse,
      );
      addTearDown(fakeAuth.dispose);

      await pumpShellApp(
        tester,
        prefs: prefs,
        fakeAuth: fakeAuth,
        firestore: firestore,
        tempDir: tempDir,
        textScale: 1.3,
        localeCode: 'ur',
      );

      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        TextDirection.rtl,
      );
      expect(find.byKey(const ValueKey('home_account_link_banner')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home_account_banner_cta')));
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('account_continue_google_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account_switch_dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account_confirm_switch')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('account_sign_out_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account_sign_out_dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account_confirm_sign_out')));
      await tester.pumpAndSettle();

      final overflowErrors = errors
          .where((e) => e.exceptionAsString().contains('RenderFlex overflowed'))
          .toList();
      expect(overflowErrors, isEmpty);
    });
  });
}
