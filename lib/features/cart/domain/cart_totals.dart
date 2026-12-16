import 'package:flutter/foundation.dart';

import '../../store/domain/product.dart';
import '../../store/domain/store_rules.dart';
import 'cart_item.dart';

/// A cart entry resolved against the current product catalog.
@immutable
class CartLineItem {
  const CartLineItem({
    required this.item,
    required this.product,
  });

  final CartItem item;

  /// Null when [item.productId] is no longer present in the catalog.
  final Product? product;

  bool get isAvailable => product != null;
  bool get isInStock => product?.inStock ?? false;

  /// Live unit price from the catalog; null when unavailable.
  int? get unitPricePkr => product?.pricePkr;

  /// Live line total from the catalog; null when unavailable.
  int? get lineTotalPkr =>
      product == null ? null : product!.pricePkr * item.quantity;
}

/// Aggregated cart breakdown computed strictly from live catalog prices.
@immutable
class CartTotals {
  const CartTotals({
    required this.lines,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.itemCount,
    required this.freeDeliveryRemaining,
  });

  const CartTotals.empty()
      : lines = const <CartLineItem>[],
        subtotal = 0,
        deliveryFee = 0,
        total = 0,
        itemCount = 0,
        freeDeliveryRemaining = 0;

  /// Computes totals from [items] and a catalog lookup map.
  ///
  /// Missing products are preserved as unavailable lines with zero invented price.
  factory CartTotals.compute(
    List<CartItem> items,
    Map<String, Product> catalogById,
  ) {
    if (items.isEmpty) return const CartTotals.empty();

    final resolvedLines = <CartLineItem>[];
    var subtotal = 0;
    var itemCount = 0;

    for (final item in items) {
      final product = catalogById[item.productId];
      final line = CartLineItem(item: item, product: product);
      resolvedLines.add(line);
      itemCount += item.quantity;
      if (line.lineTotalPkr != null) {
        subtotal += line.lineTotalPkr!;
      }
    }

    final deliveryFee = StoreRules.deliveryFeeForSubtotal(subtotal);
    final freeRemaining = StoreRules.freeDeliveryRemainingFor(subtotal);

    return CartTotals(
      lines: List<CartLineItem>.unmodifiable(resolvedLines),
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: subtotal + deliveryFee,
      itemCount: itemCount,
      freeDeliveryRemaining: freeRemaining,
    );
  }

  final List<CartLineItem> lines;
  final int subtotal;
  final int deliveryFee;
  final int total;
  final int itemCount;
  final int freeDeliveryRemaining;

  bool get isEmpty => lines.isEmpty;
  bool get hasUnavailableItems => lines.any((line) => !line.isAvailable);
  bool get hasOutOfStockItems =>
      lines.any((line) => line.isAvailable && !line.isInStock);
  bool get qualifiesForFreeDelivery => subtotal > 0 && deliveryFee == 0;
}
