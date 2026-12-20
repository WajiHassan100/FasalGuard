import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import 'order.dart';

/// Root Firestore record allowing admins to review and approve manual
/// JazzCash and EasyPaisa order payments without cross-user collectionGroup indexes.
@immutable
class PaymentVerificationRecord {
  const PaymentVerificationRecord({
    required this.orderId,
    required this.userUid,
    required this.paymentMethod,
    required this.total,
    required this.subtotal,
    required this.deliveryFee,
    required this.city,
    required this.itemCount,
    required this.contactPhoneMasked,
    required this.paymentStatus,
    required this.orderStatusSteps,
    required this.placedAt,
    required this.updatedAt,
    this.adminNote,
  });

  factory PaymentVerificationRecord.fromOrder({
    required Order order,
    required String userUid,
    DateTime? updatedAt,
  }) {
    return PaymentVerificationRecord(
      orderId: order.id,
      userUid: userUid,
      paymentMethod: order.paymentMethod,
      total: order.total,
      subtotal: order.subtotal,
      deliveryFee: order.deliveryFee,
      city: order.city,
      itemCount: order.totalItemCount,
      contactPhoneMasked: order.contactPhoneMasked,
      paymentStatus: order.paymentStatus,
      orderStatusSteps: order.manualAdvanceSteps,
      placedAt: order.placedAt,
      updatedAt: updatedAt ?? order.paymentReviewedAt ?? order.placedAt,
      adminNote: order.paymentAdminNote,
    );
  }

  final String orderId;
  final String userUid;
  final PaymentMethod paymentMethod;
  final int total;
  final int subtotal;
  final int deliveryFee;
  final String city;
  final int itemCount;
  final String contactPhoneMasked;
  final PaymentVerificationStatus paymentStatus;
  final int orderStatusSteps;
  final DateTime placedAt;
  final DateTime updatedAt;
  final String? adminNote;

  Map<String, dynamic> toFirestore() {
    final trimmedNote = adminNote?.trim();
    return <String, dynamic>{
      'orderId': orderId,
      'userUid': userUid,
      'paymentMethod': paymentMethod.id,
      'total': total,
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'city': FirestoreSyncHelper.boundedString(city, 80),
      'itemCount': itemCount,
      'contactPhoneMasked':
          FirestoreSyncHelper.boundedString(contactPhoneMasked, 40),
      'paymentStatus': paymentStatus.id,
      'orderStatusSteps': orderStatusSteps,
      if (trimmedNote != null && trimmedNote.isNotEmpty)
        'adminNote': FirestoreSyncHelper.boundedString(trimmedNote, 200),
      'placedAt': Timestamp.fromDate(placedAt.toUtc()),
      'updatedAt': Timestamp.fromDate(updatedAt.toUtc()),
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static PaymentVerificationRecord? fromFirestore(
    Map<String, dynamic> raw, {
    String? documentId,
  }) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final orderId = ((raw['orderId'] as String?) ?? documentId ?? '').trim();
      final userUid = (raw['userUid'] as String? ?? '').trim();
      final method = PaymentMethod.fromId(raw['paymentMethod'] as String?);
      final total = raw['total'];
      final subtotal = raw['subtotal'];
      final deliveryFee = raw['deliveryFee'];
      final city = raw['city'];
      final itemCount = raw['itemCount'];
      final placedAt = FirestoreSyncHelper.parseDateTime(raw['placedAt']);
      final updatedAt = FirestoreSyncHelper.parseDateTime(raw['updatedAt']);

      if (orderId.isEmpty ||
          userUid.isEmpty ||
          !method.requiresManualVerification ||
          total is! num ||
          subtotal is! num ||
          deliveryFee is! num ||
          city is! String ||
          city.trim().isEmpty ||
          itemCount is! num ||
          placedAt == null) {
        return null;
      }

      final note = (raw['adminNote'] as String?)?.trim();
      return PaymentVerificationRecord(
        orderId: orderId,
        userUid: userUid,
        paymentMethod: method,
        total: total.toInt(),
        subtotal: subtotal.toInt(),
        deliveryFee: deliveryFee.toInt(),
        city: city.trim(),
        itemCount: itemCount.toInt(),
        contactPhoneMasked: (raw['contactPhoneMasked'] as String? ?? '').trim(),
        paymentStatus: PaymentVerificationStatus.fromId(
          raw['paymentStatus'] as String?,
          method: method,
        ),
        orderStatusSteps: (raw['orderStatusSteps'] as num?)?.toInt() ?? 0,
        placedAt: placedAt,
        updatedAt: updatedAt ?? placedAt,
        adminNote: (note != null && note.isNotEmpty) ? note : null,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt PaymentVerification: $e');
      }
      return null;
    }
  }
}
