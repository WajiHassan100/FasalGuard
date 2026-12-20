import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import 'order.dart';

/// Distinguishes store order transfers from Pro subscription upgrades in the
/// unified `payment_verifications` admin approval queue.
enum PaymentRequestType {
  order('order'),
  proPlan('proPlan');

  const PaymentRequestType(this.id);

  final String id;

  static PaymentRequestType fromId(String? raw) {
    final normalized = raw?.trim();
    for (final value in values) {
      if (value.id == normalized) return value;
    }
    return PaymentRequestType.order;
  }
}

/// Root Firestore record allowing admins to review and approve manual
/// JazzCash and EasyPaisa payments (both store orders and Pro subscriptions).
@immutable
class PaymentVerificationRecord {
  const PaymentVerificationRecord({
    required this.orderId,
    required this.userUid,
    this.requestType = PaymentRequestType.order,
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
      requestType: PaymentRequestType.order,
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

  factory PaymentVerificationRecord.forProPlan({
    required String requestId,
    required String userUid,
    required PaymentMethod paymentMethod,
    required int amountPkr,
    required String city,
    required DateTime createdAt,
    PaymentVerificationStatus status =
        PaymentVerificationStatus.pendingVerification,
    String? adminNote,
  }) {
    final trimmedCity = city.trim().isEmpty ? 'pakistan' : city.trim();
    return PaymentVerificationRecord(
      orderId: requestId,
      userUid: userUid,
      requestType: PaymentRequestType.proPlan,
      paymentMethod: paymentMethod,
      total: amountPkr,
      subtotal: amountPkr,
      deliveryFee: 0,
      city: trimmedCity,
      itemCount: 1,
      contactPhoneMasked: '',
      paymentStatus: status,
      orderStatusSteps: 0,
      placedAt: createdAt,
      updatedAt: createdAt,
      adminNote: adminNote,
    );
  }

  factory PaymentVerificationRecord.fromJson(Map<String, dynamic> json) {
    final method = PaymentMethod.fromId(json['paymentMethod'] as String?);
    final placedAtRaw = json['placedAt'] as String?;
    final updatedAtRaw = json['updatedAt'] as String?;
    final placedAt =
        (placedAtRaw != null ? DateTime.tryParse(placedAtRaw) : null) ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final updatedAt =
        (updatedAtRaw != null ? DateTime.tryParse(updatedAtRaw) : null) ??
            placedAt;
    final note = (json['adminNote'] as String?)?.trim();
    return PaymentVerificationRecord(
      orderId: (json['orderId'] as String? ?? '').trim(),
      userUid: (json['userUid'] as String? ?? '').trim(),
      requestType: PaymentRequestType.fromId(json['requestType'] as String?),
      paymentMethod: method,
      total: (json['total'] as num?)?.toInt() ?? 0,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
      city: (json['city'] as String? ?? '').trim(),
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 1,
      contactPhoneMasked: (json['contactPhoneMasked'] as String? ?? '').trim(),
      paymentStatus: PaymentVerificationStatus.fromId(
        json['paymentStatus'] as String?,
        method: method,
      ),
      orderStatusSteps: (json['orderStatusSteps'] as num?)?.toInt() ?? 0,
      placedAt: placedAt,
      updatedAt: updatedAt,
      adminNote: (note != null && note.isNotEmpty) ? note : null,
    );
  }

  final String orderId;
  final String userUid;
  final PaymentRequestType requestType;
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

  bool get isProPlan => requestType == PaymentRequestType.proPlan;

  PaymentVerificationRecord copyWith({
    PaymentVerificationStatus? paymentStatus,
    String? adminNote,
    bool clearAdminNote = false,
    int? orderStatusSteps,
    DateTime? updatedAt,
  }) {
    return PaymentVerificationRecord(
      orderId: orderId,
      userUid: userUid,
      requestType: requestType,
      paymentMethod: paymentMethod,
      total: total,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      city: city,
      itemCount: itemCount,
      contactPhoneMasked: contactPhoneMasked,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      orderStatusSteps: orderStatusSteps ?? this.orderStatusSteps,
      placedAt: placedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      adminNote: clearAdminNote ? null : (adminNote ?? this.adminNote),
    );
  }

  Map<String, dynamic> toJson() {
    final trimmedNote = adminNote?.trim();
    return <String, dynamic>{
      'orderId': orderId,
      'userUid': userUid,
      'requestType': requestType.id,
      'paymentMethod': paymentMethod.id,
      'total': total,
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'city': city,
      'itemCount': itemCount,
      'contactPhoneMasked': contactPhoneMasked,
      'paymentStatus': paymentStatus.id,
      'orderStatusSteps': orderStatusSteps,
      if (trimmedNote != null && trimmedNote.isNotEmpty)
        'adminNote': trimmedNote,
      'placedAt': placedAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toFirestore() {
    final trimmedNote = adminNote?.trim();
    return <String, dynamic>{
      'orderId': orderId,
      'userUid': userUid,
      'requestType': requestType.id,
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
        requestType: PaymentRequestType.fromId(raw['requestType'] as String?),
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
