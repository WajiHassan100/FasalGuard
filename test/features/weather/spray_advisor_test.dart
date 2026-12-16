import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/spray_advisor.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';

WeatherForecast _buildDayForecast({
  required List<HourlyPoint> hourly,
  List<DailyForecast>? daily,
}) {
  final day0 = KarachiTime.parseOpenMeteoLocal('2026-12-17');
  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: day0,
      temperatureC: 24,
      relativeHumidity: 50,
      weatherCode: 0,
      windSpeedKmh: 8,
      precipitationMm: 0,
    ),
    hourly: hourly,
    daily: daily ??
        [
          DailyForecast(
            date: day0,
            weatherCode: 0,
            tempMaxC: 28,
            tempMinC: 14,
            precipitationProbabilityMax: 10,
            precipitationSumMm: 0,
            windSpeedMaxKmh: 12,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-17T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-17T17:12'),
          ),
        ],
    fetchedAt: DateTime.utc(2026, 12, 17, 1),
    isFromCache: false,
  );
}

List<HourlyPoint> _fullDayHours({
  String dayStr = '2026-12-17',
  double temp = 24.0,
  int prob = 10,
  double precip = 0.0,
  double wind = 10.0,
  int Function(int hr)? probAtHour,
  double Function(int hr)? precipAtHour,
  double Function(int hr)? windAtHour,
  double Function(int hr)? tempAtHour,
}) {
  return List.generate(24, (hr) {
    final hh = hr.toString().padLeft(2, '0');
    return HourlyPoint(
      time: KarachiTime.parseOpenMeteoLocal('${dayStr}T$hh:00'),
      temperatureC: tempAtHour != null ? tempAtHour(hr) : temp,
      precipitationProbability: probAtHour != null ? probAtHour(hr) : prob,
      precipitationMm: precipAtHour != null ? precipAtHour(hr) : precip,
      windSpeedKmh: windAtHour != null ? windAtHour(hr) : wind,
      weatherCode: 0,
    );
  });
}

void main() {
  group('SprayAdvisor', () {
    test('rates calm dry morning window as GOOD and picks morning', () {
      final forecast = _buildDayForecast(hourly: _fullDayHours());
      final result = SprayAdvisor.evaluateDay(
        forecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );

      expect(result.level, SpraySuitabilityLevel.good);
      expect(result.reasons, isEmpty);
      expect(result.bestWindow, SprayAdvisor.morningWindow);
    });

    test('rain in the next 6 hours disqualifies morning window', () {
      // Morning 6-10 is dry, but 13:00 (within following 6h) has heavy rain;
      // evening 16-19 + next 6h is windy/rainy too -> not good.
      final day0Hours = _fullDayHours(
        probAtHour: (hr) => hr >= 12 ? 75 : 5,
        precipAtHour: (hr) => hr >= 12 ? 2.0 : 0.0,
      );
      final nextDayHours = _fullDayHours(
        dayStr: '2026-12-18',
        prob: 70,
        precip: 1.5,
      );
      final forecast = _buildDayForecast(hourly: [...day0Hours, ...nextDayHours]);

      final result = SprayAdvisor.evaluateDay(
        forecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );

      expect(result.level, SpraySuitabilityLevel.avoid);
      expect(result.reasons, contains(SprayReason.rainExpected));
      expect(result.bestWindow, isNull);
    });

    test('windy hours return caution (15-20 km/h) or avoid (>20 km/h)', () {
      final cautionForecast = _buildDayForecast(
        hourly: _fullDayHours(wind: 18.0),
      );
      final caution = SprayAdvisor.evaluateDay(
        cautionForecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );
      expect(caution.level, SpraySuitabilityLevel.caution);
      expect(caution.reasons, contains(SprayReason.tooWindy));

      final avoidForecast = _buildDayForecast(
        hourly: _fullDayHours(wind: 24.0),
      );
      final avoid = SprayAdvisor.evaluateDay(
        avoidForecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );
      expect(avoid.level, SpraySuitabilityLevel.avoid);
      expect(avoid.reasons, contains(SprayReason.tooWindy));
      expect(avoid.bestWindow, isNull);
    });

    test('high temperature at window start triggers caution/avoid', () {
      final cautionForecast = _buildDayForecast(
        hourly: _fullDayHours(temp: 36.5),
      );
      final caution = SprayAdvisor.evaluateDay(
        cautionForecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );
      expect(caution.level, SpraySuitabilityLevel.caution);
      expect(caution.reasons, contains(SprayReason.tooHot));

      final hotForecast = _buildDayForecast(
        hourly: _fullDayHours(temp: 40.0),
      );
      final avoid = SprayAdvisor.evaluateDay(
        hotForecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );
      expect(avoid.level, SpraySuitabilityLevel.avoid);
      expect(avoid.reasons, contains(SprayReason.tooHot));
    });

    test('missing hourly data results in avoid with noDataAvailable', () {
      final emptyHourlyForecast = _buildDayForecast(hourly: const []);
      final result = SprayAdvisor.evaluateDay(
        emptyHourlyForecast,
        KarachiTime.parseOpenMeteoLocal('2026-12-17'),
      );

      expect(result.level, SpraySuitabilityLevel.avoid);
      expect(result.reasons, [SprayReason.noDataAvailable]);
      expect(result.bestWindow, isNull);
    });

    test('findNextSafeDay skips rainy today and selects clear tomorrow', () {
      final day0 = KarachiTime.parseOpenMeteoLocal('2026-12-17');
      final day1 = KarachiTime.parseOpenMeteoLocal('2026-12-18');
      final day2 = KarachiTime.parseOpenMeteoLocal('2026-12-19');

      final forecast = _buildDayForecast(
        hourly: [
          ..._fullDayHours(dayStr: '2026-12-17', prob: 80, precip: 3.0),
          ..._fullDayHours(dayStr: '2026-12-18', prob: 10, precip: 0.0),
          ..._fullDayHours(dayStr: '2026-12-19', prob: 5, precip: 0.0),
        ],
        daily: [
          DailyForecast(
            date: day0,
            weatherCode: 63,
            tempMaxC: 24,
            tempMinC: 14,
            precipitationProbabilityMax: 80,
            precipitationSumMm: 6.0,
            windSpeedMaxKmh: 15,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-17T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-17T17:12'),
          ),
          DailyForecast(
            date: day1,
            weatherCode: 0,
            tempMaxC: 26,
            tempMinC: 13,
            precipitationProbabilityMax: 10,
            precipitationSumMm: 0.0,
            windSpeedMaxKmh: 9,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-18T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-18T17:12'),
          ),
          DailyForecast(
            date: day2,
            weatherCode: 0,
            tempMaxC: 27,
            tempMinC: 13,
            precipitationProbabilityMax: 5,
            precipitationSumMm: 0.0,
            windSpeedMaxKmh: 8,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-19T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-19T17:12'),
          ),
        ],
      );

      final safe = SprayAdvisor.findNextSafeDay(forecast, day0);
      expect(safe?.date, day1);
    });

    test('rainAlerts triggers at prob >= 60% or sum >= 2 mm', () {
      final day0 = KarachiTime.parseOpenMeteoLocal('2026-12-17');
      final day1 = KarachiTime.parseOpenMeteoLocal('2026-12-18');
      final day2 = KarachiTime.parseOpenMeteoLocal('2026-12-19');

      final forecast = _buildDayForecast(
        hourly: const [],
        daily: [
          DailyForecast(
            date: day0,
            weatherCode: 1,
            tempMaxC: 27,
            tempMinC: 14,
            precipitationProbabilityMax: 35,
            precipitationSumMm: 0.2,
            windSpeedMaxKmh: 10,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-17T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-17T17:12'),
          ),
          DailyForecast(
            date: day1,
            weatherCode: 61,
            tempMaxC: 24,
            tempMinC: 13,
            precipitationProbabilityMax: 60,
            precipitationSumMm: 0.8,
            windSpeedMaxKmh: 12,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-18T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-18T17:12'),
          ),
          DailyForecast(
            date: day2,
            weatherCode: 63,
            tempMaxC: 23,
            tempMinC: 13,
            precipitationProbabilityMax: 45,
            precipitationSumMm: 2.5,
            windSpeedMaxKmh: 14,
            sunrise: KarachiTime.parseOpenMeteoLocal('2026-12-19T06:58'),
            sunset: KarachiTime.parseOpenMeteoLocal('2026-12-19T17:12'),
          ),
        ],
      );

      final alerts = SprayAdvisor.rainAlerts(forecast, fromDate: day0);
      expect(alerts.length, 2);
      expect(alerts[0].date, day1);
      expect(alerts[1].date, day2);
    });
  });
}
