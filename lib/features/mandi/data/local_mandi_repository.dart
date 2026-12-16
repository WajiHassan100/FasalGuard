import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/services/mock_latency.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../domain/demo_event_controller.dart';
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

  final AssetJsonLoader loader;
  final Duration? latencyOverride;
  final DemoEventStateReader _readDemoEvents;
  Map<String, MandiSeedItem>? _cache;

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

  void _requireCity(String cityId) {
    if (PakistanCities.findById(cityId) == null) {
      throw DataUnavailable(
        'Unknown city id for mandi rates: $cityId',
        entity: 'mandi',
        id: cityId,
      );
    }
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
}
