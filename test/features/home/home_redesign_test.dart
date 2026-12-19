import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/home/presentation/home_providers.dart';
import 'package:fasalguard/features/home/presentation/widgets/home_header.dart';
import 'package:fasalguard/features/home/presentation/widgets/my_crops_section.dart';
import 'package:fasalguard/features/home/presentation/widgets/todays_focus_card.dart';
import 'package:fasalguard/features/home/presentation/widgets/weather_hero_card.dart';
import 'package:fasalguard/features/home/presentation/widgets/weather_scene_painter.dart';
import 'package:fasalguard/features/home/presentation/widgets/weather_state_cards.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/weather/domain/spray_advisor.dart';
import 'package:fasalguard/features/weather/domain/weather_condition.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:fasalguard/shared/widgets/motion_helpers.dart';
import 'package:fasalguard/shared/widgets/shimmer_skeleton.dart';
import 'package:fasalguard/features/home/presentation/widgets/alert_card.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _FixedWeatherRepo implements WeatherRepository {
  _FixedWeatherRepo(this.handler);

  final Future<WeatherForecast> Function(PakistanCity city) handler;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) =>
      handler(city);
}

WeatherForecast _cloneWithWeatherCode(
  WeatherForecast base, {
  required int wmoCode,
  required DateTime karachiInstant,
  bool isFromCache = false,
}) {
  return WeatherForecast(
    cityId: base.cityId,
    latitude: base.latitude,
    longitude: base.longitude,
    fetchedAt: base.fetchedAt,
    isFromCache: isFromCache,
    current: base.current.copyWith(
      time: karachiInstant,
      weatherCode: wmoCode,
    ),
    hourly: base.hourly,
    daily: base.daily,
  );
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

  group("Today's focus priority order", () {
    // 2026-12-17 09:00 Asia/Karachi = 04:00 UTC
    final now = DateTime.utc(2026, 12, 17, 4, 0);
    final tomorrow = DateTime.utc(2026, 12, 18, 4, 0);

    final triggeredPrice = PriceAlert(
      id: 'pa_1',
      cropId: 'wheat',
      cityId: 'multan',
      targetPrice: 3800,
      createdAt: now.subtract(const Duration(days: 1)),
      status: PriceAlertStatus.triggered,
      triggeredAt: now,
      triggeredPrice: 3920,
    );
    final needsAttentionTask = SprayTask(
      id: 'task_attn',
      cropId: 'wheat',
      acres: 4.0,
      scheduledDate: tomorrow,
      window: SprayWindowSlot.morning,
      status: SprayTaskStatus.needsAttention,
      originalDate: now,
      rescheduleCount: 2,
      lastRescheduleReason: RescheduleReason.rain,
      createdBy: SprayTaskSource.user,
      createdAt: now,
    );
    final todayScheduledTask = SprayTask(
      id: 'task_today',
      cropId: 'cotton',
      acres: 4.0,
      scheduledDate: now,
      window: SprayWindowSlot.morning,
      status: SprayTaskStatus.scheduled,
      originalDate: now,
      createdBy: SprayTaskSource.user,
      createdAt: now,
    );
    final tomorrowScheduledTask = SprayTask(
      id: 'task_tomorrow',
      cropId: 'cotton',
      acres: 4.0,
      scheduledDate: tomorrow,
      window: SprayWindowSlot.evening,
      status: SprayTaskStatus.scheduled,
      originalDate: tomorrow,
      createdBy: SprayTaskSource.user,
      createdAt: now,
    );
    final rescheduleEvent = RescheduleEvent(
      taskId: 'task_resched',
      cropId: 'rice',
      oldDate: now,
      newDate: tomorrow,
      reason: RescheduleReason.rain,
      at: now,
    );
    const avoidSuitability = SpraySuitability(
      level: SpraySuitabilityLevel.avoid,
      reasons: [SprayReason.rainExpected],
      bestWindow: null,
    );
    final rainAlert = RainAlert(
      date: tomorrow,
      precipitationProbabilityMax: 85,
      precipitationSumMm: 12.0,
    );

    test('priority 1: triggered price alert beats everything else', () {
      final result = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: [triggeredPrice],
        sprayTasks: [needsAttentionTask, todayScheduledTask],
        recentRescheduleEvents: [rescheduleEvent],
        spraySuitability: avoidSuitability,
        rainAlerts: [rainAlert],
      );
      expect(result.kind, TodaysFocusKind.priceAlert);
      expect(result.priceAlert?.id, 'pa_1');
      expect(result.destinationRoute, AppRoutes.mandiAdvisorPath(cropId: 'wheat', cityId: 'multan'));
    });

    test('priority 2: needs-attention or reschedule beats upcoming spray & weather warning', () {
      final fromTask = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: [todayScheduledTask, needsAttentionTask],
        recentRescheduleEvents: const [],
        spraySuitability: avoidSuitability,
        rainAlerts: [rainAlert],
      );
      expect(fromTask.kind, TodaysFocusKind.rescheduleAttention);
      expect(fromTask.sprayTask?.id, 'task_attn');
      expect(fromTask.destinationRoute, AppRoutes.schedulerPath(taskId: 'task_attn'));

      final fromEvent = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: [todayScheduledTask],
        recentRescheduleEvents: [rescheduleEvent],
        spraySuitability: avoidSuitability,
        rainAlerts: [rainAlert],
      );
      expect(fromEvent.kind, TodaysFocusKind.rescheduleAttention);
      expect(fromEvent.rescheduleEvent?.taskId, 'task_resched');
    });

    test('priority 3: today or tomorrow spray task beats weather warning (today prioritized over tomorrow)', () {
      final todayRes = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: [tomorrowScheduledTask, todayScheduledTask],
        recentRescheduleEvents: const [],
        spraySuitability: avoidSuitability,
        rainAlerts: [rainAlert],
      );
      expect(todayRes.kind, TodaysFocusKind.upcomingSpray);
      expect(todayRes.isTomorrowSpray, isFalse);
      expect(todayRes.sprayTask?.id, 'task_today');

      final tomorrowRes = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: [tomorrowScheduledTask],
        recentRescheduleEvents: const [],
        spraySuitability: avoidSuitability,
        rainAlerts: [rainAlert],
      );
      expect(tomorrowRes.kind, TodaysFocusKind.upcomingSpray);
      expect(tomorrowRes.isTomorrowSpray, isTrue);
      expect(tomorrowRes.sprayTask?.id, 'task_tomorrow');
    });

    test('priority 4: weather warning beats calm fallback', () {
      final warnRes = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: const [],
        recentRescheduleEvents: const [],
        spraySuitability: avoidSuitability,
        rainAlerts: [rainAlert],
      );
      expect(warnRes.kind, TodaysFocusKind.weatherWarning);
      expect(warnRes.destinationRoute, AppRoutes.scheduler);
    });

    test('priority 5: calm All clear fallback suggests scanning a crop', () {
      final clearRes = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: const [],
        recentRescheduleEvents: const [],
        spraySuitability: const SpraySuitability(
          level: SpraySuitabilityLevel.good,
          reasons: [],
          bestWindow: SprayWindow(startHour: 6, endHour: 10),
        ),
        rainAlerts: const [],
      );
      expect(clearRes.kind, TodaysFocusKind.allClear);
      expect(clearRes.destinationRoute, AppRoutes.cropDoctor);
    });
  });

  group('Home Alerts deduplication, max-2 cap & empty hiding', () {
    final now = DateTime.utc(2026, 12, 17, 4, 0);
    final tomorrow = DateTime.utc(2026, 12, 18, 4, 0);
    final dayAfter = DateTime.utc(2026, 12, 19, 4, 0);

    final alert1 = PriceAlert(
      id: 'pa_1',
      cropId: 'wheat',
      cityId: 'multan',
      targetPrice: 3800,
      createdAt: now.subtract(const Duration(days: 1)),
      status: PriceAlertStatus.triggered,
      triggeredAt: now,
      triggeredPrice: 3920,
    );
    final alert2 = PriceAlert(
      id: 'pa_2',
      cropId: 'cotton',
      cityId: 'lahore',
      targetPrice: 8200,
      createdAt: now.subtract(const Duration(days: 1)),
      status: PriceAlertStatus.triggered,
      triggeredAt: now,
      triggeredPrice: 8400,
    );
    final event1 = RescheduleEvent(
      taskId: 'task_1',
      cropId: 'wheat',
      oldDate: now,
      newDate: tomorrow,
      reason: RescheduleReason.rain,
      at: now,
    );
    final event2 = RescheduleEvent(
      taskId: 'task_2',
      cropId: 'rice',
      oldDate: now,
      newDate: dayAfter,
      reason: RescheduleReason.wind,
      at: now,
    );
    final rain1 = RainAlert(
      date: tomorrow,
      precipitationProbabilityMax: 80,
      precipitationSumMm: 10.0,
    );
    final rain2 = RainAlert(
      date: dayAfter,
      precipitationProbabilityMax: 75,
      precipitationSumMm: 8.0,
    );

    test('deduplicates Today\'s focus item and caps Alerts at 2 items', () {
      final focus = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: [alert1, alert2],
        sprayTasks: const [],
        recentRescheduleEvents: [event1, event2],
        spraySuitability: null,
        rainAlerts: [rain1, rain2],
      );
      expect(focus.kind, TodaysFocusKind.priceAlert);
      expect(focus.priceAlert?.id, 'pa_1');

      final alerts = resolveHomeAlerts(
        focusItem: focus,
        recentRescheduleEvents: [event1, event2],
        triggeredPriceAlerts: [alert1, alert2],
        rainAlerts: [rain1, rain2],
      );
      expect(alerts.length, 2);
      expect(alerts[0].rescheduleEvent?.taskId, 'task_1');
      expect(alerts[1].rescheduleEvent?.taskId, 'task_2');

      // When only focus rain alert exists, Alerts resolves empty cleanly.
      final weatherFocus = resolveTodaysFocus(
        now: now,
        triggeredPriceAlerts: const [],
        sprayTasks: const [],
        recentRescheduleEvents: const [],
        spraySuitability: null,
        rainAlerts: [rain1],
      );
      expect(
        resolveHomeAlerts(
          focusItem: weatherFocus,
          recentRescheduleEvents: const [],
          triggeredPriceAlerts: const [],
          rainAlerts: [rain1],
        ),
        isEmpty,
      );
    });
  });

  group('WeatherHeroCard scene selection across WMO groups & day/night', () {
    // 2026-12-17: 04:00 UTC = 09:00 PKT (day), 16:00 UTC = 21:00 PKT (night)
    final karachiDay = DateTime.utc(2026, 12, 17, 4, 0);
    final karachiNight = DateTime.utc(2026, 12, 17, 16, 0);

    test('resolveWeatherScene maps every WeatherCategory and Karachi day/night cleanly', () {
      expect(resolveWeatherScene(WeatherCategory.clear, karachiDay), WeatherSceneType.clearDay);
      expect(resolveWeatherScene(WeatherCategory.clear, karachiNight), WeatherSceneType.clearNight);
      expect(resolveWeatherScene(WeatherCategory.partlyCloudy, karachiDay), WeatherSceneType.partlyCloudyDay);
      expect(resolveWeatherScene(WeatherCategory.partlyCloudy, karachiNight), WeatherSceneType.partlyCloudyNight);
      expect(resolveWeatherScene(WeatherCategory.cloudy, karachiDay), WeatherSceneType.overcast);
      expect(resolveWeatherScene(WeatherCategory.fog, karachiDay), WeatherSceneType.fog);
      expect(resolveWeatherScene(WeatherCategory.drizzle, karachiDay), WeatherSceneType.rain);
      expect(resolveWeatherScene(WeatherCategory.rain, karachiDay), WeatherSceneType.rain);
      expect(resolveWeatherScene(WeatherCategory.heavyRain, karachiDay), WeatherSceneType.rain);
      expect(resolveWeatherScene(WeatherCategory.snow, karachiDay), WeatherSceneType.rain);
      expect(resolveWeatherScene(WeatherCategory.thunderstorm, karachiNight), WeatherSceneType.thunderstorm);
      expect(resolveWeatherScene(WeatherCategory.unknown, karachiDay), WeatherSceneType.clearDay);
      expect(resolveWeatherScene(WeatherCategory.unknown, karachiNight), WeatherSceneType.clearNight);
    });

    testWidgets('WeatherHeroCard switches WeatherSceneBackdrop scene key for WMO + fake clock', (tester) async {
      final cases = <(int wmoCode, DateTime clock, WeatherSceneType expected)>[
        (0, karachiDay, WeatherSceneType.clearDay),
        (0, karachiNight, WeatherSceneType.clearNight),
        (2, karachiDay, WeatherSceneType.partlyCloudyDay),
        (2, karachiNight, WeatherSceneType.partlyCloudyNight),
        (3, karachiDay, WeatherSceneType.overcast),
        (45, karachiDay, WeatherSceneType.fog),
        (63, karachiDay, WeatherSceneType.rain),
        (95, karachiNight, WeatherSceneType.thunderstorm),
      ];

      for (final (wmo, clock, expected) in cases) {
        final modified = _cloneWithWeatherCode(
          sampleForecast,
          wmoCode: wmo,
          karachiInstant: clock,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: WeatherHeroCard(
                  forecast: modified,
                  spraySuitability: SprayAdvisor.evaluateDay(
                    modified,
                    modified.daily.first.date,
                  ),
                  activeLanguage: AppLanguage.english,
                  currentTime: clock,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(ValueKey('weather_hero_scene_${expected.name}')),
          findsOneWidget,
          reason: 'Failed scene assertion for WMO $wmo at $clock',
        );
      }
    });

    testWidgets('WeatherHeroCard shows honest offline banner & WeatherErrorCard handles timeout/retry', (tester) async {
      final cachedForecast = _cloneWithWeatherCode(
        sampleForecast,
        wmoCode: 1,
        karachiInstant: karachiDay,
        isFromCache: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: WeatherHeroCard(
                forecast: cachedForecast,
                spraySuitability: null,
                activeLanguage: AppLanguage.english,
                currentTime: karachiDay,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('(offline)'), findsOneWidget);

      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WeatherErrorCard(
              error: const WeatherUnavailable(WeatherErrorReason.timeout),
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('timed out'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });
  });

  group('Motion helpers, reduced motion & Home empty/greeting states', () {
    testWidgets('CountUpNumber animates and lands cleanly on the exact real value', (tester) async {
      var target = 3876;
      late StateSetter outerSetState;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              return Scaffold(
                body: CountUpNumber(
                  value: target,
                  builder: (_, val) => Text('${val.round()}'),
                ),
              );
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('3876'), findsOneWidget);

      outerSetState(() => target = 4150);
      await tester.pumpAndSettle();
      expect(find.text('4150'), findsOneWidget);
    });

    testWidgets('Reduced motion skips animation and settles on exact value on frame 1', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Column(
                children: [
                  StaggeredEntrance(
                    index: 3,
                    child: CountUpNumber(
                      value: 29,
                      builder: (_, val) => Text('Temp: ${val.round()}'),
                    ),
                  ),
                  const ShimmerSkeletonBox(width: 100, height: 24),
                  WeatherSceneBackdrop(
                    sceneType: WeatherSceneType.clearDay,
                    animateAmbient: true,
                    child: const SizedBox(height: 60, width: 120),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Frame 1 immediately shows final value with zero motion delay
      await tester.pump();
      expect(find.text('Temp: 29'), findsOneWidget);
    });

    testWidgets('HomeHeader renders time-of-day greetings with and without farmer name', (tester) async {
      Widget buildHeader(DateTime instant, String name, AppLanguage lang) {
        return MaterialApp(
          theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: lang.locale,
          home: Scaffold(
            body: HomeHeader(
              firstName: name,
              cityName: 'Multan',
              date: instant,
              now: instant,
              unreadNotifications: 0,
              activeLanguage: lang,
              onNotificationTap: () {},
              onAvatarTap: () {},
            ),
          ),
        );
      }

      // 08:00 PKT = 03:00 UTC -> Morning
      await tester.pumpWidget(
        buildHeader(DateTime.utc(2026, 12, 17, 3), 'Ali', AppLanguage.english),
      );
      expect(find.text('Good morning, Ali'), findsOneWidget);

      // 14:00 PKT = 09:00 UTC -> Afternoon without name
      await tester.pumpWidget(
        buildHeader(DateTime.utc(2026, 12, 17, 9), '', AppLanguage.english),
      );
      expect(find.text('Good afternoon'), findsOneWidget);

      // 20:00 PKT = 15:00 UTC -> Evening in Roman Urdu
      await tester.pumpWidget(
        buildHeader(DateTime.utc(2026, 12, 17, 15), 'Babar', AppLanguage.romanUrdu),
      );
      expect(find.text('Sham bakhair, Babar'), findsOneWidget);
    });

    testWidgets('Empty crops renders Add your crops card and opens EditFarmProfileSheet on tap', (tester) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.preferredLocale: 'en',
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
          onboardingStatusProvider.overrideWithValue(OnboardingStep.done),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
          weatherRepositoryProvider.overrideWithValue(
            _FixedWeatherRepo((_) async => sampleForecast),
          ),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 4)),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      await container.read(farmProfileProvider.notifier).saveProfile(
            FarmProfile(
              fullName: 'Tariq',
              cityId: 'multan',
              landAcres: 2.0,
              crops: const [],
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

      final addCard = find.byKey(const ValueKey('home_empty_crops_card'));
      await tester.ensureVisible(addCard);
      expect(addCard, findsOneWidget);
      expect(find.text('Add your crops'), findsOneWidget);
      expect(find.byType(MyCropsStrip), findsOneWidget);

      final cta = find.byKey(const ValueKey('home_add_crops_cta'));
      await tester.ensureVisible(cta);
      await tester.tap(cta);
      await tester.pumpAndSettle();

      expect(find.text('Edit farm profile'), findsOneWidget);
    });

    testWidgets('Home alerts hide duplicate focus item, cap at 2 cards, and View all opens Notifications', (tester) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.preferredLocale: 'en',
      });
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.utc(2026, 12, 17, 4);
      final tomorrow = DateTime.utc(2026, 12, 18, 4);
      final dayAfter = DateTime.utc(2026, 12, 19, 4);

      final alert1 = PriceAlert(
        id: 'pa_focus',
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 3800,
        createdAt: now,
        status: PriceAlertStatus.triggered,
        triggeredAt: now,
        triggeredPrice: 3950,
      );
      final alert2 = PriceAlert(
        id: 'pa_second',
        cropId: 'cotton',
        cityId: 'lahore',
        targetPrice: 8000,
        createdAt: now,
        status: PriceAlertStatus.triggered,
        triggeredAt: now,
        triggeredPrice: 8250,
      );
      final event1 = RescheduleEvent(
        taskId: 't_r_1',
        cropId: 'rice',
        oldDate: now,
        newDate: tomorrow,
        reason: RescheduleReason.rain,
        at: now,
      );
      final event2 = RescheduleEvent(
        taskId: 't_r_2',
        cropId: 'maize',
        oldDate: now,
        newDate: dayAfter,
        reason: RescheduleReason.wind,
        at: now,
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
          onboardingStatusProvider.overrideWithValue(OnboardingStep.done),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
          weatherRepositoryProvider.overrideWithValue(
            _FixedWeatherRepo((_) async => sampleForecast),
          ),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          homeNowProvider.overrideWithValue(() => now),
          triggeredAlertsProvider.overrideWithValue([alert1, alert2]),
          recentRescheduleEventsProvider.overrideWithValue([event1, event2]),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Today's focus owns pa_focus -> Alerts does NOT duplicate it, shows max 2 items + View all.
      expect(find.byKey(const ValueKey('home_focus_priceAlert')), findsOneWidget);
      expect(find.byKey(const ValueKey('home_todays_focus_cta')), findsOneWidget);
      expect(find.byKey(const ValueKey('home_price_alert_pa_focus')), findsNothing);
      expect(find.byKey(const ValueKey('home_alerts_section')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home_alerts_section')),
          matching: find.byType(AlertCard),
        ),
        findsNWidgets(2),
      );

      await tester.ensureVisible(find.text('View all'));
      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsOneWidget);
    });
  });
}
