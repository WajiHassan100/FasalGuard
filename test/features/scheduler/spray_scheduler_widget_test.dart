import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_scheduler_service.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/scheduler/presentation/spray_scheduler_screen.dart';
import 'package:fasalguard/features/weather/domain/demo_weather_controller.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _FileAssetJsonLoader implements AssetJsonLoader {
  const _FileAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _InstantWeatherRepo implements WeatherRepository {
  _InstantWeatherRepo(this.forecast);

  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    return forecast;
  }
}

WeatherForecast _buildCleanWeekWithOneAvoidDay() {
  // Dec 17..Dec 23 2026: Dec 17-19 = good, Dec 20 = avoidRain, Dec 21-23 = good
  final day0 = DateTime.utc(2026, 12, 17);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];

  for (var d = 0; d < 7; d++) {
    final dayKey = day0.add(Duration(days: d));
    final dayStartUtc = dayKey.subtract(KarachiTime.karachiOffset);
    final isRainDay = d == 3; // Dec 20
    daily.add(
      DailyForecast(
        date: dayStartUtc,
        weatherCode: isRainDay ? 63 : 0,
        tempMaxC: isRainDay ? 23.0 : 26.0,
        tempMinC: 14.0,
        precipitationProbabilityMax: isRainDay ? 90 : 10,
        precipitationSumMm: isRainDay ? 12.0 : 0.0,
        windSpeedMaxKmh: 9.0,
        sunrise: dayStartUtc.add(const Duration(hours: 6)),
        sunset: dayStartUtc.add(const Duration(hours: 17)),
      ),
    );
    for (var h = 0; h < 24; h++) {
      hourly.add(
        HourlyPoint(
          time: dayStartUtc.add(Duration(hours: h)),
          temperatureC: isRainDay ? 22.0 : 25.0,
          precipitationProbability: isRainDay ? 85 : 5,
          precipitationMm: isRainDay ? 2.5 : 0.0,
          windSpeedKmh: 8.0,
          weatherCode: isRainDay ? 63 : 0,
        ),
      );
    }
  }

  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: day0.subtract(KarachiTime.karachiOffset).add(const Duration(hours: 9)),
      temperatureC: 25.0,
      relativeHumidity: 48,
      weatherCode: 0,
      windSpeedKmh: 8.0,
      precipitationMm: 0.0,
    ),
    hourly: List<HourlyPoint>.unmodifiable(hourly),
    daily: List<DailyForecast>.unmodifiable(daily),
    fetchedAt: DateTime.utc(2026, 12, 17, 4),
    isFromCache: false,
  );
}

Future<ProviderContainer> _createCompletedContainer({
  required WeatherForecast forecast,
  required AssetJsonLoader assetLoader,
  required DateTime anchorNow,
  String localeCode = 'en',
  Map<String, Object> extraPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: localeCode,
    ...extraPrefs,
  });
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      assetJsonLoaderProvider.overrideWithValue(assetLoader),
      splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
      firebaseStartupStatusProvider.overrideWithValue(
        const FirebaseStartupStatus(
          isInitialized: true,
          isAnonymousSignedIn: true,
        ),
      ),
      weatherRepositoryProvider.overrideWithValue(_InstantWeatherRepo(forecast)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      schedulerNowProvider.overrideWithValue(() => anchorNow),
    ],
  );

  await container
      .read(authSessionProvider.notifier)
      .loginWithPhone('+923001234567');
  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Tariq Mahmood',
          cityId: 'multan',
          landAcres: 4.5,
          crops: const ['wheat', 'cotton'],
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
  return container;
}

void main() {
  late AssetJsonLoader assetLoader;
  final anchorNow = DateTime.utc(2026, 12, 17, 4); // Dec 17 09:00 PKT
  final cleanWeek = _buildCleanWeekWithOneAvoidDay();

  setUpAll(() async {
    final paths = [
      'assets/data/crops.json',
      'assets/data/diseases.json',
      'assets/data/treatments.json',
      'assets/data/products.json',
      'assets/data/mandi_seed.json',
      'assets/data/mandi_markets.json',
    ];
    final preloaded = <String, Map<String, dynamic>>{};
    for (final p in paths) {
      preloaded[p] =
          jsonDecode(await File(p).readAsString()) as Map<String, dynamic>;
    }
    assetLoader = _FileAssetJsonLoader(preloaded);
  });

  testWidgets('Calendar strip selection updates day banner, Add Spray creates task with Farm dosage, Simulate rain flips to Rescheduled card, Reset restores live weather, and Manual reschedule warns on unsafe day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = await _createCompletedContainer(
      forecast: cleanWeek,
      assetLoader: assetLoader,
      anchorNow: anchorNow,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Scheduler from Home quick action
    final quickBtn = find.byKey(const ValueKey('quick_spray_schedule'));
    await tester.scrollUntilVisible(
      quickBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(quickBtn), alignment: 0.4);
    await tester.pumpAndSettle();
    await tester.tap(quickBtn);
    await tester.pumpAndSettle();
    expect(find.byType(SpraySchedulerScreen), findsOneWidget);

    // Day 0 banner shows Good, tapping Day 3 (Dec 20, rain) flips banner to Avoid
    expect(find.textContaining('Good day to spray'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('scheduler_day_cell_3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Avoid spraying'), findsOneWidget);

    // Add Spray -> select disease wheat_leaf_rust -> verify Farm dosage preview -> schedule
    final addBtn = find.byKey(const ValueKey('scheduler_add_spray_button'));
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('add_spray_disease_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wheat Leaf Rust').last);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('add_spray_dosage_preview')),
      findsOneWidget,
    );
    expect(find.textContaining('for 4.5 acres'), findsOneWidget);
    expect(
      find.textContaining('Dosage guidance: confirm with an agri expert'),
      findsWidgets,
    );

    final submitBtn = find.byKey(const ValueKey('add_spray_submit_button'));
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    final createdTasks = container.read(sprayTasksProvider);
    expect(createdTasks.length, 1);
    final task = createdTasks.first;
    expect(task.scheduledDate, DateTime.utc(2026, 12, 17));
    expect(task.status, SprayTaskStatus.scheduled);

    // Farmer SpraySchedulerScreen never exposes rain simulation controls
    expect(find.byKey(const ValueKey('scheduler_sim_rain_button')), findsNothing);
    expect(find.byKey(const ValueKey('scheduler_reset_sim_button')), findsNothing);

    // Admin-triggered rain simulation on Dec 17 flips task to Rescheduled + Simulated badge
    container
        .read(demoWeatherControllerProvider.notifier)
        .simulateRain(DateTime.utc(2026, 12, 17));
    await container.read(spraySchedulerServiceProvider).evaluateReschedules();
    await tester.pumpAndSettle();

    // Task flips visibly to Rescheduled card with rain banner + Simulated badge
    expect(find.byKey(const ValueKey('scheduler_sim_badge')), findsOneWidget);
    expect(
      find.byKey(ValueKey('scheduler_rescheduled_banner_${task.id}')),
      findsOneWidget,
    );
    expect(
      container.read(sprayTasksProvider).first.scheduledDate,
      DateTime.utc(2026, 12, 18),
    );

    // Resetting simulation clears simulation badge while task remains safely rescheduled
    container.read(demoWeatherControllerProvider.notifier).clear();
    await container.read(spraySchedulerServiceProvider).evaluateReschedules();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('scheduler_sim_badge')), findsNothing);
    expect(
      container.read(sprayTasksProvider).first.scheduledDate,
      DateTime.utc(2026, 12, 18),
    );

    // Open Manual Reschedule sheet -> pick Unsafe day (index 3, Dec 20) -> confirmation dialog
    final reschedBtn = find.byKey(
      ValueKey('scheduler_task_reschedule_${task.id}'),
    );
    await tester.scrollUntilVisible(
      reschedBtn,
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(reschedBtn), alignment: 0.4);
    await tester.pumpAndSettle();
    await tester.tap(reschedBtn);
    await tester.pumpAndSettle();

    final unsafeDay = find.byKey(const ValueKey('manual_reschedule_day_3'));
    await tester.ensureVisible(unsafeDay);
    await tester.tap(unsafeDay);
    await tester.pumpAndSettle();

    // Warning confirmation appears -> proceed
    expect(
      find.byKey(const ValueKey('unsafe_day_confirm_button')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('unsafe_day_confirm_button')));
    await tester.pumpAndSettle();

    expect(
      container.read(sprayTasksProvider).first.scheduledDate,
      DateTime.utc(2026, 12, 20),
    );
    expect(
      container.read(sprayTasksProvider).first.lastRescheduleReason,
      RescheduleReason.manual,
    );
  });

  testWidgets('Home shows recent reschedule event card with Simulated badge and View navigates to Scheduler', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final focusEvent = RescheduleEvent(
      taskId: 'st_home_focus',
      cropId: 'cotton',
      oldDate: DateTime.utc(2026, 12, 18),
      newDate: DateTime.utc(2026, 12, 20),
      reason: RescheduleReason.wind,
      at: anchorNow.subtract(const Duration(hours: 1)),
    );
    final sampleEvent = RescheduleEvent(
      taskId: 'st_home_1',
      cropId: 'wheat',
      oldDate: DateTime.utc(2026, 12, 18),
      newDate: DateTime.utc(2026, 12, 19),
      reason: RescheduleReason.rain,
      at: anchorNow.subtract(const Duration(hours: 2)),
      isSimulated: true,
    );

    final container = await _createCompletedContainer(
      forecast: cleanWeek,
      assetLoader: assetLoader,
      anchorNow: anchorNow,
      extraPrefs: {
        AppStorageKeys.sprayRescheduleLog: jsonEncode([
          focusEvent.toJson(),
          sampleEvent.toJson(),
        ]),
      },
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    final viewBtn = find.byKey(const ValueKey('home_reschedule_view_st_home_1'));
    await tester.scrollUntilVisible(
      viewBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(viewBtn), alignment: 0.4);
    await tester.pumpAndSettle();
    expect(viewBtn, findsOneWidget);
    expect(find.text('Simulated'), findsWidgets);

    await tester.tap(viewBtn);
    await tester.pumpAndSettle();
    expect(find.byType(SpraySchedulerScreen), findsOneWidget);
  });

  group('Scheduler 3-language RTL and 1.3x font scale smoke tests', () {
    for (final (localeCode, expectedDir) in [
      ('en', TextDirection.ltr),
      ('ur_Latn', TextDirection.ltr),
      ('ur', TextDirection.rtl),
    ]) {
      testWidgets(
        'SpraySchedulerScreen renders without overflow in $localeCode at 1.3x scale',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final sampleTask = SprayTask(
            id: 'st_smoke_1',
            cropId: 'wheat',
            diseaseId: 'wheat_leaf_rust',
            medicine: const SprayMedicineSnapshot(
              activeIngredient: 'Propiconazole 25% EC',
            ),
            dosage: const SprayDosageSnapshot(
              amountPerAcre: 200,
              unit: 'ml',
              waterPerAcreLitres: 100,
              applicationIntervalDays: 14,
            ),
            acres: 4.5,
            scheduledDate: DateTime.utc(2026, 12, 18),
            window: SprayWindowSlot.morning,
            status: SprayTaskStatus.rescheduled,
            originalDate: DateTime.utc(2026, 12, 17),
            rescheduleCount: 1,
            lastRescheduleReason: RescheduleReason.rain,
            createdBy: SprayTaskSource.agent,
            agentReason: 'Rain risk moved spray',
            createdAt: anchorNow,
          );

          final container = await _createCompletedContainer(
            forecast: cleanWeek,
            assetLoader: assetLoader,
            anchorNow: anchorNow,
            localeCode: localeCode,
            extraPrefs: {
              AppStorageKeys.sprayTasks: jsonEncode([sampleTask.toJson()]),
            },
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 800),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: const FasalGuardApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          container.read(appRouterProvider).push(AppRoutes.scheduler);
          await tester.pumpAndSettle();

          expect(find.byType(SpraySchedulerScreen), findsOneWidget);
          expect(
            Directionality.of(
              tester.element(find.byType(SpraySchedulerScreen)),
            ),
            expectedDir,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
