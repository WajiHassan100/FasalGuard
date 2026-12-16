import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/services/mock_latency.dart';
import '../domain/crop.dart';
import '../domain/crop_repository.dart';

/// Local bundled-JSON implementation of [CropRepository].
class LocalCropRepository implements CropRepository {
  LocalCropRepository({
    this.loader = const RootBundleJsonLoader(),
    this.latencyOverride,
  });

  static const String assetPath = 'assets/data/crops.json';

  final AssetJsonLoader loader;
  final Duration? latencyOverride;
  List<Crop>? _cache;

  Future<List<Crop>> _loadCached() async {
    if (_cache != null) return _cache!;

    final root = await loader.loadObject(assetPath);
    final rawItems = DemoDataPolicy.extractItems(root, assetName: assetPath);

    final seenIds = <String>{};
    final items = <Crop>[];
    for (final json in rawItems) {
      final crop = Crop.fromJson(json);
      if (!seenIds.add(crop.id)) {
        throw DataUnavailable(
          'Duplicate crop id: ${crop.id}',
          entity: 'crop',
          id: crop.id,
        );
      }
      items.add(crop);
    }

    _cache = List<Crop>.unmodifiable(items);
    return _cache!;
  }

  @override
  Future<List<Crop>> getAll() async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    return _loadCached();
  }

  @override
  Future<Crop> getById(String id) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final crops = await _loadCached();
    for (final crop in crops) {
      if (crop.id == id) return crop;
    }
    throw DataUnavailable('Unknown crop id: $id', entity: 'crop', id: id);
  }
}
