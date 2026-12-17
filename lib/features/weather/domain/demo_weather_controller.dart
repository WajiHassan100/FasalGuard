import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'karachi_time.dart';
import 'weather_forecast.dart';

/// In-memory state for a simulated rain day override (never persisted or cached).
@immutable
class DemoWeatherSimulationState {
  const DemoWeatherSimulationState({this.simulatedRainDate});

  final DateTime? simulatedRainDate;

  bool get isActive => simulatedRainDate != null;

  bool isSimulatedDay(DateTime date) {
    final target = simulatedRainDate;
    if (target == null) return false;
    return KarachiTime.karachiDay(date) == KarachiTime.karachiDay(target);
  }
}

/// Controls the memory-only "Simulate Rain Alert" demo trigger.
class DemoWeatherController extends Notifier<DemoWeatherSimulationState> {
  @override
  DemoWeatherSimulationState build() => const DemoWeatherSimulationState();

  void simulateRain(DateTime date) {
    state = DemoWeatherSimulationState(
      simulatedRainDate: KarachiTime.karachiDay(date),
    );
  }

  void clear() {
    if (!state.isActive) return;
    state = const DemoWeatherSimulationState();
  }
}

final demoWeatherControllerProvider =
    NotifierProvider<DemoWeatherController, DemoWeatherSimulationState>(
      DemoWeatherController.new,
    );

/// Pure overlay applying simulated heavy rain onto [live] for [simulatedRainDate].
///
/// Cache storage happens inside the weather repository before this overlay runs,
/// so simulated weather values are never persisted to disk.
WeatherForecast overlayRainSimulation(
  WeatherForecast live,
  DateTime? simulatedRainDate,
) {
  if (simulatedRainDate == null) return live;

  const simulatedRainWmoCode = 63; // Moderate rain
  const simulatedRainProb = 90;
  const simulatedDailyRainMm = 12.0;
  const simulatedHourlyRainMm = 2.5;

  final simDay = KarachiTime.karachiDay(simulatedRainDate);
  var foundTargetDay = false;

  final updatedDaily = live.daily
      .map((day) {
        if (KarachiTime.karachiDay(day.date) == simDay) {
          foundTargetDay = true;
          return day.copyWith(
            weatherCode: simulatedRainWmoCode,
            precipitationProbabilityMax: simulatedRainProb,
            precipitationSumMm: simulatedDailyRainMm,
            isSimulated: true,
          );
        }
        return day;
      })
      .toList(growable: false);

  if (!foundTargetDay) return live;

  var foundSimHours = false;
  final updatedHourly = live.hourly
      .map((point) {
        if (KarachiTime.karachiDay(point.time) == simDay) {
          foundSimHours = true;
          return point.copyWith(
            weatherCode: simulatedRainWmoCode,
            precipitationProbability: simulatedRainProb,
            precipitationMm: simulatedHourlyRainMm,
          );
        }
        return point;
      })
      .toList();

  if (!foundSimHours) {
    final dayStartUtc = simDay.subtract(KarachiTime.karachiOffset);
    for (var hour = 0; hour < 24; hour++) {
      updatedHourly.add(
        HourlyPoint(
          time: dayStartUtc.add(Duration(hours: hour)),
          temperatureC: live.current.temperatureC,
          precipitationProbability: simulatedRainProb,
          precipitationMm: simulatedHourlyRainMm,
          windSpeedKmh: live.current.windSpeedKmh,
          weatherCode: simulatedRainWmoCode,
        ),
      );
    }
    updatedHourly.sort((a, b) => a.time.compareTo(b.time));
  }

  final isTodaySimulated =
      live.daily.isNotEmpty &&
      KarachiTime.karachiDay(live.daily.first.date) == simDay;

  final updatedCurrent = isTodaySimulated
      ? live.current.copyWith(
          weatherCode: simulatedRainWmoCode,
          precipitationMm: simulatedDailyRainMm,
        )
      : live.current;

  return live.copyWith(
    current: updatedCurrent,
    daily: List<DailyForecast>.unmodifiable(updatedDaily),
    hourly: List<HourlyPoint>.unmodifiable(updatedHourly),
  );
}
