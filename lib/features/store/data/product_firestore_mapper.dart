import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/product.dart';

/// Defensive Firestore mapper for `catalog_products/{productId}`.
abstract final class ProductFirestoreMapper {
  ProductFirestoreMapper._();

  static Map<String, dynamic> toFirestore(Product product) {
    return <String, dynamic>{
      'id': product.id,
      'names': product.names.toJson(),
      'category': product.category.id,
      if (product.activeIngredient != null &&
          product.activeIngredient!.trim().isNotEmpty)
        'activeIngredient': FirestoreSyncHelper.boundedString(
          product.activeIngredient!,
          200,
        ),
      'packSize': product.packSize,
      'unit': FirestoreSyncHelper.boundedString(product.unit, 40),
      'pricePkr': product.pricePkr,
      'rating': product.rating,
      'reviewCount': product.reviewCount,
      'brandName': FirestoreSyncHelper.boundedString(product.brandName, 120),
      'sponsored': product.sponsored,
      if (product.partnerLabel != null)
        'partnerLabel': product.partnerLabel!.toJson(),
      'inStock': product.inStock,
      'deliveryDays': product.deliveryDays,
      'relatedDiseaseIds': product.relatedDiseaseIds,
      'relatedCropIds': product.relatedCropIds,
      'iconKey': FirestoreSyncHelper.boundedString(product.iconKey, 60),
      'isDemo': product.isDemo,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static Product? fromFirestore(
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

      return Product.fromJson(normalized, requireDemoSeed: false);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt Product ($documentId): $e');
      }
      return null;
    }
  }
}
