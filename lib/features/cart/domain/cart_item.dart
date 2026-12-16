import 'package:flutter/foundation.dart';

/// Origin of a cart line item.
enum CartItemSource {
  user('user'),
  agent('agent');

  const CartItemSource(this.id);

  final String id;

  static CartItemSource fromId(String? raw) {
    return switch (raw) {
      'agent' => CartItemSource.agent,
      _ => CartItemSource.user,
    };
  }
}

/// Line item persisted inside the local demo shopping cart.
///
/// Prices are never stored in cart state; totals always resolve live prices
/// from the product catalog.
@immutable
class CartItem {
  const CartItem({
    required this.productId,
    required this.quantity,
    required this.addedAt,
    this.source = CartItemSource.user,
    this.agentReason,
    this.diseaseId,
  });

  static const int minQuantity = 1;
  static const int maxQuantity = 10;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final productId = (json['productId'] as String? ?? '').trim();
    final rawQty = (json['quantity'] as num?)?.toInt() ?? 1;
    final quantity = rawQty.clamp(minQuantity, maxQuantity);
    final addedAtRaw = json['addedAt'] as String?;
    final addedAt =
        (addedAtRaw != null ? DateTime.tryParse(addedAtRaw) : null) ??
            DateTime.fromMillisecondsSinceEpoch(0);
    final source = CartItemSource.fromId(json['source'] as String?);
    final rawReason = json['agentReason'] as String?;
    final rawDiseaseId = json['diseaseId'] as String?;

    return CartItem(
      productId: productId,
      quantity: quantity,
      addedAt: addedAt,
      source: source,
      agentReason:
          rawReason != null && rawReason.trim().isNotEmpty ? rawReason.trim() : null,
      diseaseId: rawDiseaseId != null && rawDiseaseId.trim().isNotEmpty
          ? rawDiseaseId.trim()
          : null,
    );
  }

  final String productId;
  final int quantity;
  final DateTime addedAt;
  final CartItemSource source;
  final String? agentReason;
  final String? diseaseId;

  CartItem copyWith({
    String? productId,
    int? quantity,
    DateTime? addedAt,
    CartItemSource? source,
    String? agentReason,
    bool clearAgentReason = false,
    String? diseaseId,
    bool clearDiseaseId = false,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      addedAt: addedAt ?? this.addedAt,
      source: source ?? this.source,
      agentReason:
          clearAgentReason ? null : (agentReason ?? this.agentReason),
      diseaseId: clearDiseaseId ? null : (diseaseId ?? this.diseaseId),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'productId': productId,
      'quantity': quantity,
      'addedAt': addedAt.toIso8601String(),
      'source': source.id,
      if (agentReason != null) 'agentReason': agentReason,
      if (diseaseId != null) 'diseaseId': diseaseId,
    };
  }
}
