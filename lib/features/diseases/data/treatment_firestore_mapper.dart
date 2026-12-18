import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/treatment.dart';

/// Defensive Firestore mapper for `catalog_treatments/{diseaseId}`.
abstract final class TreatmentFirestoreMapper {
  TreatmentFirestoreMapper._();

  static Map<String, dynamic> toFirestore(
    Treatment treatment, {
    bool serverTimestampVerifiedAt = false,
  }) {
    final Object? verifiedAtValue;
    if (treatment.verified) {
      if (serverTimestampVerifiedAt) {
        verifiedAtValue = FieldValue.serverTimestamp();
      } else if (treatment.verifiedAt != null) {
        verifiedAtValue = Timestamp.fromDate(treatment.verifiedAt!.toUtc());
      } else {
        verifiedAtValue = null;
      }
    } else {
      verifiedAtValue = null;
    }

    return <String, dynamic>{
      'id': treatment.id,
      'diseaseId': treatment.diseaseId,
      'medicineProductIds': treatment.medicineProductIds,
      if (treatment.activeIngredient != null &&
          treatment.activeIngredient!.trim().isNotEmpty)
        'activeIngredient': FirestoreSyncHelper.boundedString(
          treatment.activeIngredient!,
          200,
        ),
      if (treatment.dosagePerAcre != null)
        'dosagePerAcre': treatment.dosagePerAcre!.toJson(),
      if (treatment.waterPerAcreLitres != null)
        'waterPerAcreLitres': treatment.waterPerAcreLitres,
      if (treatment.applicationIntervalDays != null)
        'applicationIntervalDays': treatment.applicationIntervalDays,
      'maxApplications': treatment.maxApplications,
      'preHarvestIntervalDays': treatment.preHarvestIntervalDays,
      'bestSprayConditions': treatment.bestSprayConditions.toJson(),
      'safetyNotes': treatment.safetyNotes.toJson(),
      'culturalAdvice': treatment.culturalAdvice.toJson(),
      'verified': treatment.verified,
      if (treatment.verified &&
          treatment.verifiedBy != null &&
          treatment.verifiedBy!.trim().isNotEmpty)
        'verifiedBy': FirestoreSyncHelper.boundedString(
          treatment.verifiedBy!,
          120,
        ),
      'verifiedAt': ?verifiedAtValue,
      'sourceNote': FirestoreSyncHelper.boundedString(treatment.sourceNote, 300),
      'isDemo': treatment.isDemo,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static Treatment? fromFirestore(
    Map<String, dynamic>? raw, {
    String? documentId,
  }) {
    if (raw == null) return null;
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final normalized = Map<String, dynamic>.from(raw);
      final rawDiseaseId = (normalized['diseaseId'] as String?) ?? documentId;
      if (rawDiseaseId == null || rawDiseaseId.trim().isEmpty) return null;
      if (documentId != null && rawDiseaseId.trim() != documentId) return null;
      normalized['diseaseId'] = rawDiseaseId.trim();

      final parsedVerifiedAt =
          FirestoreSyncHelper.parseDateTime(normalized['verifiedAt']);
      if (parsedVerifiedAt != null) {
        normalized['verifiedAt'] = parsedVerifiedAt;
      }

      return Treatment.fromJson(normalized, requireDemoSeed: false);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt Treatment ($documentId): $e');
      }
      return null;
    }
  }
}
