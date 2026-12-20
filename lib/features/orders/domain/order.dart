import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/data/localized_text.dart';
import '../../cart/domain/cart_item.dart';

/// Lifecycle steps for a simulated Cash-on-Delivery order.
enum OrderStatus {
  placed('placed'),
  packed('packed'),
  outForDelivery('outForDelivery'),
  delivered('delivered');

  const OrderStatus(this.id);

  final String id;

  static OrderStatus fromId(String? raw) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    return OrderStatus.placed;
  }
}

/// Supported payment methods across checkout and order tracking.
enum PaymentMethod {
  cashOnDelivery('cashOnDelivery'),
  jazzCash('jazzcash'),
  easyPaisa('easypaisa');

  const PaymentMethod(this.id);

  final String id;

  bool get requiresManualVerification => this != PaymentMethod.cashOnDelivery;

  static PaymentMethod fromId(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in values) {
      if (value.id.toLowerCase() == normalized) return value;
    }
    return PaymentMethod.cashOnDelivery;
  }
}

/// Verification state for manual mobile-wallet transfers before dispatch.
enum PaymentVerificationStatus {
  notRequired('notRequired'),
  pendingVerification('pendingVerification'),
  approved('approved'),
  rejected('rejected');

  const PaymentVerificationStatus(this.id);

  final String id;

  static PaymentVerificationStatus fromId(
    String? raw, {
    required PaymentMethod method,
  }) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    return method.requiresManualVerification
        ? PaymentVerificationStatus.pendingVerification
        : PaymentVerificationStatus.notRequired;
  }
}

/// Immutable snapshot of a purchased line item at order placement time.
@immutable
class OrderLineSnapshot {
  const OrderLineSnapshot({
    required this.productId,
    required this.names,
    required this.unitPricePkr,
    required this.quantity,
    required this.source,
    this.iconKey = 'pesticide',
  });

  factory OrderLineSnapshot.fromJson(Map<String, dynamic> json) {
    return OrderLineSnapshot(
      productId: (json['productId'] as String? ?? '').trim(),
      names: LocalizedText.fromJson(
        json['names'],
        entity: 'orderLine',
        id: json['productId'] as String?,
        fieldName: 'names',
      ),
      unitPricePkr: (json['unitPricePkr'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      source: CartItemSource.fromId(json['source'] as String?),
      iconKey: (json['iconKey'] as String? ?? 'pesticide').trim(),
    );
  }

  final String productId;
  final LocalizedText names;
  final int unitPricePkr;
  final int quantity;
  final CartItemSource source;
  final String iconKey;

  int get lineTotalPkr => unitPricePkr * quantity;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'productId': productId,
      'names': names.toJson(),
      'unitPricePkr': unitPricePkr,
      'quantity': quantity,
      'source': source.id,
      'iconKey': iconKey,
    };
  }
}

/// Persisted order with price snapshot, payment status, and tracking timeline.
@immutable
class Order {
  Order({
    required this.id,
    required this.placedAt,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.paymentMethod = PaymentMethod.cashOnDelivery,
    PaymentVerificationStatus? paymentStatus,
    this.paymentAdminNote,
    this.paymentReviewedAt,
    required this.deliveryAddress,
    required this.city,
    required this.contactPhoneMasked,
    this.isDemo = true,
    this.manualAdvanceSteps = 0,
  }) : paymentStatus = paymentStatus ??
            (paymentMethod.requiresManualVerification
                ? PaymentVerificationStatus.pendingVerification
                : PaymentVerificationStatus.notRequired);

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? const <dynamic>[];
    final items = <OrderLineSnapshot>[];
    for (final entry in rawItems) {
      if (entry is Map<String, dynamic>) {
        items.add(OrderLineSnapshot.fromJson(entry));
      }
    }
    final placedAtRaw = json['placedAt'] as String?;
    final reviewedAtRaw = json['paymentReviewedAt'] as String?;
    final method = PaymentMethod.fromId(json['paymentMethod'] as String?);
    final rawNote = (json['paymentAdminNote'] as String?)?.trim();

    return Order(
      id: (json['id'] as String? ?? '').trim(),
      placedAt: (placedAtRaw != null ? DateTime.tryParse(placedAtRaw) : null) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      items: List<OrderLineSnapshot>.unmodifiable(items),
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      paymentMethod: method,
      paymentStatus: PaymentVerificationStatus.fromId(
        json['paymentStatus'] as String?,
        method: method,
      ),
      paymentAdminNote:
          (rawNote != null && rawNote.isNotEmpty) ? rawNote : null,
      paymentReviewedAt:
          reviewedAtRaw == null ? null : DateTime.tryParse(reviewedAtRaw),
      deliveryAddress: (json['deliveryAddress'] as String? ?? '').trim(),
      city: (json['city'] as String? ?? '').trim(),
      contactPhoneMasked: (json['contactPhoneMasked'] as String? ?? '').trim(),
      isDemo: json['isDemo'] as bool? ?? true,
      manualAdvanceSteps: (json['manualAdvanceSteps'] as num?)?.toInt() ?? 0,
    );
  }

  static const Duration packedAfter = Duration(minutes: 2);
  static const Duration outForDeliveryAfter = Duration(minutes: 5);
  static const Duration deliveredAfter = Duration(minutes: 10);

  final String id;
  final DateTime placedAt;
  final List<OrderLineSnapshot> items;
  final int subtotal;
  final int deliveryFee;
  final int total;
  final PaymentMethod paymentMethod;
  final PaymentVerificationStatus paymentStatus;
  final String? paymentAdminNote;
  final DateTime? paymentReviewedAt;
  final String deliveryAddress;
  final String city;
  final String contactPhoneMasked;
  final bool isDemo;
  final int manualAdvanceSteps;

  int get totalItemCount {
    var count = 0;
    for (final item in items) {
      count += item.quantity;
    }
    return count;
  }

  Order copyWith({
    PaymentVerificationStatus? paymentStatus,
    String? paymentAdminNote,
    bool clearAdminNote = false,
    DateTime? paymentReviewedAt,
    int? manualAdvanceSteps,
  }) {
    return Order(
      id: id,
      placedAt: placedAt,
      items: items,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentAdminNote:
          clearAdminNote ? null : (paymentAdminNote ?? this.paymentAdminNote),
      paymentReviewedAt: paymentReviewedAt ?? this.paymentReviewedAt,
      deliveryAddress: deliveryAddress,
      city: city,
      contactPhoneMasked: contactPhoneMasked,
      isDemo: isDemo,
      manualAdvanceSteps: manualAdvanceSteps ?? this.manualAdvanceSteps,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'placedAt': placedAt.toIso8601String(),
      'items': items.map((e) => e.toJson()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': total,
      'paymentMethod': paymentMethod.id,
      'paymentStatus': paymentStatus.id,
      if (paymentAdminNote != null && paymentAdminNote!.trim().isNotEmpty)
        'paymentAdminNote': paymentAdminNote!.trim(),
      if (paymentReviewedAt != null)
        'paymentReviewedAt': paymentReviewedAt!.toIso8601String(),
      'deliveryAddress': deliveryAddress,
      'city': city,
      'contactPhoneMasked': contactPhoneMasked,
      'isDemo': isDemo,
      'manualAdvanceSteps': manualAdvanceSteps,
    };
  }
}

/// Derives tracking status from [order.placedAt] (or [order.paymentReviewedAt]
/// once manual payment is approved), [now], and [order.manualAdvanceSteps].
OrderStatus deriveOrderStatus(Order order, DateTime now) {
  if (order.paymentMethod.requiresManualVerification &&
      order.paymentStatus != PaymentVerificationStatus.approved) {
    return OrderStatus.placed;
  }

  final anchor = order.paymentMethod.requiresManualVerification
      ? (order.paymentReviewedAt ?? order.placedAt)
      : order.placedAt;
  final elapsed =
      now.isBefore(anchor) ? Duration.zero : now.difference(anchor);

  final timeIndex = switch (elapsed) {
    final d when d >= Order.deliveredAfter => 3,
    final d when d >= Order.outForDeliveryAfter => 2,
    final d when d >= Order.packedAfter => 1,
    _ => 0,
  };

  final combinedIndex =
      (timeIndex + order.manualAdvanceSteps).clamp(0, OrderStatus.values.length - 1);
  return OrderStatus.values[combinedIndex];
}

/// Returns the natural elapsed timestamp for [step] when reached by time alone,
/// or null if the step has not yet occurred naturally (either upcoming or skipped).
DateTime? naturalOrderStepTime(Order order, OrderStatus step, DateTime now) {
  if (order.paymentMethod.requiresManualVerification &&
      order.paymentStatus != PaymentVerificationStatus.approved &&
      step != OrderStatus.placed) {
    return null;
  }

  final anchor = (order.paymentMethod.requiresManualVerification &&
          step != OrderStatus.placed)
      ? (order.paymentReviewedAt ?? order.placedAt)
      : order.placedAt;
  final requiredOffset = switch (step) {
    OrderStatus.placed => Duration.zero,
    OrderStatus.packed => Order.packedAfter,
    OrderStatus.outForDelivery => Order.outForDeliveryAfter,
    OrderStatus.delivered => Order.deliveredAfter,
  };
  final reachedAt = anchor.add(requiredOffset);
  return now.isBefore(reachedAt) ? null : reachedAt;
}

/// Masks a Pakistani phone number so full digits are never stored or displayed.
String maskPakistaniPhone(String rawPhone) {
  final trimmed = rawPhone.trim();
  if (trimmed.isEmpty) return '';

  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 4) return '';

  final lastTwo = digits.substring(digits.length - 2);
  if (digits.startsWith('923') && digits.length >= 12) {
    return '+92 3** *** **$lastTwo';
  }
  if (digits.startsWith('03') && digits.length >= 11) {
    return '+92 3** *** **$lastTwo';
  }
  if (digits.startsWith('3') && digits.length >= 10) {
    return '+92 3** *** **$lastTwo';
  }
  return '*** *** **$lastTwo';
}

/// Generates a local demo order identifier in the format `FG-XXXXXX`.
String generateOrderId({Random? random}) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = random ?? Random();
  final buffer = StringBuffer('FG-');
  for (var i = 0; i < 6; i++) {
    buffer.write(alphabet[rng.nextInt(alphabet.length)]);
  }
  return buffer.toString();
}
