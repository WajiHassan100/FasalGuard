import 'cart_action_result.dart';
import 'cart_item.dart';

typedef AddCartItemCallback = Future<CartActionResult> Function(
  String productId, {
  int quantity,
  CartItemSource source,
  String? agentReason,
  String? diseaseId,
});

/// Facade used by the Crop Doctor / Agent workflow (M7/M8) to queue
/// recommended agri-inputs into the farmer's cart for explicit review.
class CartService {
  const CartService(this._addToCart);

  final AddCartItemCallback _addToCart;

  /// Adds an agent-recommended product to the cart with provenance metadata.
  Future<CartActionResult> addRecommendedForApproval(
    String productId,
    int quantity,
    String reason,
    String? diseaseId,
  ) {
    return _addToCart(
      productId,
      quantity: quantity,
      source: CartItemSource.agent,
      agentReason: reason,
      diseaseId: diseaseId,
    );
  }
}
