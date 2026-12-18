import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../store/domain/product.dart';
import '../data/cart_repository.dart';
import '../data/firestore_cart_repository.dart';
import '../domain/cart_action_result.dart';
import '../domain/cart_item.dart';
import '../domain/cart_service.dart';
import '../domain/cart_totals.dart';

/// Provides the active [CartRepository] implementation.
final cartRepositoryProvider = Provider<CartRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  if (firestore != null) {
    return FirestoreCartRepository(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
    );
  }
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesCartRepository(prefs);
});

class _RemovedCartEntry {
  const _RemovedCartEntry({required this.index, required this.item});

  final int index;
  final CartItem item;
}

/// Holds and mutates the farmer's persisted demo shopping cart.
class CartNotifier extends Notifier<List<CartItem>> {
  _RemovedCartEntry? _lastRemoved;
  int _mutationEpoch = 0;

  @override
  List<CartItem> build() {
    final repo = ref.watch(cartRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is FirestoreCartRepository) {
      if (uid != null && uid.isNotEmpty) {
        Future.microtask(reload);
      }
      return repo.loadItems();
    }
    return repo.loadItems();
  }

  Future<void> reload() async {
    final repo = ref.read(cartRepositoryProvider);
    final startEpoch = _mutationEpoch;
    if (repo is FirestoreCartRepository) {
      final loaded = await repo.hydrate();
      if (!ref.mounted || startEpoch != _mutationEpoch) return;
      state = loaded;
      return;
    }
    state = repo.loadItems();
  }

  Future<void> _commitCartState(List<CartItem> next) async {
    _mutationEpoch += 1;
    state = next;
    await ref.read(cartRepositoryProvider).saveItems(next);
  }

  /// Adds [quantity] units of [productId] to the cart after verifying availability.
  Future<CartActionResult> add(
    String productId, {
    int quantity = 1,
    CartItemSource source = CartItemSource.user,
    String? agentReason,
    String? diseaseId,
  }) async {
    if (quantity < CartItem.minQuantity) {
      return CartActionResult(
        status: CartActionStatus.invalidQuantity,
        productId: productId,
      );
    }

    try {
      final product = await ref.read(productRepositoryProvider).getById(productId);
      if (!product.inStock) {
        return CartActionResult(
          status: CartActionStatus.outOfStock,
          productId: productId,
        );
      }
    } on DataUnavailable {
      return CartActionResult(
        status: CartActionStatus.productUnavailable,
        productId: productId,
      );
    }

    final existingIndex = state.indexWhere((e) => e.productId == productId);
    final trimmedReason =
        agentReason != null && agentReason.trim().isNotEmpty ? agentReason.trim() : null;
    final trimmedDisease =
        diseaseId != null && diseaseId.trim().isNotEmpty ? diseaseId.trim() : null;

    if (existingIndex == -1) {
      final clampedQty = quantity.clamp(CartItem.minQuantity, CartItem.maxQuantity);
      final hitMax = quantity > CartItem.maxQuantity;
      final newItem = CartItem(
        productId: productId,
        quantity: clampedQty,
        addedAt: DateTime.now(),
        source: source,
        agentReason: source == CartItemSource.agent ? trimmedReason : null,
        diseaseId: source == CartItemSource.agent ? trimmedDisease : null,
      );
      final next = List<CartItem>.unmodifiable([...state, newItem]);
      await _commitCartState(next);
      return CartActionResult(
        status: hitMax ? CartActionStatus.maxReached : CartActionStatus.added,
        productId: productId,
        quantity: clampedQty,
        cappedAtMax: hitMax,
      );
    }

    final existing = state[existingIndex];
    if (existing.quantity >= CartItem.maxQuantity) {
      return CartActionResult(
        status: CartActionStatus.maxReached,
        productId: productId,
        quantity: existing.quantity,
      );
    }

    final desiredQty = existing.quantity + quantity;
    final clampedQty = desiredQty.clamp(CartItem.minQuantity, CartItem.maxQuantity);
    final hitMax = desiredQty > CartItem.maxQuantity;

    final updatedItem = existing.copyWith(
      quantity: clampedQty,
      source: source == CartItemSource.agent ? CartItemSource.agent : existing.source,
      agentReason: source == CartItemSource.agent ? trimmedReason : existing.agentReason,
      diseaseId: source == CartItemSource.agent ? trimmedDisease : existing.diseaseId,
    );

    final mutable = List<CartItem>.of(state);
    mutable[existingIndex] = updatedItem;
    final next = List<CartItem>.unmodifiable(mutable);
    await _commitCartState(next);

    return CartActionResult(
      status: hitMax ? CartActionStatus.maxReached : CartActionStatus.updated,
      productId: productId,
      quantity: clampedQty,
      cappedAtMax: hitMax,
    );
  }

  /// Sets an exact [quantity] for an existing line item; <= 0 removes it.
  Future<CartActionResult> setQuantity(String productId, int quantity) async {
    final existingIndex = state.indexWhere((e) => e.productId == productId);
    if (existingIndex == -1) {
      return CartActionResult(
        status: CartActionStatus.productUnavailable,
        productId: productId,
      );
    }

    if (quantity <= 0) {
      return remove(productId);
    }

    final existing = state[existingIndex];
    if (quantity > CartItem.maxQuantity) {
      return CartActionResult(
        status: CartActionStatus.maxReached,
        productId: productId,
        quantity: existing.quantity,
      );
    }

    if (quantity > existing.quantity) {
      try {
        final product = await ref.read(productRepositoryProvider).getById(productId);
        if (!product.inStock) {
          return CartActionResult(
            status: CartActionStatus.outOfStock,
            productId: productId,
            quantity: existing.quantity,
          );
        }
      } on DataUnavailable {
        return CartActionResult(
          status: CartActionStatus.productUnavailable,
          productId: productId,
          quantity: existing.quantity,
        );
      }
    }

    final mutable = List<CartItem>.of(state);
    mutable[existingIndex] = existing.copyWith(quantity: quantity);
    final next = List<CartItem>.unmodifiable(mutable);
    await _commitCartState(next);

    return CartActionResult(
      status: CartActionStatus.updated,
      productId: productId,
      quantity: quantity,
    );
  }

  /// Removes [productId] and records it for single-step undo.
  Future<CartActionResult> remove(String productId) async {
    final existingIndex = state.indexWhere((e) => e.productId == productId);
    if (existingIndex == -1) {
      return CartActionResult(
        status: CartActionStatus.productUnavailable,
        productId: productId,
      );
    }

    final removed = state[existingIndex];
    _lastRemoved = _RemovedCartEntry(index: existingIndex, item: removed);

    final mutable = List<CartItem>.of(state)..removeAt(existingIndex);
    final next = List<CartItem>.unmodifiable(mutable);
    await _commitCartState(next);

    return CartActionResult(
      status: CartActionStatus.removed,
      productId: productId,
      quantity: 0,
    );
  }

  /// Restores the last removed item if one exists.
  Future<CartActionResult?> undoRemove() async {
    final entry = _lastRemoved;
    if (entry == null) return null;
    _lastRemoved = null;

    final existingIndex =
        state.indexWhere((e) => e.productId == entry.item.productId);
    final mutable = List<CartItem>.of(state);
    if (existingIndex != -1) {
      final existing = mutable[existingIndex];
      final combinedQty =
          (existing.quantity + entry.item.quantity).clamp(1, CartItem.maxQuantity);
      mutable[existingIndex] = existing.copyWith(quantity: combinedQty);
    } else {
      final insertAt = entry.index.clamp(0, mutable.length);
      mutable.insert(insertAt, entry.item);
    }

    final next = List<CartItem>.unmodifiable(mutable);
    await _commitCartState(next);

    return CartActionResult(
      status: CartActionStatus.restored,
      productId: entry.item.productId,
      quantity: entry.item.quantity,
    );
  }

  /// Empties the cart and clears persisted storage.
  Future<void> clear() async {
    _lastRemoved = null;
    _mutationEpoch += 1;
    state = const <CartItem>[];
    await ref.read(cartRepositoryProvider).clear();
  }
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(
  CartNotifier.new,
);

/// Total unit count across all items currently in the cart (for badges).
final cartCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  var count = 0;
  for (final item in items) {
    count += item.quantity;
  }
  return count;
});

/// Cached catalog products list loaded from [productRepositoryProvider].
final catalogProductsProvider = FutureProvider<List<Product>>(
  (ref) => ref.watch(productRepositoryProvider).getAll(),
  retry: (_, _) => null,
);

/// Catalog products indexed by product id for O(1) price and stock lookups.
final catalogProductMapProvider = Provider<AsyncValue<Map<String, Product>>>((ref) {
  return ref.watch(catalogProductsProvider).whenData(
        (products) => {for (final p in products) p.id: p},
      );
});

/// Derived live cart totals resolved against the current catalog.
final cartTotalsProvider = Provider<AsyncValue<CartTotals>>((ref) {
  final items = ref.watch(cartProvider);
  if (items.isEmpty) return const AsyncData(CartTotals.empty());

  return ref.watch(catalogProductMapProvider).whenData(
        (catalog) => CartTotals.compute(items, catalog),
      );
});

/// Agent facade exposing cart approval queueing for M7/M8 workflows.
final cartServiceProvider = Provider<CartService>((ref) {
  return CartService(ref.read(cartProvider.notifier).add);
});
