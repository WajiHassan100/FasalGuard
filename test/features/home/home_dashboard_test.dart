import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/account/presentation/account_screen.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/home/presentation/home_providers.dart';
import 'package:fasalguard/features/home/presentation/widgets/weather_state_cards.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/profile/presentation/profile_screen.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _ConfigurableWeatherRepository implements WeatherRepository {
  _ConfigurableWeatherRepository(this.handler);

  Future<WeatherForecast> Function(PakistanCity city) handler;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) {
    return handler(city);
  }
}

Future<ProviderContainer> _createCompletedContainer({
  required WeatherRepository weatherRepo,
  String initialLocale = 'en',
}) async {
  SharedPreferences.setMockInitialValues({
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: initialLocale,
  });
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
      firebaseStartupStatusProvider.overrideWithValue(
        const FirebaseStartupStatus(
          isInitialized: true,
          isAnonymousSignedIn: true,
        ),
      ),
      weatherRepositoryProvider.overrideWithValue(weatherRepo),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
    ],
  );

  await container
      .read(authSessionProvider.notifier)
      .loginWithPhone('+923001234567');
  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Tariq Mahmood',
          cityId: 'multan',
          landAcres: 4.0,
          crops: const ['wheat', 'cotton'],
          createdAt: DateTime(2026),
        ),
      );

  return container;
}

void main() {
  late WeatherForecast sampleForecast;

  setUpAll(() async {
    final raw =
        await File('test/fixtures/open_meteo_sample.json').readAsString();
    sampleForecast = WeatherForecast.fromOpenMeteoJson(
      jsonDecode(raw) as Map<String, dynamic>,
      cityId: 'multan',
      fetchedAt: DateTime.utc(2026, 12, 17, 7, 30),
    );
  });

  group('HomeDashboardScreen', () {
    testWidgets('shows loading skeleton then forecast data, crops, alerts, and quick actions',
        (WidgetTester tester) async {
      final completer = Completer<WeatherForecast>();
      final container = await _createCompletedContainer(
        weatherRepo: _ConfigurableWeatherRepository((_) => completer.future),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(WeatherLoadingSkeleton), findsOneWidget);
      expect(find.text('Good morning, Tariq'), findsOneWidget);

      completer.complete(sampleForecast);
      await tester.pumpAndSettle();

      expect(find.text('26°C'), findsOneWidget);
      expect(find.text('5-Day Forecast'), findsOneWidget);
      expect(find.text('My Crops'), findsOneWidget);
      expect(find.text('No scans yet'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('home_todays_focus_card')), findsOneWidget);
      expect(find.text('Agent Alerts'), findsNothing);
      expect(find.textContaining('75%'), findsWidgets);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('shows error card with Retry that recovers on success',
        (WidgetTester tester) async {
      var shouldFail = true;
      final repo = _ConfigurableWeatherRepository((_) async {
        if (shouldFail) {
          throw const WeatherUnavailable(WeatherErrorReason.offline);
        }
        return sampleForecast;
      });
      final container = await _createCompletedContainer(weatherRepo: repo);
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WeatherErrorCard), findsOneWidget);
      expect(
        find.text('Weather unavailable. Check your internet connection.'),
        findsOneWidget,
      );

      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(WeatherErrorCard), findsNothing);
      expect(find.text('26°C'), findsOneWidget);
    });

    testWidgets('displays offline cached label when forecast is from cache',
        (WidgetTester tester) async {
      final cachedForecast = sampleForecast.copyWith(isFromCache: true);
      final container = await _createCompletedContainer(
        weatherRepo: _ConfigurableWeatherRepository((_) async => cachedForecast),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('(offline)'), findsOneWidget);
    });

    testWidgets('tapping top-right avatar opens Profile tab instead of Account screen',
        (WidgetTester tester) async {
      final container = await _createCompletedContainer(
        weatherRepo: _ConfigurableWeatherRepository((_) async => sampleForecast),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_account_avatar_button')));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(AccountScreen), findsNothing);
    });

    testWidgets('Urdu RTL with 1.3x text scale renders without overflow',
        (WidgetTester tester) async {
      final container = await _createCompletedContainer(
        weatherRepo: _ConfigurableWeatherRepository((_) async => sampleForecast),
        initialLocale: 'ur',
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 760),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const FasalGuardApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('5 دن کا موسم'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('5 دن کا موسم'))),
        TextDirection.rtl,
      );
    });
  });
}
