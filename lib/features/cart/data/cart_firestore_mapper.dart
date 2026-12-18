import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/cart_item.dart';

/// Defensive Firestore mapper for [CartItem] documents keyed by `productId`.
abstract final class CartFirestoreMapper {
  CartFirestoreMapper._();

  static Map<String, dynamic> toFirestore(CartItem item) {
    return <String, dynamic>{
      'productId': item.productId,
      'quantity': item.quantity,
      'addedAt': Timestamp.fromDate(item.addedAt.toUtc()),
      'source': item.source.id,
      if (item.agentReason != null)
        'agentReason': FirestoreSyncHelper.boundedString(item.agentReason!, 500),
      if (item.diseaseId != null) 'diseaseId': item.diseaseId,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static CartItem? fromFirestore(
    Map<String, dynamic> raw, {
    String? documentId,
  }) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final productId = (raw['productId'] as String?) ?? documentId;
      final rawQty = raw['quantity'];
      final addedAt = FirestoreSyncHelper.parseDateTime(raw['addedAt']);
      if (productId == null ||
          productId.trim().isEmpty ||
          rawQty is! num ||
          rawQty < CartItem.minQuantity ||
          rawQty > CartItem.maxQuantity ||
          addedAt == null) {
        return null;
      }

      final normalized = <String, dynamic>{
        ...raw,
        'productId': productId.trim(),
        'addedAt': addedAt.toUtc().toIso8601String(),
      };
      final item = CartItem.fromJson(normalized);
      return item.productId.isEmpty ? null : item;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt CartItem: $e');
      }
      return null;
    }
  }
}
