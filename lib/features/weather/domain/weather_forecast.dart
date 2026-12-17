import 'package:flutter/foundation.dart';

import 'karachi_time.dart';
import 'weather_condition.dart';
import 'weather_unavailable.dart';

/// Current weather conditions snapshot.
@immutable
class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.temperatureC,
    required this.relativeHumidity,
    required this.weatherCode,
    required this.windSpeedKmh,
    required this.precipitationMm,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    final timeRaw = json['time'];
    final temp = json['temperature_2m'];
    final humidity = json['relative_humidity_2m'];
    final code = json['weather_code'];
    final wind = json['wind_speed_10m'];
    final precip = json['precipitation'];

    if (timeRaw is! String ||
        temp is! num ||
        humidity is! num ||
        code is! num ||
        wind is! num ||
        precip is! num) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Invalid current weather fields',
      );
    }

    return CurrentWeather(
      time: DateTime.parse(timeRaw).toUtc(),
      temperatureC: temp.toDouble(),
      relativeHumidity: humidity.round(),
      weatherCode: code.toInt(),
      windSpeedKmh: wind.toDouble(),
      precipitationMm: precip.toDouble(),
    );
  }

  factory CurrentWeather.fromOpenMeteo(Map<String, dynamic> json) {
    final timeRaw = json['time'];
    final temp = json['temperature_2m'];
    final humidity = json['relative_humidity_2m'];
    final code = json['weather_code'];
    final wind = json['wind_speed_10m'];
    final precip = json['precipitation'];

    if (timeRaw is! String ||
        temp is! num ||
        humidity is! num ||
        code is! num ||
        wind is! num ||
        precip is! num) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Missing required current weather fields',
      );
    }

    return CurrentWeather(
      time: KarachiTime.parseOpenMeteoLocal(timeRaw),
      temperatureC: temp.toDouble(),
      relativeHumidity: humidity.round(),
      weatherCode: code.toInt(),
      windSpeedKmh: wind.toDouble(),
      precipitationMm: precip.toDouble(),
    );
  }

  final DateTime time;
  final double temperatureC;
  final int relativeHumidity;
  final int weatherCode;
  final double windSpeedKmh;
  final double precipitationMm;

  WeatherCondition get condition => WeatherCondition.fromWmoCode(weatherCode);

  CurrentWeather copyWith({
    DateTime? time,
    double? temperatureC,
    int? relativeHumidity,
    int? weatherCode,
    double? windSpeedKmh,
    double? precipitationMm,
  }) {
    return CurrentWeather(
      time: time ?? this.time,
      temperatureC: temperatureC ?? this.temperatureC,
      relativeHumidity: relativeHumidity ?? this.relativeHumidity,
      weatherCode: weatherCode ?? this.weatherCode,
      windSpeedKmh: windSpeedKmh ?? this.windSpeedKmh,
      precipitationMm: precipitationMm ?? this.precipitationMm,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'time': time.toUtc().toIso8601String(),
        'temperature_2m': temperatureC,
        'relative_humidity_2m': relativeHumidity,
        'weather_code': weatherCode,
        'wind_speed_10m': windSpeedKmh,
        'precipitation': precipitationMm,
      };
}

/// Single hourly weather data point in Asia/Karachi time.
@immutable
class HourlyPoint {
  const HourlyPoint({
    required this.time,
    required this.temperatureC,
    required this.precipitationProbability,
    required this.precipitationMm,
    required this.windSpeedKmh,
    required this.weatherCode,
  });

  factory HourlyPoint.fromJson(Map<String, dynamic> json) {
    final timeRaw = json['time'];
    final temp = json['temperature_2m'];
    final prob = json['precipitation_probability'];
    final precip = json['precipitation'];
    final wind = json['wind_speed_10m'];
    final code = json['weather_code'];

    if (timeRaw is! String ||
        temp is! num ||
        prob is! num ||
        precip is! num ||
        wind is! num ||
        code is! num) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Invalid cached hourly weather point',
      );
    }

    return HourlyPoint(
      time: DateTime.parse(timeRaw).toUtc(),
      temperatureC: temp.toDouble(),
      precipitationProbability: prob.round(),
      precipitationMm: precip.toDouble(),
      windSpeedKmh: wind.toDouble(),
      weatherCode: code.toInt(),
    );
  }

  final DateTime time;
  final double temperatureC;
  final int precipitationProbability;
  final double precipitationMm;
  final double windSpeedKmh;
  final int weatherCode;

  WeatherCondition get condition => WeatherCondition.fromWmoCode(weatherCode);

  HourlyPoint copyWith({
    DateTime? time,
    double? temperatureC,
    int? precipitationProbability,
    double? precipitationMm,
    double? windSpeedKmh,
    int? weatherCode,
  }) {
    return HourlyPoint(
      time: time ?? this.time,
      temperatureC: temperatureC ?? this.temperatureC,
      precipitationProbability:
          precipitationProbability ?? this.precipitationProbability,
      precipitationMm: precipitationMm ?? this.precipitationMm,
      windSpeedKmh: windSpeedKmh ?? this.windSpeedKmh,
      weatherCode: weatherCode ?? this.weatherCode,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'time': time.toUtc().toIso8601String(),
        'temperature_2m': temperatureC,
        'precipitation_probability': precipitationProbability,
        'precipitation': precipitationMm,
        'wind_speed_10m': windSpeedKmh,
        'weather_code': weatherCode,
      };
}

/// Daily weather summary for one Asia/Karachi calendar day.
@immutable
class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.tempMaxC,
    required this.tempMinC,
    required this.precipitationProbabilityMax,
    required this.precipitationSumMm,
    required this.windSpeedMaxKmh,
    required this.sunrise,
    required this.sunset,
    this.isSimulated = false,
  });

  factory DailyForecast.fromJson(Map<String, dynamic> json) {
    final dateRaw = json['date'];
    final code = json['weather_code'];
    final tMax = json['temperature_2m_max'];
    final tMin = json['temperature_2m_min'];
    final probMax = json['precipitation_probability_max'];
    final precipSum = json['precipitation_sum'];
    final windMax = json['wind_speed_10m_max'];
    final sunriseRaw = json['sunrise'];
    final sunsetRaw = json['sunset'];

    if (dateRaw is! String ||
        code is! num ||
        tMax is! num ||
        tMin is! num ||
        probMax is! num ||
        precipSum is! num ||
        windMax is! num ||
        sunriseRaw is! String ||
        sunsetRaw is! String) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Invalid cached daily forecast',
      );
    }

    return DailyForecast(
      date: DateTime.parse(dateRaw).toUtc(),
      weatherCode: code.toInt(),
      tempMaxC: tMax.toDouble(),
      tempMinC: tMin.toDouble(),
      precipitationProbabilityMax: probMax.round(),
      precipitationSumMm: precipSum.toDouble(),
      windSpeedMaxKmh: windMax.toDouble(),
      sunrise: DateTime.parse(sunriseRaw).toUtc(),
      sunset: DateTime.parse(sunsetRaw).toUtc(),
    );
  }

  final DateTime date;
  final int weatherCode;
  final double tempMaxC;
  final double tempMinC;
  final int precipitationProbabilityMax;
  final double precipitationSumMm;
  final double windSpeedMaxKmh;
  final DateTime sunrise;
  final DateTime sunset;
  final bool isSimulated;

  WeatherCondition get condition => WeatherCondition.fromWmoCode(weatherCode);

  DailyForecast copyWith({
    int? weatherCode,
    double? tempMaxC,
    double? tempMinC,
    int? precipitationProbabilityMax,
    double? precipitationSumMm,
    double? windSpeedMaxKmh,
    bool? isSimulated,
  }) {
    return DailyForecast(
      date: date,
      weatherCode: weatherCode ?? this.weatherCode,
      tempMaxC: tempMaxC ?? this.tempMaxC,
      tempMinC: tempMinC ?? this.tempMinC,
      precipitationProbabilityMax:
          precipitationProbabilityMax ?? this.precipitationProbabilityMax,
      precipitationSumMm: precipitationSumMm ?? this.precipitationSumMm,
      windSpeedMaxKmh: windSpeedMaxKmh ?? this.windSpeedMaxKmh,
      sunrise: sunrise,
      sunset: sunset,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': date.toUtc().toIso8601String(),
        'weather_code': weatherCode,
        'temperature_2m_max': tempMaxC,
        'temperature_2m_min': tempMinC,
        'precipitation_probability_max': precipitationProbabilityMax,
        'precipitation_sum': precipitationSumMm,
        'wind_speed_10m_max': windSpeedMaxKmh,
        'sunrise': sunrise.toUtc().toIso8601String(),
        'sunset': sunset.toUtc().toIso8601String(),
      };
}

/// Complete 7-day forecast response with cache metadata.
@immutable
class WeatherForecast {
  const WeatherForecast({
    required this.cityId,
    required this.latitude,
    required this.longitude,
    required this.current,
    required this.hourly,
    required this.daily,
    required this.fetchedAt,
    required this.isFromCache,
  });

  factory WeatherForecast.fromJson(Map<String, dynamic> json) {
    final cityId = json['cityId'];
    final lat = json['latitude'];
    final lng = json['longitude'];
    final currentRaw = json['current'];
    final hourlyRaw = json['hourly'];
    final dailyRaw = json['daily'];
    final fetchedAtRaw = json['fetchedAt'];

    if (cityId is! String ||
        lat is! num ||
        lng is! num ||
        currentRaw is! Map<String, dynamic> ||
        hourlyRaw is! List ||
        dailyRaw is! List ||
        fetchedAtRaw is! String) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Invalid cached WeatherForecast envelope',
      );
    }

    return WeatherForecast(
      cityId: cityId,
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      current: CurrentWeather.fromJson(currentRaw),
      hourly: List<HourlyPoint>.unmodifiable(
        hourlyRaw.map((e) {
          if (e is! Map<String, dynamic>) {
            throw const WeatherUnavailable(WeatherErrorReason.parse);
          }
          return HourlyPoint.fromJson(e);
        }),
      ),
      daily: List<DailyForecast>.unmodifiable(
        dailyRaw.map((e) {
          if (e is! Map<String, dynamic>) {
            throw const WeatherUnavailable(WeatherErrorReason.parse);
          }
          return DailyForecast.fromJson(e);
        }),
      ),
      fetchedAt: DateTime.parse(fetchedAtRaw).toUtc(),
      isFromCache: true,
    );
  }

  /// Parses a live Open-Meteo `/v1/forecast` JSON response.
  factory WeatherForecast.fromOpenMeteoJson(
    Map<String, dynamic> json, {
    required String cityId,
    required DateTime fetchedAt,
  }) {
    final lat = json['latitude'];
    final lng = json['longitude'];
    final currentMap = json['current'];
    final hourlyMap = json['hourly'];
    final dailyMap = json['daily'];

    if (lat is! num ||
        lng is! num ||
        currentMap is! Map<String, dynamic> ||
        hourlyMap is! Map<String, dynamic> ||
        dailyMap is! Map<String, dynamic>) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Missing top-level Open-Meteo forecast sections',
      );
    }

    final current = CurrentWeather.fromOpenMeteo(currentMap);
    final hourly = _parseHourlyColumns(hourlyMap);
    final daily = _parseDailyColumns(dailyMap);

    if (daily.isEmpty) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Empty daily forecast array',
      );
    }

    return WeatherForecast(
      cityId: cityId,
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      current: current,
      hourly: List<HourlyPoint>.unmodifiable(hourly),
      daily: List<DailyForecast>.unmodifiable(daily),
      fetchedAt: fetchedAt.toUtc(),
      isFromCache: false,
    );
  }

  static List<HourlyPoint> _parseHourlyColumns(Map<String, dynamic> map) {
    final times = _requireStringList(map, 'time');
    final temps = _requireNumList(map, 'temperature_2m', times.length);
    final probs = _requireNumList(map, 'precipitation_probability', times.length);
    final precips = _requireNumList(map, 'precipitation', times.length);
    final winds = _requireNumList(map, 'wind_speed_10m', times.length);
    final codes = _requireNumList(map, 'weather_code', times.length);

    return List<HourlyPoint>.generate(times.length, (i) {
      return HourlyPoint(
        time: KarachiTime.parseOpenMeteoLocal(times[i]),
        temperatureC: temps[i].toDouble(),
        precipitationProbability: probs[i].round(),
        precipitationMm: precips[i].toDouble(),
        windSpeedKmh: winds[i].toDouble(),
        weatherCode: codes[i].toInt(),
      );
    });
  }

  static List<DailyForecast> _parseDailyColumns(Map<String, dynamic> map) {
    final dates = _requireStringList(map, 'time');
    final codes = _requireNumList(map, 'weather_code', dates.length);
    final maxTemps = _requireNumList(map, 'temperature_2m_max', dates.length);
    final minTemps = _requireNumList(map, 'temperature_2m_min', dates.length);
    final probMax =
        _requireNumList(map, 'precipitation_probability_max', dates.length);
    final precipSums = _requireNumList(map, 'precipitation_sum', dates.length);
    final windMax = _requireNumList(map, 'wind_speed_10m_max', dates.length);
    final sunrises = _requireStringList(map, 'sunrise', expectedLen: dates.length);
    final sunsets = _requireStringList(map, 'sunset', expectedLen: dates.length);

    return List<DailyForecast>.generate(dates.length, (i) {
      return DailyForecast(
        date: KarachiTime.parseOpenMeteoLocal(dates[i]),
        weatherCode: codes[i].toInt(),
        tempMaxC: maxTemps[i].toDouble(),
        tempMinC: minTemps[i].toDouble(),
        precipitationProbabilityMax: probMax[i].round(),
        precipitationSumMm: precipSums[i].toDouble(),
        windSpeedMaxKmh: windMax[i].toDouble(),
        sunrise: KarachiTime.parseOpenMeteoLocal(sunrises[i]),
        sunset: KarachiTime.parseOpenMeteoLocal(sunsets[i]),
      );
    });
  }

  static List<String> _requireStringList(
    Map<String, dynamic> map,
    String key, {
    int? expectedLen,
  }) {
    final raw = map[key];
    if (raw is! List) {
      throw WeatherUnavailable(
        WeatherErrorReason.parse,
        'Missing array "$key"',
      );
    }
    if (expectedLen != null && raw.length != expectedLen) {
      throw WeatherUnavailable(
        WeatherErrorReason.parse,
        'Array length mismatch for "$key"',
      );
    }
    final result = <String>[];
    for (final item in raw) {
      if (item is! String || item.trim().isEmpty) {
        throw WeatherUnavailable(
          WeatherErrorReason.parse,
          'Invalid string entry in "$key"',
        );
      }
      result.add(item);
    }
    return result;
  }

  static List<num> _requireNumList(
    Map<String, dynamic> map,
    String key,
    int expectedLen,
  ) {
    final raw = map[key];
    if (raw is! List || raw.length != expectedLen) {
      throw WeatherUnavailable(
        WeatherErrorReason.parse,
        'Invalid or mismatched numeric array "$key"',
      );
    }
    final result = <num>[];
    for (final item in raw) {
      if (item is! num) {
        throw WeatherUnavailable(
          WeatherErrorReason.parse,
          'Non-numeric entry in "$key"',
        );
      }
      result.add(item);
    }
    return result;
  }

  final String cityId;
  final double latitude;
  final double longitude;
  final CurrentWeather current;
  final List<HourlyPoint> hourly;
  final List<DailyForecast> daily;
  final DateTime fetchedAt;
  final bool isFromCache;

  bool get hasSimulatedDay => daily.any((d) => d.isSimulated);

  WeatherForecast copyWith({
    bool? isFromCache,
    CurrentWeather? current,
    List<HourlyPoint>? hourly,
    List<DailyForecast>? daily,
  }) {
    return WeatherForecast(
      cityId: cityId,
      latitude: latitude,
      longitude: longitude,
      current: current ?? this.current,
      hourly: hourly ?? this.hourly,
      daily: daily ?? this.daily,
      fetchedAt: fetchedAt,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cityId': cityId,
        'latitude': latitude,
        'longitude': longitude,
        'current': current.toJson(),
        'hourly': hourly.map((h) => h.toJson()).toList(growable: false),
        'daily': daily.map((d) => d.toJson()).toList(growable: false),
        'fetchedAt': fetchedAt.toUtc().toIso8601String(),
        'isFromCache': isFromCache,
      };
}
