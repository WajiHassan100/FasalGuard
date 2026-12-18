import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_origin.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/data/firestore_catalog_loader.dart';
import '../../../core/data/firestore_paths.dart';
import '../domain/disease.dart';
import '../domain/disease_repository.dart';
import 'disease_firestore_mapper.dart';
import 'local_disease_repository.dart';

/// Cloud Firestore implementation of [DiseaseRepository] with cached and bundled fallback.
class FirestoreDiseaseRepository implements DiseaseRepository {
  FirestoreDiseaseRepository({
    required FirebaseFirestore firestore,
    AssetJsonLoader assetLoader = const RootBundleJsonLoader(),
    SharedPreferences? preferences,
    DateTime Function()? now,
    void Function(DataOrigin origin)? onOriginResolved,
  }) : _loader = FirestoreCatalogLoader<Disease>(
          firestore: firestore,
          collectionPath: FirestorePaths.catalogDiseasesCollection,
          fromFirestore: (data, docId) => DiseaseFirestoreMapper.fromFirestore(
            data,
            documentId: docId,
          ),
          loadBundledFallback: () => _loadBundledAll(assetLoader),
          preferences: preferences,
          cacheTimestampKey: AppStorageKeys.catalogDiseasesFetchAt,
          now: now,
          onOriginResolved: onOriginResolved,
        );

  final FirestoreCatalogLoader<Disease> _loader;

  DataOrigin get currentOrigin => _loader.currentOrigin;

  void invalidateCache() => _loader.invalidate();

  static Future<List<Disease>> _loadBundledAll(AssetJsonLoader loader) async {
    final root = await loader.loadObject(LocalDiseaseRepository.assetPath);
    final rawItems = DemoDataPolicy.extractItems(
      root,
      assetName: LocalDiseaseRepository.assetPath,
    );
    return List<Disease>.unmodifiable(
      rawItems.map(Disease.fromJson),
    );
  }

  @override
  Future<List<Disease>> getByCrop(String cropId) async {
    final diseases = await _loader.loadAll();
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
    final diseases = await _loader.loadAll();
    for (final disease in diseases) {
      if (disease.id == id) return disease;
    }
    throw DataUnavailable('Unknown disease id: $id', entity: 'disease', id: id);
  }

  @override
  Future<Disease?> getByAiLabel(String label) async {
    final normalized = label.trim().toLowerCase();
    if (normalized == 'healthy' || normalized == 'unknown') {
      return null;
    }
    final diseases = await _loader.loadAll();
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
