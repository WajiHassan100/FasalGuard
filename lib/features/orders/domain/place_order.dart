import '../../../core/services/mock_latency.dart';
import '../../cart/domain/cart_item.dart';
import '../../cart/domain/cart_totals.dart';
import '../../store/domain/product.dart';
import '../../store/domain/product_repository.dart';
import '../../store/domain/store_rules.dart';
import 'order.dart';

/// Typed validation and execution error reasons when placing a demo order.
enum PlaceOrderErrorReason {
  emptyCart,
  unavailableItems,
  outOfStockItems,
  invalidAddress,
  missingProfile,
}

/// Typed exception raised by [PlaceOrderUseCase] on validation or stock errors.
class PlaceOrderFailure implements Exception {
  const PlaceOrderFailure(this.reason, [this.message]);

  final PlaceOrderErrorReason reason;
  final String? message;

  @override
  String toString() =>
      'PlaceOrderFailure(${reason.name}${message == null ? '' : ': $message'})';
}

/// Creates a Cash-on-Delivery demo [Order] from the current cart snapshot.
class PlaceOrderUseCase {
  PlaceOrderUseCase({
    required this.productRepository,
    required this.saveOrder,
    required this.saveLastAddress,
    required this.clearCart,
    DateTime Function()? now,
    this.latencyOverride,
  }) : _now = now ?? DateTime.now;

  final ProductRepository productRepository;
  final Future<void> Function(Order order) saveOrder;
  final Future<void> Function(String address) saveLastAddress;
  final Future<void> Function() clearCart;
  final DateTime Function() _now;
  final Duration? latencyOverride;

  Future<Order> execute({
    required List<CartItem> cartItems,
    required String deliveryAddress,
    required String city,
    required String phoneE164,
    PaymentMethod paymentMethod = PaymentMethod.cashOnDelivery,
  }) async {
    if (cartItems.isEmpty) {
      throw const PlaceOrderFailure(PlaceOrderErrorReason.emptyCart);
    }

    final trimmedAddress = deliveryAddress.trim();
    if (trimmedAddress.length < StoreRules.minAddressLength) {
      throw const PlaceOrderFailure(PlaceOrderErrorReason.invalidAddress);
    }

    final trimmedCity = city.trim();
    if (trimmedCity.isEmpty) {
      throw const PlaceOrderFailure(PlaceOrderErrorReason.missingProfile);
    }

    final catalog = await productRepository.getAll();
    final catalogById = <String, Product>{
      for (final product in catalog) product.id: product,
    };

    final totals = CartTotals.compute(cartItems, catalogById);
    if (totals.hasUnavailableItems) {
      throw const PlaceOrderFailure(PlaceOrderErrorReason.unavailableItems);
    }
    if (totals.hasOutOfStockItems) {
      throw const PlaceOrderFailure(PlaceOrderErrorReason.outOfStockItems);
    }

    await MockLatency.simulate(
      minMs: 750,
      maxMs: 900,
      overrideDuration: latencyOverride,
    );

    final snapshots = totals.lines.map((line) {
      final product = line.product!;
      return OrderLineSnapshot(
        productId: product.id,
        names: product.names,
        unitPricePkr: product.pricePkr,
        quantity: line.item.quantity,
        source: line.item.source,
        iconKey: product.iconKey,
      );
    }).toList(growable: false);

    final order = Order(
      id: generateOrderId(),
      placedAt: _now(),
      items: List<OrderLineSnapshot>.unmodifiable(snapshots),
      subtotal: totals.subtotal,
      deliveryFee: totals.deliveryFee,
      total: totals.total,
      paymentMethod: paymentMethod,
      paymentStatus: paymentMethod.requiresManualVerification
          ? PaymentVerificationStatus.pendingVerification
          : PaymentVerificationStatus.notRequired,
      deliveryAddress: trimmedAddress,
      city: trimmedCity,
      contactPhoneMasked: maskPakistaniPhone(phoneE164),
      isDemo: true,
      manualAdvanceSteps: 0,
    );

    await saveOrder(order);
    await saveLastAddress(trimmedAddress);
    await clearCart();

    return order;
  }
}
