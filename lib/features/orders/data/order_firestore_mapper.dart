import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/order.dart';

/// Defensive Firestore mapper for [Order] records (delivery address stays owner-scoped).
abstract final class OrderFirestoreMapper {
  OrderFirestoreMapper._();

  static Map<String, dynamic> toFirestore(Order order) {
    return <String, dynamic>{
      'id': order.id,
      'placedAt': Timestamp.fromDate(order.placedAt.toUtc()),
      'items': order.items
          .take(50)
          .map((item) => item.toJson())
          .toList(growable: false),
      'subtotal': order.subtotal,
      'deliveryFee': order.deliveryFee,
      'total': order.total,
      'paymentMethod': order.paymentMethod.id,
      'paymentStatus': order.paymentStatus.id,
      if (order.paymentAdminNote != null &&
          order.paymentAdminNote!.trim().isNotEmpty)
        'paymentAdminNote': FirestoreSyncHelper.boundedString(
          order.paymentAdminNote!.trim(),
          200,
        ),
      if (order.paymentReviewedAt != null)
        'paymentReviewedAt':
            Timestamp.fromDate(order.paymentReviewedAt!.toUtc()),
      'deliveryAddress': FirestoreSyncHelper.boundedString(
        order.deliveryAddress,
        300,
      ),
      'city': FirestoreSyncHelper.boundedString(order.city, 80),
      'contactPhoneMasked': FirestoreSyncHelper.boundedString(
        order.contactPhoneMasked,
        40,
      ),
      'isDemo': order.isDemo,
      'manualAdvanceSteps': order.manualAdvanceSteps,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static Order? fromFirestore(
    Map<String, dynamic> raw, {
    String? documentId,
  }) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final id = (raw['id'] as String?) ?? documentId;
      final placedAt = FirestoreSyncHelper.parseDateTime(raw['placedAt']);
      final itemsRaw = raw['items'];
      final subtotal = raw['subtotal'];
      final deliveryFee = raw['deliveryFee'];
      final total = raw['total'];
      final deliveryAddress = raw['deliveryAddress'];
      final city = raw['city'];

      if (id == null ||
          id.trim().isEmpty ||
          placedAt == null ||
          itemsRaw is! List ||
          itemsRaw.isEmpty ||
          subtotal is! num ||
          deliveryFee is! num ||
          total is! num ||
          deliveryAddress is! String ||
          deliveryAddress.trim().isEmpty ||
          city is! String ||
          city.trim().isEmpty) {
        return null;
      }

      final reviewedAt = FirestoreSyncHelper.parseDateTime(
        raw['paymentReviewedAt'],
      );
      final normalized = <String, dynamic>{
        ...raw,
        'id': id.trim(),
        'placedAt': placedAt.toUtc().toIso8601String(),
        if (reviewedAt != null)
          'paymentReviewedAt': reviewedAt.toUtc().toIso8601String(),
      };
      final order = Order.fromJson(normalized);
      return order.id.isEmpty || order.items.isEmpty ? null : order;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt Order: $e');
      }
      return null;
    }
  }
}
