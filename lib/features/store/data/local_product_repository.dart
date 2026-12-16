import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/services/mock_latency.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';

/// Local bundled-JSON implementation of [ProductRepository].
class LocalProductRepository implements ProductRepository {
  LocalProductRepository({
    this.loader = const RootBundleJsonLoader(),
    this.latencyOverride,
  });

  static const String assetPath = 'assets/data/products.json';

  final AssetJsonLoader loader;
  final Duration? latencyOverride;
  List<Product>? _cache;

  Future<List<Product>> _loadCached() async {
    if (_cache != null) return _cache!;

    final root = await loader.loadObject(assetPath);
    final rawItems = DemoDataPolicy.extractItems(root, assetName: assetPath);

    final seenIds = <String>{};
    final items = <Product>[];
    for (final json in rawItems) {
      final product = Product.fromJson(json);
      if (!seenIds.add(product.id)) {
        throw DataUnavailable(
          'Duplicate product id: ${product.id}',
          entity: 'product',
          id: product.id,
        );
      }
      items.add(product);
    }

    _cache = List<Product>.unmodifiable(items);
    return _cache!;
  }

  @override
  Future<List<Product>> getAll({
    ProductCategory? category,
    String? cropId,
    bool sponsoredOnly = false,
    String? query,
  }) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );

    final all = await _loadCached();
    final q = query?.trim().toLowerCase() ?? '';

    return all.where((p) {
      if (category != null && p.category != category) return false;
      if (cropId != null && !p.relatedCropIds.contains(cropId)) return false;
      if (sponsoredOnly && !p.sponsored) return false;
      if (q.isNotEmpty) {
        final haystack = [
          p.names.en,
          p.names.ur,
          p.names.urLatn,
          p.brandName,
          if (p.activeIngredient != null) p.activeIngredient!,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Future<Product> getById(String id) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final all = await _loadCached();
    for (final product in all) {
      if (product.id == id) return product;
    }
    throw DataUnavailable('Unknown product id: $id', entity: 'product', id: id);
  }

  @override
  Future<List<Product>> getRecommendedForDisease(String diseaseId) async {
    await MockLatency.simulate(
      minMs: DemoDataPolicy.repositoryLatencyMinMs,
      maxMs: DemoDataPolicy.repositoryLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    final all = await _loadCached();
    final matches = all
        .where((p) => p.relatedDiseaseIds.contains(diseaseId))
        .toList();
    matches.sort((a, b) {
      if (a.sponsored == b.sponsored) return 0;
      return a.sponsored ? -1 : 1;
    });
    return List<Product>.unmodifiable(matches);
  }
}
