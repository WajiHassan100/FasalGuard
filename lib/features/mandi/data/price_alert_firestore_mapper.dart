import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/price_alert.dart';

/// Defensive Firestore mapper for [PriceAlert] records.
abstract final class PriceAlertFirestoreMapper {
  PriceAlertFirestoreMapper._();

  static Map<String, dynamic> toFirestore(PriceAlert alert) {
    return <String, dynamic>{
      'id': alert.id,
      'cropId': alert.cropId,
      'cityId': alert.cityId,
      'targetPrice': alert.targetPrice,
      'createdAt': Timestamp.fromDate(alert.createdAt.toUtc()),
      'status': alert.status.name,
      if (alert.triggeredAt != null)
        'triggeredAt': Timestamp.fromDate(alert.triggeredAt!.toUtc()),
      if (alert.triggeredPrice != null) 'triggeredPrice': alert.triggeredPrice,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static PriceAlert? fromFirestore(
    Map<String, dynamic> raw, {
    String? documentId,
  }) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final id = (raw['id'] as String?) ?? documentId;
      final createdAt = FirestoreSyncHelper.parseDateTime(raw['createdAt']);
      final triggeredAt = FirestoreSyncHelper.parseDateTime(raw['triggeredAt']);
      final targetPrice = raw['targetPrice'];
      if (id == null ||
          id.trim().isEmpty ||
          createdAt == null ||
          targetPrice is! num ||
          targetPrice <= 0) {
        return null;
      }

      final normalized = <String, dynamic>{
        ...raw,
        'id': id.trim(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (triggeredAt != null)
          'triggeredAt': triggeredAt.toUtc().toIso8601String(),
      };
      return PriceAlert.fromJson(normalized);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt PriceAlert: $e');
      }
      return null;
    }
  }
}
