import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/l10n/locale_provider.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../data/open_meteo_weather_repository.dart';
import '../data/weather_cache.dart';
import '../domain/spray_advisor.dart';
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';
import '../domain/weather_unavailable.dart';

/// Shared HTTP client disposed automatically with the Riverpod container.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// SharedPreferences cache for offline weather fallback.
final weatherCacheProvider = Provider<WeatherCache>((ref) {
  return WeatherCache(ref.watch(sharedPreferencesProvider));
});

/// Weather repository provider (injectable/overridable in tests & future decorators).
final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  return OpenMeteoWeatherRepository(
    client: ref.watch(httpClientProvider),
    cache: ref.watch(weatherCacheProvider),
  );
});

/// Loads and refreshes the live 7-day forecast for the farmer's saved city.
class WeatherForecastNotifier extends AsyncNotifier<WeatherForecast> {
  @override
  Future<WeatherForecast> build() async {
    final profile = ref.watch(farmProfileProvider);
    final city = PakistanCities.findById(profile?.cityId);
    if (city == null) {
      throw const WeatherUnavailable(
        WeatherErrorReason.parse,
        'Farm city is not configured',
      );
    }
    return ref.watch(weatherRepositoryProvider).getForecast(city);
  }

  Future<void> refresh() async {
    final profile = ref.read(farmProfileProvider);
    final city = PakistanCities.findById(profile?.cityId);
    if (city == null) return;

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(weatherRepositoryProvider)
          .getForecast(city, forceRefresh: true),
    );
  }
}

final weatherForecastProvider =
    AsyncNotifierProvider<WeatherForecastNotifier, WeatherForecast>(
  WeatherForecastNotifier.new,
  retry: (_, _) => null,
);

/// Today's spray suitability derived from the active forecast.
final todaySprayProvider = Provider<SpraySuitability?>((ref) {
  final forecast = ref.watch(weatherForecastProvider).asData?.value;
  if (forecast == null || forecast.daily.isEmpty) return null;
  return SprayAdvisor.evaluateDay(forecast, forecast.daily.first.date);
});

/// Upcoming rain alerts derived from the active forecast.
final rainAlertsProvider = Provider<List<RainAlert>>((ref) {
  final forecast = ref.watch(weatherForecastProvider).asData?.value;
  if (forecast == null || forecast.daily.isEmpty) return const [];
  return SprayAdvisor.rainAlerts(
    forecast,
    fromDate: forecast.daily.first.date,
  );
});
