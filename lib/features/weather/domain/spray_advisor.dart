import 'package:flutter/foundation.dart';

import 'karachi_time.dart';
import 'spray_rules.dart';
import 'weather_forecast.dart';

/// Recommended spray readiness level for a given day.
enum SpraySuitabilityLevel {
  good,
  caution,
  avoid,
}

/// Specific agronomic or data reasons affecting spray suitability.
enum SprayReason {
  rainExpected,
  tooWindy,
  tooHot,
  noDataAvailable,
}

/// Candidate local-time spray window (`startHour` inclusive to `endHour` exclusive).
@immutable
class SprayWindow {
  const SprayWindow({
    required this.startHour,
    required this.endHour,
  });

  final int startHour;
  final int endHour;

  bool get isMorning => startHour < 12;

  @override
  bool operator ==(Object other) =>
      other is SprayWindow &&
      other.startHour == startHour &&
      other.endHour == endHour;

  @override
  int get hashCode => Object.hash(startHour, endHour);
}

/// Day-level spray recommendation produced by [SprayAdvisor].
@immutable
class SpraySuitability {
  const SpraySuitability({
    required this.level,
    required this.reasons,
    required this.bestWindow,
  });

  final SpraySuitabilityLevel level;
  final List<SprayReason> reasons;
  final SprayWindow? bestWindow;
}

/// Upcoming significant rain alert derived from a weather forecast.
@immutable
class RainAlert {
  const RainAlert({
    required this.date,
    required this.precipitationProbabilityMax,
    required this.precipitationSumMm,
  });

  final DateTime date;
  final int precipitationProbabilityMax;
  final double precipitationSumMm;
}

class _WindowEvaluation {
  const _WindowEvaluation({
    required this.window,
    required this.level,
    required this.reasons,
  });

  final SprayWindow window;
  final SpraySuitabilityLevel level;
  final List<SprayReason> reasons;
}

/// Pure, rule-based spray suitability and rain-alert evaluator.
abstract final class SprayAdvisor {
  static const SprayWindow morningWindow = SprayWindow(
    startHour: SprayRules.morningStartHour,
    endHour: SprayRules.morningEndHour,
  );
  static const SprayWindow eveningWindow = SprayWindow(
    startHour: SprayRules.eveningStartHour,
    endHour: SprayRules.eveningEndHour,
  );

  /// Evaluates morning (`06:00-10:00`) and evening (`16:00-19:00`) windows
  /// for the Asia/Karachi calendar day of [targetDate].
  static SpraySuitability evaluateDay(
    WeatherForecast forecast,
    DateTime targetDate,
  ) {
    final targetDay = KarachiTime.karachiDay(targetDate);
    final morningEval = _evaluateWindow(
      forecast.hourly,
      targetDay: targetDay,
      window: morningWindow,
    );
    final eveningEval = _evaluateWindow(
      forecast.hourly,
      targetDay: targetDay,
      window: eveningWindow,
    );

    final _WindowEvaluation best =
        morningEval.level.index <= eveningEval.level.index
            ? morningEval
            : eveningEval;

    if (best.level == SpraySuitabilityLevel.avoid) {
      final combinedReasons = <SprayReason>{
        ...morningEval.reasons,
        ...eveningEval.reasons,
      };
      if (combinedReasons.length > 1 &&
          combinedReasons.contains(SprayReason.noDataAvailable)) {
        combinedReasons.remove(SprayReason.noDataAvailable);
      }
      return SpraySuitability(
        level: SpraySuitabilityLevel.avoid,
        reasons: List<SprayReason>.unmodifiable(combinedReasons),
        bestWindow: null,
      );
    }

    return SpraySuitability(
      level: best.level,
      reasons: List<SprayReason>.unmodifiable(best.reasons),
      bestWindow: best.window,
    );
  }

  static _WindowEvaluation _evaluateWindow(
    List<HourlyPoint> hourly, {
    required DateTime targetDay,
    required SprayWindow window,
  }) {
    final windowStart = targetDay
        .subtract(KarachiTime.karachiOffset)
        .add(Duration(hours: window.startHour));
    final windowEnd = targetDay
        .subtract(KarachiTime.karachiOffset)
        .add(Duration(hours: window.endHour));
    final horizonEnd = windowEnd.add(
      const Duration(hours: SprayRules.postSprayDryHours),
    );

    final windowPoints = hourly
        .where(
          (p) => !p.time.isBefore(windowStart) && p.time.isBefore(windowEnd),
        )
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    final spanPoints = hourly
        .where(
          (p) => !p.time.isBefore(windowStart) && p.time.isBefore(horizonEnd),
        )
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    if (windowPoints.isEmpty || spanPoints.isEmpty) {
      return _WindowEvaluation(
        window: window,
        level: SpraySuitabilityLevel.avoid,
        reasons: const [SprayReason.noDataAvailable],
      );
    }

    var maxProb = 0;
    var totalPrecip = 0.0;
    for (final p in spanPoints) {
      if (p.precipitationProbability > maxProb) {
        maxProb = p.precipitationProbability;
      }
      totalPrecip += p.precipitationMm;
    }

    var windSum = 0.0;
    for (final p in windowPoints) {
      windSum += p.windSpeedKmh;
    }
    final avgWind = windSum / windowPoints.length;
    final startTemp = windowPoints.first.temperatureC;

    final avoidReasons = <SprayReason>{};
    if (maxProb > SprayRules.cautionMaxRainProb ||
        totalPrecip >= SprayRules.avoidPrecipMm) {
      avoidReasons.add(SprayReason.rainExpected);
    }
    if (avgWind > SprayRules.cautionMaxWindKmh) {
      avoidReasons.add(SprayReason.tooWindy);
    }
    if (startTemp > SprayRules.cautionMaxTempC) {
      avoidReasons.add(SprayReason.tooHot);
    }

    if (avoidReasons.isNotEmpty) {
      return _WindowEvaluation(
        window: window,
        level: SpraySuitabilityLevel.avoid,
        reasons: avoidReasons.toList(growable: false),
      );
    }

    final cautionReasons = <SprayReason>{};
    if (maxProb > SprayRules.goodMaxRainProb ||
        totalPrecip >= SprayRules.goodMaxPrecipMm) {
      cautionReasons.add(SprayReason.rainExpected);
    }
    if (avgWind > SprayRules.goodMaxAvgWindKmh) {
      cautionReasons.add(SprayReason.tooWindy);
    }
    if (startTemp > SprayRules.goodMaxStartTempC) {
      cautionReasons.add(SprayReason.tooHot);
    }

    if (cautionReasons.isNotEmpty) {
      return _WindowEvaluation(
        window: window,
        level: SpraySuitabilityLevel.caution,
        reasons: cautionReasons.toList(growable: false),
      );
    }

    return _WindowEvaluation(
      window: window,
      level: SpraySuitabilityLevel.good,
      reasons: const [],
    );
  }

  /// Returns the first day on or after [fromDate] rated [SpraySuitabilityLevel.good].
  static DailyForecast? findNextSafeDay(
    WeatherForecast forecast,
    DateTime fromDate,
  ) {
    final startDay = KarachiTime.karachiDay(fromDate);
    for (final day in forecast.daily) {
      if (KarachiTime.karachiDay(day.date).isBefore(startDay)) {
        continue;
      }
      if (evaluateDay(forecast, day.date).level == SpraySuitabilityLevel.good) {
        return day;
      }
    }
    return null;
  }

  /// Returns upcoming days meeting rain-alert thresholds (`prob >= 60%` or `sum >= 2 mm`).
  static List<RainAlert> rainAlerts(
    WeatherForecast forecast, {
    DateTime? fromDate,
  }) {
    final startDay =
        fromDate != null ? KarachiTime.karachiDay(fromDate) : null;
    final alerts = <RainAlert>[];
    for (final day in forecast.daily) {
      if (startDay != null &&
          KarachiTime.karachiDay(day.date).isBefore(startDay)) {
        continue;
      }
      if (day.precipitationProbabilityMax >= SprayRules.rainAlertMinProb ||
          day.precipitationSumMm >= SprayRules.rainAlertMinPrecipMm) {
        alerts.add(
          RainAlert(
            date: day.date,
            precipitationProbabilityMax: day.precipitationProbabilityMax,
            precipitationSumMm: day.precipitationSumMm,
          ),
        );
      }
    }
    return List<RainAlert>.unmodifiable(alerts);
  }
}
