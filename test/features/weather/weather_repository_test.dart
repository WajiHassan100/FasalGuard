import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/weather/data/open_meteo_weather_repository.dart';
import 'package:fasalguard/features/weather/data/weather_cache.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';

void main() {
  late String sampleJson;
  final multan = PakistanCities.findById('multan')!;

  setUpAll(() async {
    sampleJson = await File('test/fixtures/open_meteo_sample.json').readAsString();
  });

  group('OpenMeteoWeatherRepository', () {
    test('returns live forecast on 200 and saves to cache', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.utc(2026, 12, 17, 10, 0);

      final repo = OpenMeteoWeatherRepository(
        client: MockClient((request) async {
          expect(request.url.host, 'api.open-meteo.com');
          expect(request.url.queryParameters['timezone'], 'Asia/Karachi');
          return http.Response(sampleJson, 200);
        }),
        cache: WeatherCache(prefs),
        retryDelay: Duration.zero,
        clock: () => now,
      );

      final forecast = await repo.getForecast(multan);
      expect(forecast.isFromCache, isFalse);
      expect(forecast.current.temperatureC, 26.4);
      expect(
        prefs.getString(WeatherCache.keyForCity('multan')),
        isNotNull,
      );
    });

    test('retries once on timeout and throws WeatherUnavailable(timeout)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var calls = 0;

      final repo = OpenMeteoWeatherRepository(
        client: MockClient((_) async {
          calls += 1;
          throw TimeoutException('timed out');
        }),
        cache: WeatherCache(prefs),
        retryDelay: Duration.zero,
      );

      await expectLater(
        repo.getForecast(multan),
        throwsA(
          isA<WeatherUnavailable>().having(
            (e) => e.reason,
            'reason',
            WeatherErrorReason.timeout,
          ),
        ),
      );
      expect(calls, 2);
    });

    test('throws WeatherUnavailable(server) on HTTP 500 without cache', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = OpenMeteoWeatherRepository(
        client: MockClient((_) async => http.Response('Server Error', 500)),
        cache: WeatherCache(prefs),
        retryDelay: Duration.zero,
      );

      await expectLater(
        repo.getForecast(multan),
        throwsA(
          isA<WeatherUnavailable>().having(
            (e) => e.reason,
            'reason',
            WeatherErrorReason.server,
          ),
        ),
      );
    });

    test('throws WeatherUnavailable(parse) on invalid JSON body', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final repo = OpenMeteoWeatherRepository(
        client: MockClient((_) async => http.Response('not-json', 200)),
        cache: WeatherCache(prefs),
        retryDelay: Duration.zero,
      );

      await expectLater(
        repo.getForecast(multan),
        throwsA(
          isA<WeatherUnavailable>().having(
            (e) => e.reason,
            'reason',
            WeatherErrorReason.parse,
          ),
        ),
      );
    });

    test('falls back to fresh cache (<= 6h) when offline', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var currentTime = DateTime.utc(2026, 12, 17, 10, 0);
      var online = true;

      final repo = OpenMeteoWeatherRepository(
        client: MockClient((_) async {
          if (!online) throw const SocketException('Offline');
          return http.Response(sampleJson, 200);
        }),
        cache: WeatherCache(prefs),
        retryDelay: Duration.zero,
        clock: () => currentTime,
      );

      final live = await repo.getForecast(multan);
      expect(live.isFromCache, isFalse);

      // Advance 3 hours (< 6h limit) and go offline.
      currentTime = currentTime.add(const Duration(hours: 3));
      online = false;

      final cached = await repo.getForecast(multan);
      expect(cached.isFromCache, isTrue);
      expect(cached.current.temperatureC, live.current.temperatureC);
    });

    test('rejects stale cache (> 6h) and throws offline error', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var currentTime = DateTime.utc(2026, 12, 17, 10, 0);
      var online = true;

      final repo = OpenMeteoWeatherRepository(
        client: MockClient((_) async {
          if (!online) throw const SocketException('Offline');
          return http.Response(sampleJson, 200);
        }),
        cache: WeatherCache(prefs),
        retryDelay: Duration.zero,
        clock: () => currentTime,
      );

      await repo.getForecast(multan);

      // Advance 6 hours and 1 minute (> 6h limit).
      currentTime = currentTime.add(const Duration(hours: 6, minutes: 1));
      online = false;

      await expectLater(
        repo.getForecast(multan),
        throwsA(
          isA<WeatherUnavailable>().having(
            (e) => e.reason,
            'reason',
            WeatherErrorReason.offline,
          ),
        ),
      );
    });
  });
}
