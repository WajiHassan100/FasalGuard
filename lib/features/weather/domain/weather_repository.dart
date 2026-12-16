import '../../profile/domain/pakistan_cities.dart';
import 'weather_forecast.dart';

/// Contract for loading 7-day weather forecasts for a Pakistani city.
///
/// Designed as a clean interface so future modules can decorate it (e.g. demo
/// rain alerts in M6) without altering callers.
abstract interface class WeatherRepository {
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  });
}
