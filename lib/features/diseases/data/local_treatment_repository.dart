import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/services/mock_latency.dart';
import '../domain/treatment.dart';
import '../domain/treatment_repository.dart';

/// Local bundled-JSON implementation of [TreatmentRepository].
class LocalTreatmentRepository implements TreatmentRepository {
  LocalTreatmentRepository({
    this.loader = const RootBundleJsonLoader(),
    this.latencyOverride,
  });

  static const String assetPath = 'assets/data/treatments.json';

  final AssetJsonLoader loader;
  final Duration? latencyOverride;
  List<Treatment>? _cache;

  Future<List<Treatment>> _loadCached() async {
    if (_cache != null) return _cache!;

    final root = await loader.loadObject(assetPath);
    final rawItems = DemoDataPolicy.extractItems(root, assetName: assetPath);

    final seenIds = <String>{};
    final seenDiseases = <String>{};
    final items = <Treatment>[];

    for (final json in rawItems) {
      final treatment = Treatment.fromJson(json);
      if (!seenIds.add(treatment.id)) {
        throw DataUnavailable(
          'Duplicate treatment id: ${treatment.id}',
          entity: 'treatment',
          id: treatment.id,
        );
      }
      if (!seenDiseases.add(treatment.diseaseId)) {
        throw DataUnavailable(
          'Duplicate treatment for diseaseId: ${treatment.diseaseId}',
          entity: 'treatment',
          id: treatment.diseaseId,
        );
      }
      items.add(treatment);
    }

    _cache = List<Treatment>.unmodifiable(items);
    return _cache!;
  }

  @override
  Future<List<Treatment>> getAll() async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    return _loadCached();
  }

  @override
  Future<Treatment> getForDisease(String diseaseId) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final treatments = await _loadCached();
    for (final treatment in treatments) {
      if (treatment.diseaseId == diseaseId) return treatment;
    }
    throw DataUnavailable(
      'No treatment available for disease: $diseaseId',
      entity: 'treatment',
      id: diseaseId,
    );
  }
}
