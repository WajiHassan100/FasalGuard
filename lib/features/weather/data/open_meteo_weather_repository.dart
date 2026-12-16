import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../profile/domain/pakistan_cities.dart';
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';
import '../domain/weather_unavailable.dart';
import 'weather_cache.dart';

/// Live Open-Meteo implementation of [WeatherRepository] with 6-hour offline cache.
class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    required this.client,
    required this.cache,
    this.timeout = const Duration(seconds: 10),
    this.retryDelay = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String baseHost = 'api.open-meteo.com';
  static const String forecastPath = '/v1/forecast';

  final http.Client client;
  final WeatherCache cache;
  final Duration timeout;
  final Duration retryDelay;
  final DateTime Function() _clock;

  /// Builds the anonymous Open-Meteo forecast URI using city coordinates only.
  static Uri buildUri(PakistanCity city) {
    return Uri.https(baseHost, forecastPath, <String, String>{
      'latitude': city.latitude.toStringAsFixed(4),
      'longitude': city.longitude.toStringAsFixed(4),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,precipitation',
      'hourly':
          'temperature_2m,precipitation_probability,precipitation,wind_speed_10m,weather_code',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,precipitation_sum,wind_speed_10m_max,sunrise,sunset',
      'timezone': 'Asia/Karachi',
      'forecast_days': '7',
      'wind_speed_unit': 'kmh',
    });
  }

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    final uri = buildUri(city);
    WeatherUnavailable? lastFailure;

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await client.get(uri).timeout(timeout);
        if (response.statusCode != 200) {
          throw WeatherUnavailable(
            WeatherErrorReason.server,
            'HTTP ${response.statusCode}',
          );
        }

        final dynamic decoded;
        try {
          decoded = jsonDecode(response.body);
        } catch (_) {
          throw const WeatherUnavailable(
            WeatherErrorReason.parse,
            'Invalid JSON body',
          );
        }
        if (decoded is! Map<String, dynamic>) {
          throw const WeatherUnavailable(
            WeatherErrorReason.parse,
            'Forecast JSON root must be an object',
          );
        }

        final forecast = WeatherForecast.fromOpenMeteoJson(
          decoded,
          cityId: city.id,
          fetchedAt: _clock(),
        );
        await cache.save(forecast);
        return forecast;
      } on WeatherUnavailable catch (e) {
        if (e.reason == WeatherErrorReason.parse) {
          rethrow;
        }
        lastFailure = e;
      } on TimeoutException {
        lastFailure = const WeatherUnavailable(
          WeatherErrorReason.timeout,
          'Forecast request timed out',
        );
      } on SocketException {
        lastFailure = const WeatherUnavailable(
          WeatherErrorReason.offline,
          'No internet connection',
        );
      } on http.ClientException {
        lastFailure = const WeatherUnavailable(
          WeatherErrorReason.offline,
          'Network client error',
        );
      }

      if (attempt == 0 && retryDelay > Duration.zero) {
        await Future<void>.delayed(retryDelay);
      }
    }

    final cached = cache.loadFresh(city.id, now: _clock());
    if (cached != null) {
      return cached;
    }

    throw lastFailure ??
        const WeatherUnavailable(WeatherErrorReason.offline);
  }
}
