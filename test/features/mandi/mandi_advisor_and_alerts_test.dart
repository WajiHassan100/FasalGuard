import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/seed_validator.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/mandi/data/local_mandi_repository.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/mandi_market.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/mandi/domain/price_trend.dart';
import 'package:fasalguard/features/mandi/domain/sell_advisor.dart';
import 'package:fasalguard/features/mandi/domain/sell_rules.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';

class _MapAssetLoader implements AssetJsonLoader {
  const _MapAssetLoader(this.maps);

  final Map<String, Map<String, dynamic>> maps;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    final value = maps[assetPath];
    if (value == null) {
      throw DataUnavailable('Missing test asset: $assetPath');
    }
    return value;
  }
}

List<MandiHistoryPoint> _makeHistory(List<int> prices) {
  final start = DateTime.utc(2026, 12, 1);
  return [
    for (var i = 0; i < prices.length; i++)
      MandiHistoryPoint(
        date: start.add(Duration(days: i)),
        pricePerMaund: prices[i],
        isDemo: true,
      ),
  ];
}

MandiMarketRate _makeMarketRate({
  required String cityId,
  required int price,
  required double distanceKm,
}) {
  return MandiMarketRate(
    market: MandiMarket(
      id: 'mkt_$cityId',
      cityId: cityId,
      names: MandiMarket.fromJson({
        'id': 'mkt_$cityId',
        'cityId': cityId,
        'names': {
          'en': '$cityId Grain Market',
          'ur': '$cityId منڈی',
          'ur_Latn': '$cityId Mandi',
        },
      }).names,
    ),
    rate: MandiRate(
      cropId: 'wheat',
      cityId: cityId,
      pricePerMaund: price,
      asOf: DateTime.utc(2026, 12, 17),
      changePct: 0.5,
      isDemo: true,
    ),
    distanceKm: distanceKm,
  );
}

void main() {
  late Map<String, Map<String, dynamic>> realSeedMaps;

  setUpAll(() async {
    final paths = [
      'assets/data/crops.json',
      'assets/data/diseases.json',
      'assets/data/treatments.json',
      'assets/data/products.json',
      'assets/data/mandi_seed.json',
      'assets/data/mandi_markets.json',
    ];
    realSeedMaps = {
      for (final p in paths)
        p: jsonDecode(await File(p).readAsString()) as Map<String, dynamic>,
    };
  });

  group('Mandi Markets, Haversine & SeedValidator', () {
    test('haversineKm is zero for identical coordinates and symmetric', () {
      const multanLat = 30.1575;
      const multanLon = 71.5249;
      const lahoreLat = 31.5204;
      const lahoreLon = 74.3587;

      expect(haversineKm(multanLat, multanLon, multanLat, multanLon), 0.0);
      final d1 = haversineKm(multanLat, multanLon, lahoreLat, lahoreLon);
      final d2 = haversineKm(lahoreLat, lahoreLon, multanLat, multanLon);
      expect(d1, closeTo(d2, 0.001));
      expect(d1, inInclusiveRange(280.0, 350.0));
    });

    test('getNearestMarkets places farmer own city first with distance 0', () async {
      final repo = LocalMandiRepository(
        loader: _MapAssetLoader(realSeedMaps),
        latencyOverride: Duration.zero,
      );

      final all = await repo.getMarkets();
      expect(all.length, PakistanCities.all.length);

      final nearest = await repo.getNearestMarkets('multan', limit: 4);
      expect(nearest.length, 4);
      expect(nearest.first.market.cityId, 'multan');
      expect(nearest.first.distanceKm, 0.0);
      for (var i = 1; i < nearest.length; i++) {
        expect(
          nearest[i].distanceKm,
          greaterThanOrEqualTo(nearest[i - 1].distanceKm),
        );
      }
    });

    test('getMarketRates returns prices with active simulation applied', () async {
      var events = const DemoEventState();
      final repo = LocalMandiRepository(
        loader: _MapAssetLoader(realSeedMaps),
        latencyOverride: Duration.zero,
        readDemoEvents: () => events,
      );

      final date = DateTime.utc(2026, 12, 17);
      final baseRates = await repo.getMarketRates(
        'wheat',
        'multan',
        limit: 4,
        asOf: date,
      );
      expect(baseRates.length, 4);
      expect(baseRates.first.market.cityId, 'multan');
      expect(baseRates.first.rate.isSimulatedSpike, isFalse);

      events = DemoEventState(
        mandiSpikes: {
          DemoEventState.keyFor('wheat', 'multan'): MandiSpikeOverride(
            cropId: 'wheat',
            cityId: 'multan',
            pricePerMaund: 4444,
            triggeredAt: date,
          ),
        },
      );
      final spikedRates = await repo.getMarketRates(
        'wheat',
        'multan',
        limit: 4,
        asOf: date,
      );
      expect(spikedRates.first.pricePerMaund, 4444);
      expect(spikedRates.first.rate.isSimulatedSpike, isTrue);
    });

    test('SeedValidator validates mandi_markets and rejects invalid city or missing coverage', () async {
      final bundle = await SeedValidator.loadAndValidate(
        loader: _MapAssetLoader(realSeedMaps),
      );
      expect(bundle.mandiMarkets.length, PakistanCities.all.length);

      final badCityRoot = jsonDecode(
        jsonEncode(realSeedMaps['assets/data/mandi_markets.json']),
      ) as Map<String, dynamic>;
      (badCityRoot['items'] as List).first['cityId'] = 'unknown_city';

      expect(
        () => SeedValidator.validateRawRoots(
          cropsRoot: realSeedMaps['assets/data/crops.json']!,
          diseasesRoot: realSeedMaps['assets/data/diseases.json']!,
          treatmentsRoot: realSeedMaps['assets/data/treatments.json']!,
          productsRoot: realSeedMaps['assets/data/products.json']!,
          mandiRoot: realSeedMaps['assets/data/mandi_seed.json']!,
          mandiMarketsRoot: badCityRoot,
        ),
        throwsA(isA<DataUnavailable>()),
      );

      final missingCityRoot = jsonDecode(
        jsonEncode(realSeedMaps['assets/data/mandi_markets.json']),
      ) as Map<String, dynamic>;
      (missingCityRoot['items'] as List).removeLast();

      expect(
        () => SeedValidator.validateRawRoots(
          cropsRoot: realSeedMaps['assets/data/crops.json']!,
          diseasesRoot: realSeedMaps['assets/data/diseases.json']!,
          treatmentsRoot: realSeedMaps['assets/data/treatments.json']!,
          productsRoot: realSeedMaps['assets/data/products.json']!,
          mandiRoot: realSeedMaps['assets/data/mandi_seed.json']!,
          mandiMarketsRoot: missingCityRoot,
        ),
        throwsA(isA<DataUnavailable>()),
      );
    });
  });

  group('PriceTrend & SellAdvisor', () {
    test('PriceTrend classifies rising, falling, and flat 7-day windows', () {
      final rising = PriceTrend.compute(
        _makeHistory([3400, 3440, 3490, 3530, 3580, 3630, 3690]),
      );
      expect(rising.direction, TrendDirection.rising);
      expect(
        rising.slopePctPerDay,
        greaterThan(SellRules.flatSlopeThresholdPctPerDay),
      );

      final falling = PriceTrend.compute(
        _makeHistory([3700, 3650, 3600, 3550, 3500, 3450, 3400]),
      );
      expect(falling.direction, TrendDirection.falling);
      expect(
        falling.slopePctPerDay,
        lessThan(-SellRules.flatSlopeThresholdPctPerDay),
      );

      final flat = PriceTrend.compute(
        _makeHistory([3600, 3602, 3599, 3601, 3600, 3602, 3600]),
      );
      expect(flat.direction, TrendDirection.flat);
    });

    test('SellAdvisor returns noConclusion when < 7 points or invalid inputs', () {
      final shortHistory = _makeHistory([3500, 3520, 3540, 3560, 3580, 3600]);
      final fewPointsDecision = SellAdvisor.evaluate(
        currentPrice: 3600,
        targetPrice: 3800,
        history: shortHistory,
      );
      expect(fewPointsDecision.type, SellDecisionType.noConclusion);
      expect(fewPointsDecision.reasons, [SellReason.insufficientData]);

      final invalidDecision = SellAdvisor.evaluate(
        currentPrice: 3600,
        targetPrice: 0,
        history: _makeHistory([3500, 3520, 3540, 3560, 3580, 3600, 3620]),
      );
      expect(invalidDecision.type, SellDecisionType.noConclusion);
      expect(invalidDecision.reasons, [SellReason.invalidInput]);
    });

    test('SellAdvisor advises SELL NOW when target reached or >=97% & falling', () {
      final rising7 = _makeHistory([3500, 3540, 3590, 3640, 3700, 3750, 3800]);
      final reached = SellAdvisor.evaluate(
        currentPrice: 3800,
        targetPrice: 3800,
        history: rising7,
      );
      expect(reached.type, SellDecisionType.sellNow);
      expect(reached.reasons, contains(SellReason.targetReached));

      final falling7 = _makeHistory([3980, 3930, 3880, 3830, 3780, 3740, 3700]);
      // 3700 / 3800 = 97.37% >= 97% AND falling -> SELL NOW
      final nearAndFalling = SellAdvisor.evaluate(
        currentPrice: 3700,
        targetPrice: 3800,
        history: falling7,
      );
      expect(nearAndFalling.type, SellDecisionType.sellNow);
      expect(
        nearAndFalling.reasons,
        containsAll([SellReason.nearTargetAndFalling, SellReason.trendFalling]),
      );
    });

    test('SellAdvisor advises HOLD with ApproachingTarget when rising within 5%', () {
      // 3650 vs 3800 -> gap 150 (3.95% <= 5%) AND rising -> HOLD + ApproachingTarget
      final rising7 = _makeHistory([3450, 3480, 3510, 3550, 3590, 3620, 3650]);
      final decision = SellAdvisor.evaluate(
        currentPrice: 3650,
        targetPrice: 3800,
        history: rising7,
      );
      expect(decision.type, SellDecisionType.hold);
      expect(
        decision.reasons,
        containsAll([
          SellReason.belowTarget,
          SellReason.approachingTarget,
          SellReason.trendRising,
        ]),
      );
    });

    test('betterPriceNearby highlights >=2% uplift and ignores <2%', () {
      final local = _makeMarketRate(cityId: 'multan', price: 3600, distanceKm: 0);
      final tooClosePrice = _makeMarketRate(
        cityId: 'sahiwal',
        price: 3650, // +1.39% < 2%
        distanceKm: 165,
      );
      final betterPrice = _makeMarketRate(
        cityId: 'lahore',
        price: 3720, // +3.33% >= 2%
        distanceKm: 310,
      );

      final none = SellAdvisor.findBetterPriceNearby(
        localPricePerMaund: 3600,
        marketRates: [local, tooClosePrice],
        localCityId: 'multan',
      );
      expect(none, isNull);

      final found = SellAdvisor.findBetterPriceNearby(
        localPricePerMaund: 3600,
        marketRates: [local, tooClosePrice, betterPrice],
        localCityId: 'multan',
      );
      expect(found, isNotNull);
      expect(found!.marketRate.market.cityId, 'lahore');
      expect(found.priceDeltaPkr, 120);
      expect(found.upliftPct, greaterThanOrEqualTo(2.0));
    });
  });

  group('PriceAlert persistence, validation, evaluation & simulation', () {
    test('PriceAlert JSON round-trip and validation bounds (50%..200%, max 10 active)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(priceAlertsProvider.notifier);

      final zero = await notifier.createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 0,
        currentPrice: 3000,
      );
      expect(
        zero,
        isA<CreatePriceAlertFailure>().having(
          (f) => f.error,
          'error',
          PriceAlertValidationError.nonPositiveTarget,
        ),
      );

      final belowMin = await notifier.createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 1499,
        currentPrice: 3000,
      );
      expect(
        belowMin,
        isA<CreatePriceAlertFailure>().having(
          (f) => f.error,
          'error',
          PriceAlertValidationError.outOfRange,
        ),
      );

      final aboveMax = await notifier.createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 6001,
        currentPrice: 3000,
      );
      expect(
        aboveMax,
        isA<CreatePriceAlertFailure>().having(
          (f) => f.error,
          'error',
          PriceAlertValidationError.outOfRange,
        ),
      );

      // Exact boundary 50% (1500) and 200% (6000) succeed, up to max 10 active
      for (var i = 0; i < 10; i++) {
        final target = i == 0 ? 1500 : (i == 9 ? 6000 : 3100 + i * 50);
        final res = await notifier.createAlert(
          cropId: 'wheat',
          cityId: 'multan',
          targetPrice: target,
          currentPrice: 3000,
        );
        expect(res, isA<CreatePriceAlertSuccess>());
      }

      final eleventh = await notifier.createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 3500,
        currentPrice: 3000,
      );
      expect(
        eleventh,
        isA<CreatePriceAlertFailure>().having(
          (f) => f.error,
          'error',
          PriceAlertValidationError.maxActiveReached,
        ),
      );

      // Reload from a fresh container backed by same SharedPreferences
      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container2.dispose);
      final reloaded = container2.read(priceAlertsProvider);
      expect(reloaded.length, 10);
      expect(
        PriceAlert.fromJson(reloaded.first.toJson()).targetPrice,
        reloaded.first.targetPrice,
      );

      // Cancel frees a slot
      await container2.read(priceAlertsProvider.notifier).cancelAlert(reloaded.first.id);
      final afterCancel = await container2.read(priceAlertsProvider.notifier).createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 3500,
        currentPrice: 3000,
      );
      expect(afterCancel, isA<CreatePriceAlertSuccess>());
    });

    test('PriceAlertEvaluator triggers once on simulated price hit and simulation does not persist across restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          assetJsonLoaderProvider.overrideWithValue(_MapAssetLoader(realSeedMaps)),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(container.dispose);

      final currentRate = await container
          .read(mandiRepositoryProvider)
          .getCurrentPrice('wheat', 'multan');
      final highTarget = (currentRate.pricePerMaund * 1.15).round();

      final createRes = await container.read(priceAlertsProvider.notifier).createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: highTarget,
        currentPrice: currentRate.pricePerMaund,
      );
      expect(createRes, isA<CreatePriceAlertSuccess>());

      final evaluator = container.read(priceAlertEvaluatorProvider);
      final emissions = <List<PriceAlert>>[];
      final sub = evaluator.newlyTriggeredStream.listen(emissions.add);
      addTearDown(sub.cancel);

      // Before simulation: stays active
      final beforeSpike = await evaluator.evaluateAll();
      expect(beforeSpike, isEmpty);
      expect(container.read(triggeredAlertsProvider), isEmpty);

      // Simulate price hit: ~target * 1.02
      container.read(demoEventControllerProvider.notifier).simulatePriceHit(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: highTarget,
      );

      final afterSpike = await evaluator.evaluateAll(DateTime.utc(2026, 12, 17, 9));
      await Future<void>.delayed(Duration.zero);
      expect(afterSpike.length, 1);
      expect(afterSpike.first.status, PriceAlertStatus.triggered);
      expect(afterSpike.first.triggeredPrice, greaterThanOrEqualTo(highTarget));
      expect(emissions.length, 1);
      expect(container.read(triggeredAlertsProvider).length, 1);

      // Second evaluation does not re-trigger already triggered alert
      final secondEval = await evaluator.evaluateAll();
      expect(secondEval, isEmpty);

      // Clear clears simulation
      container.read(demoEventControllerProvider.notifier).clear();
      expect(
        container.read(activePriceSimulationProvider((cropId: 'wheat', cityId: 'multan'))),
        isNull,
      );

      // Fresh container simulating app restart does NOT retain simulated spike
      container.read(demoEventControllerProvider.notifier).simulatePriceHit(
        cropId: 'rice',
        cityId: 'lahore',
        targetPrice: 5000,
      );
      final restarted = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          assetJsonLoaderProvider.overrideWithValue(_MapAssetLoader(realSeedMaps)),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(restarted.dispose);
      expect(
        restarted.read(activePriceSimulationProvider((cropId: 'rice', cityId: 'lahore'))),
        isNull,
      );
      // Persisted triggered alert remains across restart
      expect(restarted.read(triggeredAlertsProvider).length, 1);
    });
  });
}
