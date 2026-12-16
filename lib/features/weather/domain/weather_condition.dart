import 'package:flutter/material.dart';

/// Semantic weather category mapped from WMO weather interpretation codes.
enum WeatherCategory {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  heavyRain,
  thunderstorm,
  snow,
  unknown,
}

/// Maps WMO weather codes returned by Open-Meteo to UI categories and icons.
@immutable
class WeatherCondition {
  const WeatherCondition({
    required this.wmoCode,
    required this.category,
    required this.icon,
  });

  factory WeatherCondition.fromWmoCode(int code) {
    return switch (code) {
      0 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.clear,
          icon: Icons.wb_sunny_rounded,
        ),
      1 || 2 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.partlyCloudy,
          icon: Icons.wb_cloudy_rounded,
        ),
      3 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.cloudy,
          icon: Icons.cloud_rounded,
        ),
      45 || 48 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.fog,
          icon: Icons.foggy,
        ),
      51 || 52 || 53 || 54 || 55 || 56 || 57 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.drizzle,
          icon: Icons.grain_rounded,
        ),
      61 || 63 || 66 || 80 || 81 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.rain,
          icon: Icons.umbrella_rounded,
        ),
      65 || 67 || 82 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.heavyRain,
          icon: Icons.water_drop_rounded,
        ),
      71 || 72 || 73 || 74 || 75 || 76 || 77 || 85 || 86 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.snow,
          icon: Icons.ac_unit_rounded,
        ),
      95 || 96 || 99 => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.thunderstorm,
          icon: Icons.thunderstorm_rounded,
        ),
      _ => WeatherCondition(
          wmoCode: code,
          category: WeatherCategory.unknown,
          icon: Icons.help_outline_rounded,
        ),
    };
  }

  final int wmoCode;
  final WeatherCategory category;
  final IconData icon;
}
