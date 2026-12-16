import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/services/mock_latency.dart';
import '../domain/disease.dart';
import '../domain/disease_repository.dart';

/// Local bundled-JSON implementation of [DiseaseRepository].
class LocalDiseaseRepository implements DiseaseRepository {
  LocalDiseaseRepository({
    this.loader = const RootBundleJsonLoader(),
    this.latencyOverride,
  });

  static const String assetPath = 'assets/data/diseases.json';

  final AssetJsonLoader loader;
  final Duration? latencyOverride;
  List<Disease>? _cache;

  Future<List<Disease>> _loadCached() async {
    if (_cache != null) return _cache!;

    final root = await loader.loadObject(assetPath);
    final rawItems = DemoDataPolicy.extractItems(root, assetName: assetPath);

    final seenIds = <String>{};
    final labelsByCrop = <String, Set<String>>{};
    final items = <Disease>[];

    for (final json in rawItems) {
      final disease = Disease.fromJson(json);
      if (!seenIds.add(disease.id)) {
        throw DataUnavailable(
          'Duplicate disease id: ${disease.id}',
          entity: 'disease',
          id: disease.id,
        );
      }
      final cropLabels = labelsByCrop.putIfAbsent(disease.cropId, () => {});
      if (!cropLabels.add(disease.aiLabel)) {
        throw DataUnavailable(
          'Duplicate aiLabel "${disease.aiLabel}" in crop ${disease.cropId}',
          entity: 'disease',
          id: disease.id,
        );
      }
      items.add(disease);
    }

    _cache = List<Disease>.unmodifiable(items);
    return _cache!;
  }

  @override
  Future<List<Disease>> getByCrop(String cropId) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final diseases = await _loadCached();
    final filtered =
        diseases.where((d) => d.cropId == cropId).toList(growable: false);
    if (filtered.isEmpty) {
      throw DataUnavailable(
        'No diseases found for crop: $cropId',
        entity: 'disease',
        id: cropId,
      );
    }
    return filtered;
  }

  @override
  Future<Disease> getById(String id) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final diseases = await _loadCached();
    for (final disease in diseases) {
      if (disease.id == id) return disease;
    }
    throw DataUnavailable('Unknown disease id: $id', entity: 'disease', id: id);
  }

  @override
  Future<Disease?> getByAiLabel(String label) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final normalized = label.trim().toLowerCase();
    if (normalized == 'healthy' || normalized == 'unknown') {
      return null;
    }

    final diseases = await _loadCached();
    for (final disease in diseases) {
      if (disease.aiLabel == normalized) return disease;
    }
    throw DataUnavailable(
      'Unknown AI label: $label',
      entity: 'disease',
      id: label,
    );
  }

  @override
  Future<List<String>> getAiLabelsForCrop(String cropId) async {
    final diseases = await getByCrop(cropId);
    return diseases.map((d) => d.aiLabel).toList(growable: false);
  }
}
