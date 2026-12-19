import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/router/onboarding_redirect.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/home/presentation/home_providers.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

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
    testWidgets('redirects fresh install from splash to language then steps', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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
      expect(find.byKey(const ValueKey('phone_input_field')), findsOneWidget);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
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
