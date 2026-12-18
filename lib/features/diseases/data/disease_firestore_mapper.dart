import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/disease.dart';

/// Defensive Firestore mapper for `catalog_diseases/{diseaseId}`.
abstract final class DiseaseFirestoreMapper {
  DiseaseFirestoreMapper._();

  static Map<String, dynamic> toFirestore(Disease disease) {
    return <String, dynamic>{
      'id': disease.id,
      'cropId': disease.cropId,
      'aiLabel': disease.aiLabel,
      'names': disease.names.toJson(),
      'symptoms': disease.symptoms
          .map((item) => item.toJson())
          .toList(growable: false),
      'severityLevels': disease.severityLevels,
      'hasChemicalControl': disease.hasChemicalControl,
      'isDemo': disease.isDemo,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static Disease? fromFirestore(
    Map<String, dynamic>? raw, {
    String? documentId,
  }) {
    if (raw == null) return null;
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final normalized = Map<String, dynamic>.from(raw);
      final rawId = (normalized['id'] as String?) ?? documentId;
      if (rawId == null || rawId.trim().isEmpty) return null;
      if (documentId != null && rawId.trim() != documentId) return null;
      normalized['id'] = rawId.trim();

      return Disease.fromJson(normalized, requireDemoSeed: false);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt Disease ($documentId): $e');
      }
      return null;
    }
  }
}
