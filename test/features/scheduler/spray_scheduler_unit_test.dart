import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/diseases/domain/treatment.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/domain/dosage_planner.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_scheduler_service.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/weather/data/weather_cache.dart';
import 'package:fasalguard/features/weather/domain/demo_weather_controller.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/spray_advisor.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';

enum _DayConditionKind { good, caution, avoidRain, avoidWind, avoidHeat }

WeatherForecast _buildSyntheticForecast(
  List<_DayConditionKind> kinds, {
  DateTime? startKarachiDay,
}) {
  final day0 = startKarachiDay ?? DateTime.utc(2026, 12, 17);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];

  for (var d = 0; d < kinds.length; d++) {
    final dayKey = day0.add(Duration(days: d));
    final dayStartUtc = dayKey.subtract(KarachiTime.karachiOffset);
    final kind = kinds[d];

    final int wmoCode;
    final int dailyProbMax;
    final double dailyPrecip;
    final double windMax;
    final double tempMax;

    switch (kind) {
      case _DayConditionKind.good:
        wmoCode = 0;
        dailyProbMax = 10;
        dailyPrecip = 0.0;
        windMax = 9.0;
        tempMax = 26.0;
      case _DayConditionKind.caution:
        wmoCode = 2;
        dailyProbMax = 35;
        dailyPrecip = 0.4;
        windMax = 17.0;
        tempMax = 32.0;
      case _DayConditionKind.avoidRain:
        wmoCode = 63;
        dailyProbMax = 90;
        dailyPrecip = 12.0;
        windMax = 12.0;
        tempMax = 24.0;
      case _DayConditionKind.avoidWind:
        wmoCode = 1;
        dailyProbMax = 10;
        dailyPrecip = 0.0;
        windMax = 26.0;
        tempMax = 26.0;
      case _DayConditionKind.avoidHeat:
        wmoCode = 0;
        dailyProbMax = 5;
        dailyPrecip = 0.0;
        windMax = 8.0;
        tempMax = 41.0;
    }

    daily.add(
      DailyForecast(
        date: dayStartUtc,
        weatherCode: wmoCode,
        tempMaxC: tempMax,
        tempMinC: 14.0,
        precipitationProbabilityMax: dailyProbMax,
        precipitationSumMm: dailyPrecip,
        windSpeedMaxKmh: windMax,
        sunrise: dayStartUtc.add(const Duration(hours: 6)),
        sunset: dayStartUtc.add(const Duration(hours: 17)),
      ),
    );

    for (var h = 0; h < 24; h++) {
      final t = dayStartUtc.add(Duration(hours: h));
      final int prob = switch (kind) {
        _DayConditionKind.good => 5,
        _DayConditionKind.caution => 35,
        _DayConditionKind.avoidRain => 85,
        _DayConditionKind.avoidWind => 5,
        _DayConditionKind.avoidHeat => 5,
      };
      final double precip = kind == _DayConditionKind.avoidRain ? 2.0 : 0.0;
      final double wind = switch (kind) {
        _DayConditionKind.caution => 17.0,
        _DayConditionKind.avoidWind => 25.0,
        _ => 8.0,
      };
      final double temp = kind == _DayConditionKind.avoidHeat ? 40.0 : 25.0;

      hourly.add(
        HourlyPoint(
          time: t,
          temperatureC: temp,
          precipitationProbability: prob,
          precipitationMm: precip,
          windSpeedKmh: wind,
          weatherCode: wmoCode,
        ),
      );
    }
  }

  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: day0.subtract(KarachiTime.karachiOffset).add(const Duration(hours: 10)),
      temperatureC: 25.0,
      relativeHumidity: 50,
      weatherCode: 0,
      windSpeedKmh: 8.0,
      precipitationMm: 0.0,
    ),
    hourly: List<HourlyPoint>.unmodifiable(hourly),
    daily: List<DailyForecast>.unmodifiable(daily),
    fetchedAt: DateTime.utc(2026, 12, 17, 5),
    isFromCache: false,
  );
}

class _FakeWeatherRepo implements WeatherRepository {
  _FakeWeatherRepo(this.forecast);

  WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    return forecast;
  }
}

void main() {
  final day0 = DateTime.utc(2026, 12, 17);
  final anchorNow = DateTime.utc(2026, 12, 17, 4); // 09:00 PKT on Dec 17

  group('DosagePlanner', () {
    test('scales medicine and water totals with sensible rounding and handles non-chemical treatments', () {
      const chemTreatment = Treatment(
        id: 't_rust',
        diseaseId: 'wheat_leaf_rust',
        medicineProductIds: ['p1'],
        activeIngredient: 'Propiconazole 25% EC',
        dosagePerAcre: Dosage(amount: 200, unit: 'ml'),
        waterPerAcreLitres: 100,
        applicationIntervalDays: 14,
        maxApplications: 2,
        preHarvestIntervalDays: 21,
        bestSprayConditions: LocalizedText(en: 'Calm', ur: 'پرسکون', urLatn: 'Pur-sukoon'),
        safetyNotes: LocalizedText(en: 'Gloves', ur: 'دستانے', urLatn: 'Dastane'),
        culturalAdvice: LocalizedText(en: 'Monitor', ur: 'نگرانی', urLatn: 'Nigrani'),
        verified: false,
        sourceNote: 'Demo dosage. Must be verified with an agricultural expert before real use.',
        isDemo: true,
      );

      final plan = DosagePlanner.fromTreatment(chemTreatment, acres: 4.5);
      expect(plan.hasChemicalDosage, isTrue);
      expect(plan.totalMedicineAmount, 900.0);
      expect(plan.medicineUnit, 'ml');
      expect(plan.totalWaterLitres, 450.0);
      expect(DosagePlanner.formatAmount(900.0), '900');

      final smallPlan = DosagePlanner.compute(
        dosagePerAcreAmount: 12.5,
        unit: 'g',
        waterPerAcreLitres: 85,
        acres: 1.5,
      );
      expect(smallPlan.totalMedicineAmount, 18.8);
      expect(DosagePlanner.formatAmount(18.8), '18.8');

      const culturalOnly = Treatment(
        id: 't_clcv',
        diseaseId: 'cotton_leaf_curl_virus',
        medicineProductIds: [],
        activeIngredient: null,
        dosagePerAcre: null,
        waterPerAcreLitres: null,
        applicationIntervalDays: null,
        maxApplications: 0,
        preHarvestIntervalDays: 0,
        bestSprayConditions: LocalizedText(en: 'Clean', ur: 'صفائی', urLatn: 'Safai'),
        safetyNotes: LocalizedText(en: 'Inspect', ur: 'معائنہ', urLatn: 'Moaina'),
        culturalAdvice: LocalizedText(en: 'Rogue', ur: 'تلف', urLatn: 'Talaf'),
        verified: false,
        sourceNote: 'Demo dosage. Must be verified with an agricultural expert before real use.',
        isDemo: true,
      );
      final noChem = DosagePlanner.fromTreatment(culturalOnly, acres: 4.5);
      expect(noChem.hasChemicalDosage, isFalse);
      expect(DosagePlanner.fromTreatment(null, acres: 4.5).hasChemicalDosage, isFalse);
    });
  });

  group('SpraySchedulerService scheduling rules', () {
    test('picks first safe day skipping avoid/caution and handles no-safe-day as needsAttention', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final forecast = _buildSyntheticForecast([
        _DayConditionKind.avoidRain, // Dec 17
        _DayConditionKind.caution, // Dec 18
        _DayConditionKind.good, // Dec 19 <- expected first safe day
        _DayConditionKind.good,
      ], startKarachiDay: day0);

      var tasks = const <SprayTask>[];
      var events = const <RescheduleEvent>[];
      final service = SpraySchedulerService(
        readForecast: () async => forecast,
        readTasks: () => tasks,
        saveTasks: (next) async => tasks = next,
        appendEvents: (next) async => events = [...next, ...events],
        readFarmerAcres: () => 4.5,
        now: () => anchorNow,
      );

      final res = await service.scheduleSpray(
        cropId: 'wheat',
        diseaseId: 'wheat_leaf_rust',
        createdBy: SprayTaskSource.agent,
        agentReason: 'Yellow rust detected',
      );
      expect(res.isSafe, isTrue);
      expect(res.task.status, SprayTaskStatus.scheduled);
      expect(res.task.scheduledDate, DateTime.utc(2026, 12, 19));
      expect(res.task.window, SprayWindowSlot.morning);
      expect(res.task.createdBy, SprayTaskSource.agent);
      expect(res.task.acres, 4.5);

      // Forecast beyond available range -> needsAttention
      final outOfRange = await service.scheduleSpray(
        cropId: 'wheat',
        fromDate: day0.add(const Duration(days: 10)),
      );
      expect(outOfRange.isSafe, isFalse);
      expect(outOfRange.task.status, SprayTaskStatus.needsAttention);
      expect(
        outOfRange.task.lastRescheduleReason,
        RescheduleReason.noSafeDayInForecast,
      );

      // All-avoid forecast -> needsAttention
      final allAvoidForecast = _buildSyntheticForecast(
        List.filled(7, _DayConditionKind.avoidWind),
        startKarachiDay: day0,
      );
      final noSafeRes = await service.scheduleSpray(
        cropId: 'cotton',
        forecastOverride: allAvoidForecast,
      );
      expect(noSafeRes.isSafe, isFalse);
      expect(noSafeRes.task.status, SprayTaskStatus.needsAttention);
      expect(prefs.getStringList('unused'), isNull);
    });
  });

  group('Auto-reschedule engine invariants & persistence', () {
    test('moves AVOID day to next safe day, ignores caution/good/overdue/done/cancelled, preserves idempotency, enforces 3-move cap, and bounds event log to 20', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          schedulerNowProvider.overrideWithValue(() => anchorNow),
        ],
      );
      addTearDown(container.dispose);

      // Days: Dec 17=good, Dec 18=avoidRain, Dec 19=caution, Dec 20=good
      final forecast = _buildSyntheticForecast([
        _DayConditionKind.good, // Dec 17
        _DayConditionKind.avoidRain, // Dec 18
        _DayConditionKind.caution, // Dec 19
        _DayConditionKind.good, // Dec 20
        _DayConditionKind.good, // Dec 21
        _DayConditionKind.good, // Dec 22
        _DayConditionKind.good, // Dec 23
      ], startKarachiDay: day0);

      SprayTask makeTask({
        required String id,
        required DateTime date,
        SprayTaskStatus status = SprayTaskStatus.scheduled,
        int rescheduleCount = 0,
      }) {
        return SprayTask(
          id: id,
          cropId: 'wheat',
          acres: 3.0,
          scheduledDate: date,
          window: SprayWindowSlot.morning,
          status: status,
          originalDate: date,
          rescheduleCount: rescheduleCount,
          createdBy: SprayTaskSource.user,
          createdAt: anchorNow,
        );
      }

      await container.read(sprayTasksProvider.notifier).replaceAll([
        // Active task on Dec 18 (avoidRain) -> should move to Dec 20 (skipping Dec 19 caution)
        makeTask(id: 't_move', date: DateTime.utc(2026, 12, 18)),
        // Active task on Dec 19 (caution) -> MUST stay untouched
        makeTask(id: 't_caution', date: DateTime.utc(2026, 12, 19)),
        // Task at 3-reschedule cap on Dec 18 -> becomes needsAttention instead of moving
        makeTask(
          id: 't_capped',
          date: DateTime.utc(2026, 12, 18),
          status: SprayTaskStatus.rescheduled,
          rescheduleCount: 3,
        ),
        // Overdue past task (Dec 16) -> never auto-rescheduled
        makeTask(id: 't_past', date: DateTime.utc(2026, 12, 16)),
        // Completed task on Dec 18 -> ignored
        makeTask(
          id: 't_done',
          date: DateTime.utc(2026, 12, 18),
          status: SprayTaskStatus.completed,
        ),
        // Cancelled task on Dec 18 -> ignored
        makeTask(
          id: 't_cancel',
          date: DateTime.utc(2026, 12, 18),
          status: SprayTaskStatus.cancelled,
        ),
      ]);

      final service = container.read(spraySchedulerServiceProvider);
      final events1 = await service.evaluateReschedules(
        now: anchorNow,
        forecastOverride: forecast,
      );

      expect(events1.length, 1);
      expect(events1.first.taskId, 't_move');
      expect(events1.first.oldDate, DateTime.utc(2026, 12, 18));
      expect(events1.first.newDate, DateTime.utc(2026, 12, 20));
      expect(events1.first.reason, RescheduleReason.rain);

      final after = {
        for (final t in container.read(sprayTasksProvider)) t.id: t,
      };
      expect(after['t_move']!.status, SprayTaskStatus.rescheduled);
      expect(after['t_move']!.scheduledDate, DateTime.utc(2026, 12, 20));
      expect(after['t_move']!.originalDate, DateTime.utc(2026, 12, 18));
      expect(after['t_move']!.rescheduleCount, 1);
      expect(after['t_caution']!.scheduledDate, DateTime.utc(2026, 12, 19));
      expect(after['t_caution']!.status, SprayTaskStatus.scheduled);
      expect(after['t_capped']!.status, SprayTaskStatus.needsAttention);
      expect(after['t_capped']!.scheduledDate, DateTime.utc(2026, 12, 18));
      expect(after['t_past']!.isOverdue(anchorNow), isTrue);
      expect(after['t_past']!.scheduledDate, DateTime.utc(2026, 12, 16));
      expect(after['t_done']!.status, SprayTaskStatus.completed);
      expect(after['t_cancel']!.status, SprayTaskStatus.cancelled);

      // Idempotent second run on same forecast
      final events2 = await service.evaluateReschedules(
        now: anchorNow,
        forecastOverride: forecast,
      );
      expect(events2, isEmpty);

      // Persist & reload round-trip + bounded 20-entry log
      final manyEvents = [
        for (var i = 0; i < 25; i++)
          RescheduleEvent(
            taskId: 'task_$i',
            cropId: 'wheat',
            oldDate: day0,
            newDate: day0.add(const Duration(days: 1)),
            reason: RescheduleReason.rain,
            at: anchorNow.add(Duration(minutes: i)),
          ),
      ];
      await container
          .read(rescheduleEventsProvider.notifier)
          .appendEvents(manyEvents);

      final reloadedContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          schedulerNowProvider.overrideWithValue(() => anchorNow),
        ],
      );
      addTearDown(reloadedContainer.dispose);
      expect(reloadedContainer.read(sprayTasksProvider).length, 6);
      expect(
        reloadedContainer.read(rescheduleEventsProvider).length,
        RescheduleEvent.maxLogEntries,
      );
      expect(
        reloadedContainer.read(rescheduleEventsProvider).first.taskId,
        'task_24',
      );
    });

    test('reason priority favors rain over wind over heat', () async {
      final base = _buildSyntheticForecast([
        _DayConditionKind.good,
        _DayConditionKind.good,
      ], startKarachiDay: day0);

      // Build day 0 with rain + wind + heat simultaneously
      final combinedHourly = base.hourly
          .map(
            (h) => KarachiTime.karachiDay(h.time) == day0
                ? h.copyWith(
                    precipitationProbability: 85,
                    precipitationMm: 3.0,
                    windSpeedKmh: 28.0,
                    temperatureC: 42.0,
                  )
                : h,
          )
          .toList(growable: false);
      final combinedForecast = base.copyWith(hourly: combinedHourly);

      var tasks = [
        SprayTask(
          id: 'prio',
          cropId: 'wheat',
          acres: 2.0,
          scheduledDate: day0,
          window: SprayWindowSlot.morning,
          status: SprayTaskStatus.scheduled,
          originalDate: day0,
          createdBy: SprayTaskSource.user,
          createdAt: anchorNow,
        ),
      ];
      var events = <RescheduleEvent>[];
      final service = SpraySchedulerService(
        readForecast: () async => combinedForecast,
        readTasks: () => tasks,
        saveTasks: (n) async => tasks = n,
        appendEvents: (e) async => events = e,
        readFarmerAcres: () => 2.0,
        now: () => anchorNow,
      );

      final res = await service.evaluateReschedules();
      expect(res.length, 1);
      expect(events.length, 1);
      expect(res.first.reason, RescheduleReason.rain);
    });
  });

  group('DemoWeatherController simulation, cache safety & restart clearing', () {
    test('simulating rain marks day simulated, auto-reschedules once, Reset restores forecast without reverting task, and cache stays clean', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = WeatherCache(prefs);
      final liveForecast = _buildSyntheticForecast([
        _DayConditionKind.good,
        _DayConditionKind.good,
        _DayConditionKind.good,
        _DayConditionKind.good,
      ], startKarachiDay: day0);
      await cache.save(liveForecast);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          weatherRepositoryProvider.overrideWithValue(_FakeWeatherRepo(liveForecast)),
          schedulerNowProvider.overrideWithValue(() => anchorNow),
        ],
      );
      addTearDown(container.dispose);

      await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Ali',
          cityId: 'multan',
          landAcres: 4.0,
          crops: const ['wheat'],
          createdAt: day0,
        ),
      );

      // Schedule a task on Dec 18 (day index 1)
      final dec18 = day0.add(const Duration(days: 1));
      final scheduled = await container.read(spraySchedulerServiceProvider).scheduleSpray(
        cropId: 'wheat',
        explicitDate: dec18,
        forecastOverride: liveForecast,
      );
      expect(scheduled.task.scheduledDate, dec18);

      // Ensure live forecast loads
      await container.read(weatherForecastProvider.future);

      // Simulate rain on Dec 18
      container.read(demoWeatherControllerProvider.notifier).simulateRain(dec18);

      final effAsync = container.read(effectiveWeatherForecastProvider);
      expect(effAsync.hasValue, isTrue);
      final effForecast = effAsync.requireValue;
      expect(effForecast.daily[1].isSimulated, isTrue);
      final evalDec18 = SprayAdvisor.evaluateDay(effForecast, dec18);
      expect(evalDec18.level, SpraySuitabilityLevel.avoid);
      expect(evalDec18.reasons, contains(SprayReason.rainExpected));

      // Reschedule moves Dec 18 -> Dec 19 cleanly once
      final movedEvents = await container
          .read(spraySchedulerServiceProvider)
          .evaluateReschedules();
      expect(movedEvents.length, 1);
      expect(movedEvents.first.isSimulated, isTrue);
      expect(movedEvents.first.newDate, day0.add(const Duration(days: 2)));

      // Reset restores live weather view but does NOT revert rescheduled task
      container.read(demoWeatherControllerProvider.notifier).clear();
      final afterResetForecast =
          container.read(effectiveWeatherForecastProvider).requireValue;
      expect(afterResetForecast.daily[1].isSimulated, isFalse);
      expect(
        container.read(sprayTasksProvider).first.scheduledDate,
        day0.add(const Duration(days: 2)),
      );

      // Cache never stored simulated weather flags
      final cachedForecast = cache.loadFresh('multan', now: anchorNow)!;
      expect(cachedForecast.daily.any((d) => d.isSimulated), isFalse);

      // Simulated state clears on restart (fresh ProviderContainer)
      container.read(demoWeatherControllerProvider.notifier).simulateRain(dec18);
      final restarted = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          weatherRepositoryProvider.overrideWithValue(_FakeWeatherRepo(liveForecast)),
        ],
      );
      addTearDown(restarted.dispose);
      expect(restarted.read(demoWeatherControllerProvider).isActive, isFalse);
      expect(restarted.read(sprayTasksProvider).length, 1);
    });
  });
}
