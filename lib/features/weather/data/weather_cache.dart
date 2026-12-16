import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/weather_forecast.dart';

/// Persists the most recent successful [WeatherForecast] per city for offline fallback.
class WeatherCache {
  const WeatherCache(this._prefs);

  static const Duration maxAge = Duration(hours: 6);

  final SharedPreferences? _prefs;

  static String keyForCity(String cityId) => 'weather_cache_$cityId';

  Future<void> save(WeatherForecast forecast) async {
    await _prefs?.setString(
      keyForCity(forecast.cityId),
      jsonEncode(forecast.toJson()),
    );
  }

  /// Returns a cached forecast only if it is within [maxAge]; otherwise null.
  WeatherForecast? loadFresh(String cityId, {required DateTime now}) {
    final raw = _prefs?.getString(keyForCity(cityId));
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final forecast = WeatherForecast.fromJson(decoded);
      final age = now.toUtc().difference(forecast.fetchedAt.toUtc());
      if (age > maxAge) {
        return null;
      }
      return forecast.copyWith(isFromCache: true);
    } catch (_) {
      return null;
    }
  }
}
