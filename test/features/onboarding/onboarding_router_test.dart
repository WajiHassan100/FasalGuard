import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/router/onboarding_redirect.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/domain/account_auth.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/home/presentation/home_providers.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/data/profile_firestore_mapper.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import '../auth/fakes/fake_auth_repository.dart';

class _TestSplashCompletedNotifier extends SplashCompletedNotifier {
  _TestSplashCompletedNotifier(this.initial);
  final bool initial;

  @override
  bool build() => initial;
}

class _OfflineStubWeatherRepo implements WeatherRepository {
  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    throw const WeatherUnavailable(WeatherErrorReason.offline);
  }
}

void main() {
  group('onboardingStatusProvider transitions', () {
    test('transitions through language -> login -> profile -> done', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(
        container.read(onboardingStatusProvider),
        OnboardingStep.languageNeeded,
      );

      await container.read(languageChosenProvider.notifier).markChosen();
      expect(
        container.read(onboardingStatusProvider),
        OnboardingStep.loginNeeded,
      );

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      expect(
        container.read(onboardingStatusProvider),
        OnboardingStep.profileNeeded,
      );

      await container.read(farmProfileProvider.notifier).saveProfile(
            FarmProfile(
              fullName: 'Ali Raza',
              cityId: 'lahore',
              landAcres: 3.0,
              crops: const ['wheat'],
              createdAt: DateTime(2026),
            ),
          );
      expect(container.read(onboardingStatusProvider), OnboardingStep.done);
    });
  });

  group('resolveOnboardingRedirect', () {
    test('enforces step ordering and avoids redirect loops', () {
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.home,
          step: OnboardingStep.languageNeeded,
          splashCompleted: true,
        ),
        AppRoutes.language,
      );
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.farmSetup,
          step: OnboardingStep.loginNeeded,
          splashCompleted: true,
        ),
        AppRoutes.login,
      );
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.home,
          step: OnboardingStep.profileNeeded,
          splashCompleted: true,
        ),
        AppRoutes.farmSetup,
      );
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.login,
          step: OnboardingStep.done,
          splashCompleted: true,
        ),
        AppRoutes.home,
      );
      expect(
        resolveOnboardingRedirect(
          location: AppRoutes.home,
          step: OnboardingStep.done,
          splashCompleted: true,
        ),
        isNull,
      );
    });
  });

  group('GoRouter navigation integration', () {
    testWidgets('redirects fresh install from splash to language then Google onboarding -> Home', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_fresh_1'),
      );
      addTearDown(fakeAuth.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: false,
              isAnonymousSignedIn: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );

      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();
      expect(find.text('Choose Language'), findsOneWidget);

      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.text('Choose Language'), findsOneWidget);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('login_continue_google_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('login_continue_guest_button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('login_continue_google_button')));
      await tester.pumpAndSettle();
      expect(find.text('Farm Profile'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('farm_name_field')),
        'Bilal Ahmad',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('farm_city_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multan').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Wheat'));
      await tester.tap(find.text('Wheat'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save and Continue'));
      await tester.tap(find.text('Save and Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Good morning, Bilal'), findsOneWidget);
      expect(find.textContaining('Multan'), findsWidgets);
      expect(find.byKey(const ValueKey('home_avatar_anonymous_dot')), findsNothing);
    });

    testWidgets('guest onboarding advances to farm setup and shows anonymous dot on Home', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_guest_1'),
      );
      addTearDown(fakeAuth.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
          splashCompletedProvider.overrideWith(
            () => _TestSplashCompletedNotifier(true),
          ),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
              uid: 'anon_guest_1',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('login_continue_guest_button')),
      );
      await tester.tap(find.byKey(const ValueKey('login_continue_guest_button')));
      await tester.pumpAndSettle();
      expect(find.text('Farm Profile'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('farm_name_field')),
        'Aslam Khan',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('farm_city_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multan').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Wheat'));
      await tester.tap(find.text('Wheat'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save and Continue'));
      await tester.tap(find.text('Save and Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Good morning, Aslam'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_avatar_anonymous_dot')),
        findsOneWidget,
      );
    });

    testWidgets('returning Google user during onboarding auto-restores Firestore profile and opens Home directly', (
      WidgetTester tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      final now = DateTime.utc(2026, 12, 18, 9);
      await firestore.doc(FirestorePaths.userDoc('google_existing_uid')).set(
            ProfileFirestoreMapper.profileToFirestore(
              FarmProfile(
                fullName: 'Tariq Mahmood',
                cityId: 'multan',
                landAcres: 8.0,
                crops: const ['wheat'],
                createdAt: now,
              ),
              updatedAt: now,
            ),
          );

      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final tempDir = Directory.systemTemp.createTempSync('fg_onb_ret_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_fresh_2'),
        existingGoogleUid: 'google_existing_uid',
        linkBehavior: FakeGoogleLinkBehavior.alreadyInUse,
      );
      addTearDown(fakeAuth.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
          splashCompletedProvider.overrideWith(
            () => _TestSplashCompletedNotifier(true),
          ),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
              uid: 'anon_fresh_2',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('login_continue_google_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('account_switch_dialog')), findsNothing);
      expect(find.text('Good morning, Tariq'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_avatar_anonymous_dot')),
        findsNothing,
      );
    });

    testWidgets('Google sign-in failures on LoginScreen show calm feedback and keep user on LoginScreen', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_err_1'),
        linkBehavior: FakeGoogleLinkBehavior.cancelled,
      );
      addTearDown(fakeAuth.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          splashCompletedProvider.overrideWith(
            () => _TestSplashCompletedNotifier(true),
          ),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
              uid: 'anon_err_1',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('login_continue_google_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login_feedback_banner')), findsOneWidget);

      fakeAuth.linkBehavior = FakeGoogleLinkBehavior.network;
      await tester.tap(find.byKey(const ValueKey('login_continue_google_button')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('login_feedback_banner')),
          matching: find.textContaining('No internet connection'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('login_continue_google_button')),
        findsOneWidget,
      );
    });

    testWidgets('returning Google user on LoginScreen prompts before discarding local session items', (
      WidgetTester tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      final now = DateTime.utc(2026, 12, 18, 9);
      await firestore.doc(FirestorePaths.userDoc('anon_with_data')).set(
            ProfileFirestoreMapper.profileToFirestore(
              FarmProfile(
                fullName: 'Local Temp',
                cityId: 'multan',
                landAcres: 2.0,
                crops: const ['wheat'],
                createdAt: now,
              ),
              updatedAt: now,
            ),
          );
      await firestore.doc(FirestorePaths.userDoc('google_existing_uid')).set(
            ProfileFirestoreMapper.profileToFirestore(
              FarmProfile(
                fullName: 'Kamran Akmal',
                cityId: 'lahore',
                landAcres: 6.0,
                crops: const ['wheat'],
                createdAt: now,
              ),
              updatedAt: now,
            ),
          );

      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final tempDir = Directory.systemTemp.createTempSync('fg_onb_warn_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'anon_with_data'),
        existingGoogleUid: 'google_existing_uid',
        linkBehavior: FakeGoogleLinkBehavior.alreadyInUse,
      );
      addTearDown(fakeAuth.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
          splashCompletedProvider.overrideWith(
            () => _TestSplashCompletedNotifier(true),
          ),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
              uid: 'anon_with_data',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(farmProfileProvider.notifier).reload();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('login_continue_google_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('account_switch_dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account_confirm_switch')));
      await tester.pumpAndSettle();

      expect(find.text('Good morning, Kamran'), findsOneWidget);
    });

    testWidgets('completed user lands directly on home after splash', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
          splashCompletedProvider.overrideWith(
            () => _TestSplashCompletedNotifier(true),
          ),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      await container.read(farmProfileProvider.notifier).saveProfile(
            FarmProfile(
              fullName: 'Zafar Iqbal',
              cityId: 'faisalabad',
              landAcres: 5.0,
              crops: const ['rice'],
              createdAt: DateTime(2026),
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Good morning, Zafar'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });
}
