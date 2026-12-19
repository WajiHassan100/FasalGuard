import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/home/presentation/home_providers.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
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
  testWidgets(
    'HomeDashboardScreen greets farmer, supports navigation shell, and resets onboarding',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          weatherRepositoryProvider.overrideWithValue(_OfflineStubWeatherRepo()),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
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
              fullName: 'Ali',
              cityId: 'multan',
              landAcres: 2.0,
              crops: const ['wheat'],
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

      expect(find.text('Good morning, Ali'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      // Tapping floating mic navigates directly to full-screen Voice Assistant.
      await tester.tap(find.byKey(const ValueKey('shell_voice_mic_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('voice_mic_btn')), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Navigate back to HomeDashboardScreen before testing language switch & reset.
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);

      // Switching language flips RTL for Urdu and LTR for Roman Urdu.
      await container
          .read(localeControllerProvider.notifier)
          .setLanguage(AppLanguage.urdu);
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('صبح بخیر، Ali'))),
        TextDirection.rtl,
      );

      await container
          .read(localeControllerProvider.notifier)
          .setLanguage(AppLanguage.romanUrdu);
      await tester.pumpAndSettle();
      expect(prefs.getString('preferred_locale'), 'ur_Latn');

      // Reset onboarding returns to Language screen without bottom bar.
      await tester.ensureVisible(
        find.byKey(const ValueKey('reset_onboarding_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('reset_onboarding_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Zuban Chunein'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );
}
