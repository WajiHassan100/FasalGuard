import 'package:flutter/foundation.dart';

/// Outcome codes for cart mutations without throwing on expected rule limits.
enum CartActionStatus {
  added,
  updated,
  removed,
  restored,
  maxReached,
  outOfStock,
  productUnavailable,
  invalidQuantity,
}

/// Typed result returned by cart operations so callers can show localized UI feedback.
@immutable
class CartActionResult {
  const CartActionResult({
    required this.status,
    required this.productId,
    this.quantity = 0,
    this.cappedAtMax = false,
  });

  final CartActionStatus status;
  final String productId;
  final int quantity;
  final bool cappedAtMax;

  bool get isSuccess =>
      status == CartActionStatus.added ||
      status == CartActionStatus.updated ||
      status == CartActionStatus.removed ||
      status == CartActionStatus.restored ||
      (status == CartActionStatus.maxReached && cappedAtMax);
}
