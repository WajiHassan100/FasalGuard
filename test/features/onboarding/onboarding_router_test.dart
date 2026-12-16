import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/router/onboarding_redirect.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';

class _TestSplashCompletedNotifier extends SplashCompletedNotifier {
  _TestSplashCompletedNotifier(this.initial);
  final bool initial;

  @override
  bool build() => initial;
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

      // Splash displays initially.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // After 1.2s splash timer, fresh install lands on Language screen.
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();
      expect(find.text('Choose Language'), findsOneWidget);

      // Deep link attempt to Home stays redirected on Language.
      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.text('Choose Language'), findsOneWidget);

      // Select English + Continue -> navigates to Login screen.
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('phone_input_field')), findsOneWidget);

      // Complete login -> redirects to Farm Setup.
      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      await tester.pumpAndSettle();
      expect(find.text('Farm Profile'), findsOneWidget);

      // Complete profile via form -> navigates to Home with greeting.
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

      expect(find.text('Assalam-o-Alaikum, Bilal Ahmad (Multan)'), findsOneWidget);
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

      expect(
        find.text('Assalam-o-Alaikum, Zafar Iqbal (Faisalabad)'),
        findsOneWidget,
      );
    });
  });
}
