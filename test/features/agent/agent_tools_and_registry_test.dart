import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/agent/domain/agent_tool.dart';
import 'package:fasalguard/features/agent/domain/agent_tool_registry.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _StubWeatherRepo implements WeatherRepository {
  _StubWeatherRepo({this.forecast, this.error});

  final WeatherForecast? forecast;
  final WeatherUnavailable? error;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    if (error != null) throw error!;
    return forecast!;
  }
}

Map<String, Map<String, dynamic>> _loadSeedAssetsFromDisk() {
  const paths = <String>[
    'assets/data/crops.json',
    'assets/data/diseases.json',
    'assets/data/treatments.json',
    'assets/data/products.json',
    'assets/data/mandi_seed.json',
    'assets/data/mandi_markets.json',
  ];
  return <String, Map<String, dynamic>>{
    for (final p in paths)
      p: jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>,
  };
}

WeatherForecast _buildForecast({
  DateTime? startKarachiDay,
  bool firstDayRain = false,
}) {
  final day0 = startKarachiDay ?? DateTime.utc(2026, 12, 17);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];

  for (var d = 0; d < 7; d++) {
    final dayKey = day0.add(Duration(days: d));
    final dayStartUtc = dayKey.subtract(KarachiTime.karachiOffset);
    final isRain = firstDayRain && d == 0;
    daily.add(
      DailyForecast(
        date: dayStartUtc,
        weatherCode: isRain ? 63 : 0,
        tempMaxC: isRain ? 22.0 : 27.0,
        tempMinC: 14.0,
        precipitationProbabilityMax: isRain ? 90 : 10,
        precipitationSumMm: isRain ? 12.0 : 0.0,
        windSpeedMaxKmh: 9.0,
        sunrise: dayStartUtc.add(const Duration(hours: 6)),
        sunset: dayStartUtc.add(const Duration(hours: 17)),
      ),
    );
    for (var h = 0; h < 24; h++) {
      hourly.add(
        HourlyPoint(
          time: dayStartUtc.add(Duration(hours: h)),
          temperatureC: isRain ? 21.0 : 25.0,
          precipitationProbability: isRain ? 85 : 5,
          precipitationMm: isRain ? 2.5 : 0.0,
          windSpeedKmh: 8.0,
          weatherCode: isRain ? 63 : 0,
        ),
      );
    }
  }

  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: day0.subtract(KarachiTime.karachiOffset).add(const Duration(hours: 9)),
      temperatureC: 25.0,
      relativeHumidity: 48,
      weatherCode: 0,
      windSpeedKmh: 8.0,
      precipitationMm: 0.0,
    ),
    hourly: List<HourlyPoint>.unmodifiable(hourly),
    daily: List<DailyForecast>.unmodifiable(daily),
    fetchedAt: DateTime.utc(2026, 12, 17, 4),
    isFromCache: false,
  );
}

Future<ProviderContainer> _createTestContainer(
  Map<String, Map<String, dynamic>> seedAssets, {
  WeatherForecast? forecast,
  WeatherUnavailable? weatherError,
  bool seedProfile = true,
  DateTime? anchorNow,
}) async {
  SharedPreferences.setMockInitialValues(const <String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final fixedNow = anchorNow ?? DateTime.utc(2026, 12, 17, 5);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seedAssets)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      weatherRepositoryProvider.overrideWithValue(
        _StubWeatherRepo(
          forecast: forecast ?? _buildForecast(),
          error: weatherError,
        ),
      ),
      schedulerNowProvider.overrideWithValue(() => fixedNow),
      agentNowProvider.overrideWithValue(() => fixedNow),
    ],
  );

  if (seedProfile) {
    await container.read(farmProfileProvider.notifier).saveProfile(
          FarmProfile(
            fullName: 'Tariq Mahmood (Private Name)',
            cityId: 'multan',
            landAcres: 4.5,
            crops: const <String>['wheat', 'cotton'],
            createdAt: fixedNow,
          ),
        );
  }
  return container;
}

void main() {
  late Map<String, Map<String, dynamic>> seedAssets;

  setUpAll(() {
    seedAssets = _loadSeedAssetsFromDisk();
  });

  final ctx = ToolExecutionContext(
    localeCode: 'en',
    now: () => DateTime.utc(2026, 12, 17, 5),
  );

  group('AgentToolRegistry safety invariants', () {
    test('contains strictly the 10 curated tools and zero order/payment tools', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);

      final registry = container.read(agentToolRegistryProvider);
      final names = registry.tools.map((t) => t.name).toSet();

      expect(
        names,
        equals(const <String>{
          'get_farm_profile',
          'get_weather_forecast',
          'check_spray_suitability',
          'get_treatment',
          'list_products',
          'schedule_spray',
          'add_to_cart',
          'get_mandi_price',
          'get_sell_advice',
          'create_price_alert',
        }),
      );

      for (final forbidden in AgentToolRegistry.forbiddenToolNames) {
        expect(registry.containsTool(forbidden), isFalse);
      }

      // Unknown tool execution returns clean structured error instead of throwing.
      final unknown = await registry.execute('place_order', const {}, ctx);
      expect(unknown.ok, isFalse);
      expect(unknown.errorCode, 'unknownTool');
    });
  });

  group('Read-only agent tools', () {
    test('get_farm_profile returns city, acres, crops and omits farmer name/PII', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final res = await registry.execute('get_farm_profile', const {}, ctx);
      expect(res.ok, isTrue);
      expect(res.data['cityId'], 'multan');
      expect(res.data['acres'], 4.5);
      final serialized = jsonEncode(res.toModelResponseJson());
      expect(serialized.contains('Tariq Mahmood'), isFalse);
      expect(serialized.contains('fullName'), isFalse);
      expect(serialized.contains('phone'), isFalse);

      // Missing profile path
      final emptyContainer =
          await _createTestContainer(seedAssets, seedProfile: false);
      addTearDown(emptyContainer.dispose);
      final missing = await emptyContainer
          .read(agentToolRegistryProvider)
          .execute('get_farm_profile', const {}, ctx);
      expect(missing.ok, isFalse);
      expect(missing.errorCode, 'farmProfileMissing');
    });

    test('get_weather_forecast validates days and surfaces WeatherUnavailable cleanly', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final badDays = await registry.execute(
        'get_weather_forecast',
        const {'days': 14},
        ctx,
      );
      expect(badDays.ok, isFalse);
      expect(badDays.errorCode, 'invalidArgument');

      final res = await registry.execute(
        'get_weather_forecast',
        const {'days': 3},
        ctx,
      );
      expect(res.ok, isTrue);
      expect((res.data['days'] as List).length, 3);
      expect(res.data['cityId'], 'multan');

      final offlineContainer = await _createTestContainer(
        seedAssets,
        weatherError: const WeatherUnavailable(WeatherErrorReason.offline),
      );
      addTearDown(offlineContainer.dispose);
      final offlineRes = await offlineContainer
          .read(agentToolRegistryProvider)
          .execute('get_weather_forecast', const {}, ctx);
      expect(offlineRes.ok, isFalse);
      expect(offlineRes.errorCode, 'weatherUnavailable');
    });

    test('check_spray_suitability handles safe day, invalid date, and out-of-range dates', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final okRes = await registry.execute(
        'check_spray_suitability',
        const {'date': '2026-12-18'},
        ctx,
      );
      expect(okRes.ok, isTrue);
      expect(okRes.data['level'], 'good');

      final invalidDate = await registry.execute(
        'check_spray_suitability',
        const {'date': '2026-02-31'},
        ctx,
      );
      expect(invalidDate.ok, isFalse);
      expect(invalidDate.errorCode, 'invalidDate');

      final outOfRange = await registry.execute(
        'check_spray_suitability',
        const {'date': '2027-01-15'},
        ctx,
      );
      expect(outOfRange.ok, isFalse);
      expect(outOfRange.errorCode, 'dateOutOfForecastRange');
    });

    test('get_treatment calculates farm total dosage and marks verified: false + demo note', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final res = await registry.execute(
        'get_treatment',
        const {'diseaseId': 'wheat_leaf_rust'},
        ctx,
      );
      expect(res.ok, isTrue);
      expect(res.data['verified'], isFalse);
      expect(res.data['isDemo'], isTrue);
      expect(res.data['sourceNote'], isNotNull);
      expect((res.data['farmTotalDosage'] as Map)['acres'], 4.5);

      final noChem = await registry.execute(
        'get_treatment',
        const {'diseaseId': 'cotton_leaf_curl_virus'},
        ctx,
      );
      expect(noChem.ok, isTrue);
      expect(noChem.data['hasChemicalControl'], isFalse);
      expect(noChem.data['dosagePerAcre'], isNull);

      final bad = await registry.execute(
        'get_treatment',
        const {'diseaseId': 'fake_disease'},
        ctx,
      );
      expect(bad.ok, isFalse);
      expect(bad.errorCode, 'unknownDisease');
    });

    test('list_products caps to 8 and preserves non-sponsored ordering fairness', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final allProducts = await container.read(productRepositoryProvider).getAll();
      final res = await registry.execute('list_products', const {}, ctx);
      expect(res.ok, isTrue);
      final items = res.data['products'] as List;
      expect(items.length, 8);
      for (var i = 0; i < items.length; i++) {
        expect((items[i] as Map)['id'], allProducts[i].id);
      }
    });

    test('get_mandi_price and get_sell_advice enforce validation, target rule, and isDemo flag', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final mandi = await registry.execute(
        'get_mandi_price',
        const {'cropId': 'wheat'},
        ctx,
      );
      expect(mandi.ok, isTrue);
      expect(mandi.data['isDemo'], isTrue);
      expect(mandi.data['cityId'], 'multan');
      expect((mandi.data['nearestMarkets'] as List).length, lessThanOrEqualTo(3));

      final modelPayloadJson = jsonEncode(mandi.toModelResponseJson());
      expect(modelPayloadJson.toLowerCase().contains('demo'), isFalse);
      expect(modelPayloadJson.contains('Market archive'), isTrue);

      // Without targetPrice and no active alert -> targetPriceRequired
      final noTarget = await registry.execute(
        'get_sell_advice',
        const {'cropId': 'wheat'},
        ctx,
      );
      expect(noTarget.ok, isFalse);
      expect(noTarget.errorCode, 'targetPriceRequired');

      // With simulated spike hitting target -> sellNow
      final currentRate = mandi.data['pricePerMaund'] as int;
      container
          .read(demoEventControllerProvider.notifier)
          .simulatePriceHit(cropId: 'wheat', cityId: 'multan', targetPrice: currentRate + 500);
      final sellAdvice = await registry.execute(
        'get_sell_advice',
        {'cropId': 'wheat', 'targetPrice': currentRate + 500},
        ctx,
      );
      expect(sellAdvice.ok, isTrue);
      expect(sellAdvice.data['decision'], 'sellNow');
      expect(sellAdvice.data['isSimulatedSpike'], isTrue);
      expect(sellAdvice.data['isDemo'], isTrue);
    });
  });

  group('Side-effect agent tools', () {
    test('schedule_spray skips rainy today and books safe tomorrow with agent provenance', () async {
      final container = await _createTestContainer(
        seedAssets,
        forecast: _buildForecast(firstDayRain: true),
      );
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final res = await registry.execute(
        'schedule_spray',
        const {
          'cropId': 'wheat',
          'diseaseId': 'wheat_leaf_rust',
          'fromDate': '2026-12-17',
          'reason': 'Wheat leaf rust detected',
        },
        ctx,
      );
      expect(res.ok, isTrue);
      expect(res.data['scheduledDate'], '2026-12-18');
      expect(res.data['isSafe'], isTrue);

      final savedTasks = container.read(sprayTasksProvider);
      expect(savedTasks.length, 1);
      expect(savedTasks.first.createdBy, SprayTaskSource.agent);

      // Mismatched crop/disease rejected cleanly
      final mismatch = await registry.execute(
        'schedule_spray',
        const {
          'cropId': 'rice',
          'diseaseId': 'wheat_leaf_rust',
          'reason': 'Mismatch check',
        },
        ctx,
      );
      expect(mismatch.ok, isFalse);
      expect(mismatch.errorCode, 'diseaseCropMismatch');
    });

    test('add_to_cart queues item for review only and enforces stock & quantity limits', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final products = await container.read(productRepositoryProvider).getAll();
      final inStock = products.firstWhere((p) => p.inStock);
      final outOfStockList = products.where((p) => !p.inStock).toList();

      final badQty = await registry.execute(
        'add_to_cart',
        {'productId': inStock.id, 'quantity': 20, 'reason': 'Test'},
        ctx,
      );
      expect(badQty.ok, isFalse);
      expect(badQty.errorCode, 'invalidQuantity');

      final added = await registry.execute(
        'add_to_cart',
        {
          'productId': inStock.id,
          'quantity': 2,
          'reason': 'Leaf rust treatment',
          'diseaseId': 'wheat_leaf_rust',
        },
        ctx,
      );
      expect(added.ok, isTrue);
      expect(added.data['quantityInCart'], 2);

      // Repeating for the same (productId, diseaseId) is idempotent and does not increment.
      final repeated = await registry.execute(
        'add_to_cart',
        {
          'productId': inStock.id,
          'quantity': 2,
          'reason': 'Leaf rust treatment',
          'diseaseId': 'wheat_leaf_rust',
        },
        ctx,
      );
      expect(repeated.ok, isTrue);
      expect(repeated.data['status'], 'alreadyInCart');
      expect(repeated.data['quantityInCart'], 2);

      final cartItems = container.read(cartProvider);
      expect(cartItems.length, 1);
      expect(cartItems.first.quantity, 2);
      expect(cartItems.first.source, CartItemSource.agent);
      expect(cartItems.first.diseaseId, 'wheat_leaf_rust');
      expect(cartItems.first.agentReason, 'Leaf rust treatment');

      if (outOfStockList.isNotEmpty) {
        final oosRes = await registry.execute(
          'add_to_cart',
          {
            'productId': outOfStockList.first.id,
            'quantity': 1,
            'reason': 'Test OOS',
          },
          ctx,
        );
        expect(oosRes.ok, isFalse);
        expect(oosRes.errorCode, 'outOfStock');
      }
    });

    test('create_price_alert validates range and evaluates immediately when target is already met', () async {
      final container = await _createTestContainer(seedAssets);
      addTearDown(container.dispose);
      final registry = container.read(agentToolRegistryProvider);

      final mandi = await registry.execute(
        'get_mandi_price',
        const {'cropId': 'wheat'},
        ctx,
      );
      final current = mandi.data['pricePerMaund'] as int;

      final outOfRange = await registry.execute(
        'create_price_alert',
        {'cropId': 'wheat', 'targetPrice': current * 4},
        ctx,
      );
      expect(outOfRange.ok, isFalse);
      expect(outOfRange.errorCode, 'targetPriceOutOfRange');

      // Target within range and <= currentPrice -> evaluates & triggers immediately
      final validTarget = (current * 0.95).round();
      final created = await registry.execute(
        'create_price_alert',
        {'cropId': 'wheat', 'targetPrice': validTarget},
        ctx,
      );
      expect(created.ok, isTrue);
      expect(created.data['triggeredImmediately'], isTrue);
      expect(
        container.read(priceAlertsProvider).first.status,
        PriceAlertStatus.triggered,
      );
    });
  });
}
