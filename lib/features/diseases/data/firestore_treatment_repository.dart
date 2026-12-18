import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_origin.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/firestore_catalog_loader.dart';
import '../../../core/data/firestore_paths.dart';
import '../domain/treatment.dart';
import '../domain/treatment_repository.dart';
import 'local_treatment_repository.dart';
import 'treatment_firestore_mapper.dart';

/// Cloud Firestore implementation of [TreatmentRepository] with cached and bundled fallback.
class FirestoreTreatmentRepository implements TreatmentRepository {
  FirestoreTreatmentRepository({
    required FirebaseFirestore firestore,
    required LocalTreatmentRepository bundledFallback,
    SharedPreferences? preferences,
    DateTime Function()? now,
    void Function(DataOrigin origin)? onOriginResolved,
  }) : _loader = FirestoreCatalogLoader<Treatment>(
          firestore: firestore,
          collectionPath: FirestorePaths.catalogTreatmentsCollection,
          fromFirestore: (data, docId) => TreatmentFirestoreMapper.fromFirestore(
            data,
            documentId: docId,
          ),
          loadBundledFallback: () => bundledFallback.getAll(),
          preferences: preferences,
          cacheTimestampKey: AppStorageKeys.catalogTreatmentsFetchAt,
          now: now,
          onOriginResolved: onOriginResolved,
        );

  final FirestoreCatalogLoader<Treatment> _loader;

  DataOrigin get currentOrigin => _loader.currentOrigin;

  void invalidateCache() => _loader.invalidate();

  @override
  Future<List<Treatment>> getAll() => _loader.loadAll();

  @override
  Future<Treatment> getForDisease(String diseaseId) async {
    final treatments = await _loader.loadAll();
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
