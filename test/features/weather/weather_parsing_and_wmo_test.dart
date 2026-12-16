import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_condition.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';

void main() {
  group('WeatherForecast.fromOpenMeteoJson', () {
    test('parses sample Open-Meteo fixture using Asia/Karachi times', () async {
      final raw = await File('test/fixtures/open_meteo_sample.json').readAsString();
      final json = jsonDecode(raw) as Map<String, dynamic>;

      final forecast = WeatherForecast.fromOpenMeteoJson(
        json,
        cityId: 'multan',
        fetchedAt: DateTime.utc(2026, 12, 17, 7, 0),
      );

      expect(forecast.cityId, 'multan');
      expect(forecast.isFromCache, isFalse);
      expect(forecast.current.temperatureC, 26.4);
      expect(forecast.current.relativeHumidity, 54);
      expect(forecast.current.windSpeedKmh, 9.2);
      expect(forecast.hourly.length, 168);
      expect(forecast.daily.length, 7);

      // First hourly point represents 2026-12-17 00:00 Asia/Karachi (19:00 UTC prev day).
      final firstWall = KarachiTime.wallClock(forecast.hourly.first.time);
      expect(firstWall.year, 2026);
      expect(firstWall.month, 12);
      expect(firstWall.day, 17);
      expect(firstWall.hour, 0);

      // Cache round-trip preserves counts and marks isFromCache true.
      final roundTrip = WeatherForecast.fromJson(forecast.toJson());
      expect(roundTrip.hourly.length, 168);
      expect(roundTrip.daily.length, 7);
      expect(roundTrip.isFromCache, isTrue);
    });

    test('throws WeatherUnavailable(parse) when required sections are missing', () {
      expect(
        () => WeatherForecast.fromOpenMeteoJson(
          const {'latitude': 30.0},
          cityId: 'multan',
          fetchedAt: DateTime.utc(2026),
        ),
        throwsA(
          isA<WeatherUnavailable>().having(
            (e) => e.reason,
            'reason',
            WeatherErrorReason.parse,
          ),
        ),
      );
    });
  });

  group('WeatherCondition WMO mapping', () {
    test('maps every documented WMO code and unknown fallback', () {
      final expected = <int, WeatherCategory>{
        0: WeatherCategory.clear,
        1: WeatherCategory.partlyCloudy,
        2: WeatherCategory.partlyCloudy,
        3: WeatherCategory.cloudy,
        45: WeatherCategory.fog,
        48: WeatherCategory.fog,
        51: WeatherCategory.drizzle,
        53: WeatherCategory.drizzle,
        55: WeatherCategory.drizzle,
        56: WeatherCategory.drizzle,
        57: WeatherCategory.drizzle,
        61: WeatherCategory.rain,
        63: WeatherCategory.rain,
        66: WeatherCategory.rain,
        80: WeatherCategory.rain,
        81: WeatherCategory.rain,
        65: WeatherCategory.heavyRain,
        67: WeatherCategory.heavyRain,
        82: WeatherCategory.heavyRain,
        71: WeatherCategory.snow,
        73: WeatherCategory.snow,
        75: WeatherCategory.snow,
        77: WeatherCategory.snow,
        85: WeatherCategory.snow,
        86: WeatherCategory.snow,
        95: WeatherCategory.thunderstorm,
        96: WeatherCategory.thunderstorm,
        99: WeatherCategory.thunderstorm,
        999: WeatherCategory.unknown,
        -1: WeatherCategory.unknown,
      };

      for (final entry in expected.entries) {
        final cond = WeatherCondition.fromWmoCode(entry.key);
        expect(cond.category, entry.value, reason: 'WMO code ${entry.key}');
      }
    });
  });
}
