import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';
import '../../diseases/domain/treatment.dart';
import '../../diseases/domain/treatment_repository.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../store/domain/product_repository.dart';
import '../../weather/domain/demo_weather_controller.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/domain/spray_advisor.dart';
import '../../weather/domain/weather_forecast.dart';
import '../../weather/domain/weather_unavailable.dart';
import '../../weather/presentation/weather_providers.dart';
import '../presentation/scheduler_providers.dart';
import 'reschedule_event.dart';
import 'spray_task.dart';

/// Result returned by [SpraySchedulerService.scheduleSpray].
@immutable
class ScheduleSprayResult {
  const ScheduleSprayResult({
    required this.task,
    required this.isSafe,
    this.daySuitability,
  });

  final SprayTask task;
  final bool isSafe;
  final SpraySuitability? daySuitability;
}

/// Forecast calendar day paired with rule-based spray suitability.
@immutable
class DaySuitability {
  const DaySuitability({
    required this.date,
    required this.daily,
    required this.suitability,
  });

  final DateTime date;
  final DailyForecast daily;
  final SpraySuitability suitability;
}

/// Single entry point for rule-based spray planning and weather-aware rescheduling.
///
/// Safe for both UI screens and future AI agent tool execution: all dates and
/// safety checks come deterministically from [SprayAdvisor] and the forecast.
class SpraySchedulerService {
  SpraySchedulerService({
    required this.readForecast,
    required this.readTasks,
    required this.saveTasks,
    required this.appendEvents,
    required this.readFarmerAcres,
    this.treatmentRepository,
    this.productRepository,
    this.onNeedsAttention,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const int maxAutoReschedules = 3;

  final Future<WeatherForecast> Function() readForecast;
  final List<SprayTask> Function() readTasks;
  final Future<void> Function(List<SprayTask> tasks) saveTasks;
  final Future<void> Function(List<RescheduleEvent> events) appendEvents;
  final double Function() readFarmerAcres;
  final TreatmentRepository? treatmentRepository;
  final ProductRepository? productRepository;
  final void Function(List<SprayNeedsAttentionEvent> events)? onNeedsAttention;
  final DateTime Function() _now;

  int _idSequence = 0;
  Future<List<RescheduleEvent>>? _inFlightEvaluation;

  /// Pure rule helper listing upcoming days in [forecast] from [fromDate] onward.
  static List<DaySuitability> suggestSafeDaysInForecast({
    required WeatherForecast forecast,
    DateTime? fromDate,
  }) {
    if (forecast.daily.isEmpty) return const [];
    final startDay = KarachiTime.karachiDay(
      fromDate ?? forecast.daily.first.date,
    );

    final days = <DaySuitability>[];
    for (final daily in forecast.daily) {
      final dayKey = KarachiTime.karachiDay(daily.date);
      if (dayKey.isBefore(startDay)) continue;
      days.add(
        DaySuitability(
          date: dayKey,
          daily: daily,
          suitability: SprayAdvisor.evaluateDay(forecast, dayKey),
        ),
      );
    }
    return List<DaySuitability>.unmodifiable(days);
  }

  /// Pure helper returning [SpraySuitability] if [date] is covered by [forecast].
  static SpraySuitability? sprayWindowForDay(
    WeatherForecast forecast,
    DateTime date,
  ) {
    final dayKey = KarachiTime.karachiDay(date);
    final coversDay = forecast.daily.any(
      (d) => KarachiTime.karachiDay(d.date) == dayKey,
    );
    if (!coversDay) return null;
    return SprayAdvisor.evaluateDay(forecast, dayKey);
  }

  /// Lists forecast days from [fromDate] (or today) with their suitability.
  Future<List<DaySuitability>> suggestSafeDays({
    DateTime? fromDate,
    WeatherForecast? forecastOverride,
  }) async {
    final forecast = forecastOverride ?? await readForecast();
    final anchor = fromDate ?? KarachiTime.karachiDay(_now());
    return suggestSafeDaysInForecast(forecast: forecast, fromDate: anchor);
  }

  /// Returns spray suitability and best window for [date], or null if outside forecast.
  Future<SpraySuitability?> sprayWindowFor(
    DateTime date, {
    WeatherForecast? forecastOverride,
  }) async {
    final forecast = forecastOverride ?? await readForecast();
    return sprayWindowForDay(forecast, date);
  }

  /// Plans a spray on the first safe (`good`) day on/after [fromDate] within the
  /// active 7-day forecast, or flags the task as `needsAttention` if none exists.
  ///
  /// When [explicitDate] is provided (UI date selection within the forecast),
  /// schedules directly onto that date after checking forecast coverage.
  Future<ScheduleSprayResult> scheduleSpray({
    required String cropId,
    String? diseaseId,
    String? productId,
    Treatment? treatment,
    LocalizedText? productName,
    DateTime? fromDate,
    DateTime? explicitDate,
    double? acres,
    SprayTaskSource createdBy = SprayTaskSource.user,
    String? agentReason,
    WeatherForecast? forecastOverride,
  }) async {
    final forecast = forecastOverride ?? await readForecast();
    if (forecast.daily.isEmpty) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'No forecast days available for scheduling',
      );
    }

    var resolvedTreatment = treatment;
    final treatmentRepo = treatmentRepository;
    if (resolvedTreatment == null &&
        diseaseId != null &&
        diseaseId.isNotEmpty &&
        treatmentRepo != null) {
      try {
        resolvedTreatment = await treatmentRepo.getForDisease(diseaseId);
      } on DataUnavailable {
        resolvedTreatment = null;
      }
    }

    var resolvedProductName = productName;
    final productRepo = productRepository;
    if (resolvedProductName == null &&
        productId != null &&
        productId.isNotEmpty &&
        productRepo != null) {
      try {
        final product = await productRepo.getById(productId);
        resolvedProductName = product.names;
      } on DataUnavailable {
        resolvedProductName = null;
      }
    }

    final effectiveAcres = (acres != null && acres > 0)
        ? acres
        : readFarmerAcres();
    final safeAcres = effectiveAcres > 0 ? effectiveAcres : 1.0;

    final SprayMedicineSnapshot? medicineSnapshot =
        (resolvedTreatment?.activeIngredient != null ||
            resolvedProductName != null)
        ? SprayMedicineSnapshot(
            activeIngredient: resolvedTreatment?.activeIngredient,
            productName: resolvedProductName,
          )
        : null;

    final SprayDosageSnapshot? dosageSnapshot =
        (resolvedTreatment != null &&
            resolvedTreatment.hasChemicalMedicine &&
            resolvedTreatment.dosagePerAcre != null)
        ? SprayDosageSnapshot(
            amountPerAcre: resolvedTreatment.dosagePerAcre!.amount,
            unit: resolvedTreatment.dosagePerAcre!.unit,
            waterPerAcreLitres: resolvedTreatment.waterPerAcreLitres,
            applicationIntervalDays: resolvedTreatment.applicationIntervalDays,
          )
        : null;

    final nowTime = _now();
    final todayDay = KarachiTime.karachiDay(nowTime);
    final firstForecastDay = KarachiTime.karachiDay(forecast.daily.first.date);
    final lastForecastDay = KarachiTime.karachiDay(forecast.daily.last.date);
    final minAllowedDay =
        todayDay.isAfter(firstForecastDay) ? todayDay : firstForecastDay;

    late final DateTime chosenDay;
    late final SprayWindowSlot chosenWindow;
    late final SprayTaskStatus status;
    RescheduleReason? reason;
    SpraySuitability? chosenSuitability;

    if (explicitDate != null) {
      final candidate = KarachiTime.karachiDay(explicitDate);
      if (candidate.isBefore(minAllowedDay) ||
          candidate.isAfter(lastForecastDay)) {
        chosenDay = minAllowedDay;
        chosenWindow = SprayWindowSlot.morning;
        status = SprayTaskStatus.needsAttention;
        reason = RescheduleReason.noSafeDayInForecast;
      } else {
        chosenDay = candidate;
        chosenSuitability = SprayAdvisor.evaluateDay(forecast, candidate);
        chosenWindow = SprayWindowSlot.fromSprayWindow(
          chosenSuitability.bestWindow,
        );
        status = SprayTaskStatus.scheduled;
      }
    } else {
      final requestedStart = KarachiTime.karachiDay(fromDate ?? nowTime);
      final searchStart = requestedStart.isBefore(minAllowedDay)
          ? minAllowedDay
          : requestedStart;

      if (searchStart.isAfter(lastForecastDay)) {
        chosenDay = lastForecastDay;
        chosenWindow = SprayWindowSlot.morning;
        status = SprayTaskStatus.needsAttention;
        reason = RescheduleReason.noSafeDayInForecast;
      } else {
        final candidates = suggestSafeDaysInForecast(
          forecast: forecast,
          fromDate: searchStart,
        );
        DaySuitability? safeMatch;
        for (final entry in candidates) {
          if (entry.suitability.level == SpraySuitabilityLevel.good) {
            safeMatch = entry;
            break;
          }
        }

        if (safeMatch != null) {
          chosenDay = safeMatch.date;
          chosenSuitability = safeMatch.suitability;
          chosenWindow = SprayWindowSlot.fromSprayWindow(
            safeMatch.suitability.bestWindow,
          );
          status = SprayTaskStatus.scheduled;
        } else {
          chosenDay = searchStart;
          chosenSuitability = candidates.isNotEmpty
              ? candidates.first.suitability
              : SprayAdvisor.evaluateDay(forecast, searchStart);
          chosenWindow = SprayWindowSlot.morning;
          status = SprayTaskStatus.needsAttention;
          reason = RescheduleReason.noSafeDayInForecast;
        }
      }
    }

    _idSequence += 1;
    final task = SprayTask(
      id: 'st_${nowTime.toUtc().microsecondsSinceEpoch}_$_idSequence',
      cropId: cropId,
      diseaseId: diseaseId,
      productId: productId,
      medicine: medicineSnapshot,
      dosage: dosageSnapshot,
      acres: safeAcres,
      scheduledDate: chosenDay,
      window: chosenWindow,
      status: status,
      originalDate: chosenDay,
      rescheduleCount: 0,
      lastRescheduleReason: reason,
      createdBy: createdBy,
      agentReason: agentReason,
      createdAt: nowTime.toUtc(),
    );

    final updated = List<SprayTask>.unmodifiable([task, ...readTasks()]);
    await saveTasks(updated);

    return ScheduleSprayResult(
      task: task,
      isSafe: status != SprayTaskStatus.needsAttention,
      daySuitability: chosenSuitability,
    );
  }

  /// Evaluates all active upcoming sprays against the effective forecast and
  /// moves any task on an AVOID day to the next safe day after it.
  ///
  /// Idempotent: repeated calls on the same forecast leave already-safe and
  /// needsAttention tasks untouched. Past tasks are never auto-rescheduled.
  Future<List<RescheduleEvent>> evaluateReschedules({
    DateTime? now,
    WeatherForecast? forecastOverride,
  }) {
    if (_inFlightEvaluation != null) return _inFlightEvaluation!;
    final future = _runEvaluateReschedules(
      now: now,
      forecastOverride: forecastOverride,
    );
    _inFlightEvaluation = future;
    future.whenComplete(() {
      if (identical(_inFlightEvaluation, future)) {
        _inFlightEvaluation = null;
      }
    });
    return future;
  }

  Future<List<RescheduleEvent>> _runEvaluateReschedules({
    DateTime? now,
    WeatherForecast? forecastOverride,
  }) async {
    final currentTasks = readTasks();
    final hasCandidates = currentTasks.any((t) => t.isActiveForAutoReschedule);
    if (!hasCandidates) return const [];

    final WeatherForecast forecast;
    try {
      forecast = forecastOverride ?? await readForecast();
    } on WeatherUnavailable {
      return const [];
    } on DataUnavailable {
      return const [];
    }
    if (forecast.daily.isEmpty) return const [];

    final evalTime = now ?? _now();
    final todayDay = KarachiTime.karachiDay(evalTime);
    final firstForecastDay = KarachiTime.karachiDay(forecast.daily.first.date);
    final lastForecastDay = KarachiTime.karachiDay(forecast.daily.last.date);

    final events = <RescheduleEvent>[];
    final attentionEvents = <SprayNeedsAttentionEvent>[];
    var changedAny = false;

    final updatedTasks = readTasks()
        .map((task) {
          if (!task.isActiveForAutoReschedule) return task;

          final taskDay = KarachiTime.karachiDay(task.scheduledDate);
          if (taskDay.isBefore(todayDay)) return task;
          if (taskDay.isBefore(firstForecastDay) ||
              taskDay.isAfter(lastForecastDay)) {
            return task;
          }

          final suitability = SprayAdvisor.evaluateDay(forecast, taskDay);
          if (suitability.level == SpraySuitabilityLevel.good ||
              suitability.level == SpraySuitabilityLevel.caution) {
            return task;
          }

          final avoidReason = _priorityAvoidReason(suitability.reasons);

          if (task.rescheduleCount >= maxAutoReschedules) {
            changedAny = true;
            attentionEvents.add(
              SprayNeedsAttentionEvent(
                taskId: task.id,
                cropId: task.cropId,
                scheduledDate: taskDay,
                reason: avoidReason,
                at: evalTime.toUtc(),
                isSimulated: _isDailySimulated(forecast, taskDay),
              ),
            );
            return task.copyWith(
              status: SprayTaskStatus.needsAttention,
              lastRescheduleReason: avoidReason,
            );
          }

          final nextDayCandidates = suggestSafeDaysInForecast(
            forecast: forecast,
            fromDate: taskDay.add(const Duration(days: 1)),
          );
          DaySuitability? nextSafe;
          for (final candidate in nextDayCandidates) {
            if (candidate.suitability.level == SpraySuitabilityLevel.good) {
              nextSafe = candidate;
              break;
            }
          }

          if (nextSafe == null) {
            changedAny = true;
            attentionEvents.add(
              SprayNeedsAttentionEvent(
                taskId: task.id,
                cropId: task.cropId,
                scheduledDate: taskDay,
                reason: RescheduleReason.noSafeDayInForecast,
                at: evalTime.toUtc(),
                isSimulated: _isDailySimulated(forecast, taskDay),
              ),
            );
            return task.copyWith(
              status: SprayTaskStatus.needsAttention,
              lastRescheduleReason: RescheduleReason.noSafeDayInForecast,
            );
          }

          changedAny = true;
          final isSimulatedDay = _isDailySimulated(forecast, taskDay);
          events.add(
            RescheduleEvent(
              taskId: task.id,
              cropId: task.cropId,
              oldDate: taskDay,
              newDate: nextSafe.date,
              reason: avoidReason,
              at: evalTime.toUtc(),
              isSimulated: isSimulatedDay,
            ),
          );

          return task.copyWith(
            scheduledDate: nextSafe.date,
            window: SprayWindowSlot.fromSprayWindow(
              nextSafe.suitability.bestWindow,
            ),
            status: SprayTaskStatus.rescheduled,
            rescheduleCount: task.rescheduleCount + 1,
            lastRescheduleReason: avoidReason,
          );
        })
        .toList(growable: false);

    if (!changedAny) return const [];

    await saveTasks(List<SprayTask>.unmodifiable(updatedTasks));
    if (events.isNotEmpty) {
      await appendEvents(List<RescheduleEvent>.unmodifiable(events));
    }
    if (attentionEvents.isNotEmpty) {
      onNeedsAttention?.call(
        List<SprayNeedsAttentionEvent>.unmodifiable(attentionEvents),
      );
    }
    return List<RescheduleEvent>.unmodifiable(events);
  }

  /// Re-checks a `needsAttention` task against the current forecast and
  /// schedules it onto the next safe day if one became available.
  Future<SprayTask?> recheckNeedsAttention(
    String taskId, {
    DateTime? now,
    WeatherForecast? forecastOverride,
  }) async {
    final tasks = readTasks();
    SprayTask? target;
    for (final t in tasks) {
      if (t.id == taskId) {
        target = t;
        break;
      }
    }
    if (target == null || target.status != SprayTaskStatus.needsAttention) {
      return target;
    }
    if (target.rescheduleCount >= maxAutoReschedules) {
      return target;
    }

    final forecast = forecastOverride ?? await readForecast();
    if (forecast.daily.isEmpty) return target;

    final evalTime = now ?? _now();
    final todayDay = KarachiTime.karachiDay(evalTime);
    final taskDay = KarachiTime.karachiDay(target.scheduledDate);
    final searchFrom = taskDay.isBefore(todayDay) ? todayDay : taskDay;

    final candidates = suggestSafeDaysInForecast(
      forecast: forecast,
      fromDate: searchFrom,
    );
    DaySuitability? safeMatch;
    for (final entry in candidates) {
      if (entry.suitability.level == SpraySuitabilityLevel.good) {
        safeMatch = entry;
        break;
      }
    }
    if (safeMatch == null) return target;

    final movedDate = safeMatch.date;
    final movedFromPrevious = movedDate != KarachiTime.karachiDay(target.originalDate);
    final nextTask = target.copyWith(
      scheduledDate: movedDate,
      window: SprayWindowSlot.fromSprayWindow(safeMatch.suitability.bestWindow),
      status: movedFromPrevious
          ? SprayTaskStatus.rescheduled
          : SprayTaskStatus.scheduled,
      rescheduleCount: movedFromPrevious
          ? target.rescheduleCount + 1
          : target.rescheduleCount,
    );

    final updatedList = tasks
        .map((t) => t.id == taskId ? nextTask : t)
        .toList(growable: false);
    await saveTasks(List<SprayTask>.unmodifiable(updatedList));

    if (movedDate != taskDay) {
      await appendEvents([
        RescheduleEvent(
          taskId: target.id,
          cropId: target.cropId,
          oldDate: taskDay,
          newDate: movedDate,
          reason: target.lastRescheduleReason ?? RescheduleReason.noData,
          at: evalTime.toUtc(),
          isSimulated: _isDailySimulated(forecast, taskDay),
        ),
      ]);
    }
    return nextTask;
  }

  static RescheduleReason _priorityAvoidReason(List<SprayReason> reasons) {
    if (reasons.contains(SprayReason.rainExpected)) {
      return RescheduleReason.rain;
    }
    if (reasons.contains(SprayReason.tooWindy)) {
      return RescheduleReason.wind;
    }
    if (reasons.contains(SprayReason.tooHot)) {
      return RescheduleReason.heat;
    }
    return RescheduleReason.noData;
  }

  static bool _isDailySimulated(WeatherForecast forecast, DateTime dayKey) {
    for (final daily in forecast.daily) {
      if (KarachiTime.karachiDay(daily.date) == dayKey) {
        return daily.isSimulated;
      }
    }
    return false;
  }
}

final spraySchedulerServiceProvider = Provider<SpraySchedulerService>((ref) {
  return SpraySchedulerService(
    readForecast: () async {
      final live = await ref.read(weatherForecastProvider.future);
      final simDate = ref.read(demoWeatherControllerProvider).simulatedRainDate;
      return overlayRainSimulation(live, simDate);
    },
    readTasks: () => ref.read(sprayTasksProvider),
    saveTasks: (tasks) async {
      if (!ref.mounted) return;
      await ref.read(sprayTasksProvider.notifier).replaceAll(tasks);
    },
    appendEvents: (events) async {
      if (!ref.mounted) return;
      await ref.read(rescheduleEventsProvider.notifier).appendEvents(events);
    },
    readFarmerAcres: () => ref.read(farmProfileProvider)?.landAcres ?? 1.0,
    treatmentRepository: ref.read(treatmentRepositoryProvider),
    productRepository: ref.read(productRepositoryProvider),
    onNeedsAttention: (events) {
      if (!ref.mounted) return;
      ref.read(sprayNeedsAttentionBusProvider).emit(events);
    },
    now: () => ref.read(schedulerNowProvider)(),
  );
});
