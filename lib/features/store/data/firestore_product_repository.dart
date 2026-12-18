import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_origin.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/firestore_catalog_loader.dart';
import '../../../core/data/firestore_paths.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';
import 'local_product_repository.dart';
import 'product_firestore_mapper.dart';

/// Cloud Firestore implementation of [ProductRepository] with cached and bundled fallback.
class FirestoreProductRepository implements ProductRepository {
  FirestoreProductRepository({
    required FirebaseFirestore firestore,
    required LocalProductRepository bundledFallback,
    SharedPreferences? preferences,
    DateTime Function()? now,
    void Function(DataOrigin origin)? onOriginResolved,
  }) : _loader = FirestoreCatalogLoader<Product>(
          firestore: firestore,
          collectionPath: FirestorePaths.catalogProductsCollection,
          fromFirestore: (data, docId) => ProductFirestoreMapper.fromFirestore(
            data,
            documentId: docId,
          ),
          loadBundledFallback: () => bundledFallback.getAll(),
          preferences: preferences,
          cacheTimestampKey: AppStorageKeys.catalogProductsFetchAt,
          now: now,
          onOriginResolved: onOriginResolved,
        );

  final FirestoreCatalogLoader<Product> _loader;

  DataOrigin get currentOrigin => _loader.currentOrigin;

  void invalidateCache() => _loader.invalidate();

  @override
  Future<List<Product>> getAll({
    ProductCategory? category,
    String? cropId,
    bool sponsoredOnly = false,
    String? query,
  }) async {
    final all = await _loader.loadAll();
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
          ?p.activeIngredient,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Future<Product> getById(String id) async {
    final all = await _loader.loadAll();
    for (final product in all) {
      if (product.id == id) return product;
    }
    throw DataUnavailable('Unknown product id: $id', entity: 'product', id: id);
  }

  @override
  Future<List<Product>> getRecommendedForDisease(String diseaseId) async {
    final all = await _loader.loadAll();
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
