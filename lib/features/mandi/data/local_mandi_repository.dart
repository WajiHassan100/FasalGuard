import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/services/mock_latency.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../domain/demo_event_controller.dart';
import '../domain/mandi_market.dart';
import '../domain/mandi_price_generator.dart';
import '../domain/mandi_rate.dart';
import '../domain/mandi_repository.dart';

/// Callback returning currently active simulated demo events.
typedef DemoEventStateReader = DemoEventState Function();

/// Local deterministic demo implementation of [MandiRepository].
class LocalMandiRepository implements MandiRepository {
  LocalMandiRepository({
    this.loader = const RootBundleJsonLoader(),
    this.latencyOverride,
    DemoEventStateReader? readDemoEvents,
  }) : _readDemoEvents = readDemoEvents ?? _emptyEvents;

  static const String assetPath = 'assets/data/mandi_seed.json';
  static const String marketsAssetPath = 'assets/data/mandi_markets.json';

  final AssetJsonLoader loader;
  final Duration? latencyOverride;
  final DemoEventStateReader _readDemoEvents;
  Map<String, MandiSeedItem>? _cache;
  List<MandiMarket>? _marketsCache;

  static DemoEventState _emptyEvents() => const DemoEventState();

  Future<Map<String, MandiSeedItem>> _loadCached() async {
    if (_cache != null) return _cache!;

    final root = await loader.loadObject(assetPath);
    final rawItems = DemoDataPolicy.extractItems(root, assetName: assetPath);

    final byCrop = <String, MandiSeedItem>{};
    for (final json in rawItems) {
      final item = MandiSeedItem.fromJson(json);
      if (byCrop.containsKey(item.cropId)) {
        throw DataUnavailable(
          'Duplicate mandi_seed entry for crop: ${item.cropId}',
          entity: 'mandi_seed',
          id: item.cropId,
        );
      }
      byCrop[item.cropId] = item;
    }

    _cache = Map<String, MandiSeedItem>.unmodifiable(byCrop);
    return _cache!;
  }

  MandiSeedItem _requireSeed(
    Map<String, MandiSeedItem> seeds,
    String cropId,
  ) {
    final seed = seeds[cropId];
    if (seed == null) {
      throw DataUnavailable(
        'Unknown crop id for mandi rates: $cropId',
        entity: 'mandi',
        id: cropId,
      );
    }
    return seed;
  }

  PakistanCity _requireCity(String cityId) {
    final city = PakistanCities.findById(cityId);
    if (city == null) {
      throw DataUnavailable(
        'Unknown city id for mandi rates: $cityId',
        entity: 'mandi',
        id: cityId,
      );
    }
    return city;
  }

  Future<List<MandiMarket>> _loadMarketsCached() async {
    if (_marketsCache != null) return _marketsCache!;

    final root = await loader.loadObject(marketsAssetPath);
    final rawItems = DemoDataPolicy.extractItems(
      root,
      assetName: marketsAssetPath,
    );

    final seenIds = <String>{};
    final seenCities = <String>{};
    final markets = <MandiMarket>[];

    for (final json in rawItems) {
      final market = MandiMarket.fromJson(json);
      if (!seenIds.add(market.id)) {
        throw DataUnavailable(
          'Duplicate mandi market id: ${market.id}',
          entity: 'mandi_market',
          id: market.id,
        );
      }
      if (PakistanCities.findById(market.cityId) == null) {
        throw DataUnavailable(
          'Mandi market ${market.id} references unknown cityId: ${market.cityId}',
          entity: 'mandi_market',
          id: market.id,
        );
      }
      if (!seenCities.add(market.cityId)) {
        throw DataUnavailable(
          'Duplicate mandi market for city: ${market.cityId}',
          entity: 'mandi_market',
          id: market.id,
        );
      }
      markets.add(market);
    }

    _marketsCache = List<MandiMarket>.unmodifiable(markets);
    return _marketsCache!;
  }

  Future<List<NearestMandiMarket>> _computeNearestMarkets(
    String cityId, {
    required int limit,
  }) async {
    final origin = _requireCity(cityId);
    if (limit <= 0) return const [];

    final markets = await _loadMarketsCached();
    final entries = <NearestMandiMarket>[];
    for (final market in markets) {
      final targetCity = _requireCity(market.cityId);
      final distance = market.cityId == origin.id
          ? 0.0
          : haversineKm(
              origin.latitude,
              origin.longitude,
              targetCity.latitude,
              targetCity.longitude,
            );
      entries.add(NearestMandiMarket(market: market, distanceKm: distance));
    }

    entries.sort((a, b) {
      if (a.market.cityId == origin.id && b.market.cityId != origin.id) {
        return -1;
      }
      if (b.market.cityId == origin.id && a.market.cityId != origin.id) {
        return 1;
      }
      final cmp = a.distanceKm.compareTo(b.distanceKm);
      if (cmp != 0) return cmp;
      return a.market.id.compareTo(b.market.id);
    });

    return List<NearestMandiMarket>.unmodifiable(entries.take(limit));
  }

  @override
  Future<List<MandiRate>> getRates({
    String? cropId,
    String? cityId,
    DateTime? asOf,
  }) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );

    final seeds = await _loadCached();
    final targetDate = asOf ?? DateTime.now();
    final demoEvents = _readDemoEvents();

    final cropIds = cropId != null
        ? [_requireSeed(seeds, cropId).cropId]
        : seeds.keys.toList(growable: false);

    if (cityId != null) {
      _requireCity(cityId);
    }
    final cityIds = cityId != null
        ? [cityId]
        : PakistanCities.all.map((c) => c.id).toList(growable: false);

    final rates = <MandiRate>[];
    for (final cId in cropIds) {
      final seed = seeds[cId]!;
      for (final ctId in cityIds) {
        final spike = demoEvents.spikeFor(cId, ctId);
        rates.add(
          MandiPriceGenerator.generateRate(
            seed: seed,
            cityId: ctId,
            date: targetDate,
            simulatedSpikePrice: spike?.pricePerMaund,
          ),
        );
      }
    }
    return List<MandiRate>.unmodifiable(rates);
  }

  @override
  Future<MandiRate> getCurrentPrice(
    String cropId,
    String cityId, {
    DateTime? asOf,
  }) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );

    final seeds = await _loadCached();
    final seed = _requireSeed(seeds, cropId);
    _requireCity(cityId);

    final spike = _readDemoEvents().spikeFor(cropId, cityId);
    return MandiPriceGenerator.generateRate(
      seed: seed,
      cityId: cityId,
      date: asOf ?? DateTime.now(),
      simulatedSpikePrice: spike?.pricePerMaund,
    );
  }

  @override
  Future<MandiHistory> getHistory(
    String cropId,
    String cityId, {
    int days = 30,
    DateTime? asOf,
  }) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );

    if (days <= 0) {
      throw const DataUnavailable(
        'History days must be positive',
        entity: 'mandi',
      );
    }

    final seeds = await _loadCached();
    final seed = _requireSeed(seeds, cropId);
    _requireCity(cityId);

    final endDay = MandiPriceGenerator.normalizeUtcDay(asOf ?? DateTime.now());
    final spike = _readDemoEvents().spikeFor(cropId, cityId);
    final points = <MandiHistoryPoint>[];

    for (var offset = days - 1; offset >= 0; offset--) {
      final day = endDay.subtract(Duration(days: offset));
      final isLatestDay = offset == 0;
      final generated = MandiPriceGenerator.generatePrice(
        seed: seed,
        cityId: cityId,
        date: day,
      );
      final effective =
          (isLatestDay && spike != null) ? spike.pricePerMaund : generated;
      points.add(
        MandiHistoryPoint(
          date: day,
          pricePerMaund: effective,
          isDemo: true,
          isSimulatedSpike: isLatestDay && spike != null,
        ),
      );
    }

    return MandiHistory(
      cropId: cropId,
      cityId: cityId,
      points: List<MandiHistoryPoint>.unmodifiable(points),
      isDemo: true,
    );
  }

  @override
  Future<List<MandiMarket>> getMarkets() async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    return _loadMarketsCached();
  }

  @override
  Future<List<NearestMandiMarket>> getNearestMarkets(
    String cityId, {
    int limit = 4,
  }) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    return _computeNearestMarkets(cityId, limit: limit);
  }

  @override
  Future<List<MandiMarketRate>> getMarketRates(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  }) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );

    final seeds = await _loadCached();
    final seed = _requireSeed(seeds, cropId);
    final nearest = await _computeNearestMarkets(cityId, limit: limit);
    final targetDate = asOf ?? DateTime.now();
    final demoEvents = _readDemoEvents();

    final results = <MandiMarketRate>[];
    for (final entry in nearest) {
      final spike = demoEvents.spikeFor(cropId, entry.market.cityId);
      final rate = MandiPriceGenerator.generateRate(
        seed: seed,
        cityId: entry.market.cityId,
        date: targetDate,
        simulatedSpikePrice: spike?.pricePerMaund,
      );
      results.add(
        MandiMarketRate(
          market: entry.market,
          rate: rate,
          distanceKm: entry.distanceKm,
        ),
      );
    }
    return List<MandiMarketRate>.unmodifiable(results);
  }

  @override
  Future<List<MandiMarketComparison>> getNearestMarketComparisons(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  }) async {
    final rates = await getMarketRates(
      cropId,
      cityId,
      limit: limit,
      asOf: asOf,
    );
    return List<MandiMarketComparison>.unmodifiable(
      rates.map(
        (item) => MandiMarketComparison(
          market: item.market,
          distanceKm: item.distanceKm,
          rate: item.rate,
        ),
      ),
    );
  }
}
