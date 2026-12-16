import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/cart_item.dart';

/// Persistence contract for the farmer's local demo cart.
abstract interface class CartRepository {
  List<CartItem> loadItems();
  Future<void> saveItems(List<CartItem> items);
  Future<void> clear();
}

/// SharedPreferences JSON implementation of [CartRepository].
class SharedPreferencesCartRepository implements CartRepository {
  SharedPreferencesCartRepository(this._prefs);

  final SharedPreferences? _prefs;

  @override
  List<CartItem> loadItems() {
    final raw = _prefs?.getString(AppStorageKeys.cartItems);
    if (raw == null || raw.isEmpty) return const <CartItem>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <CartItem>[];

      final items = <CartItem>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          final item = CartItem.fromJson(entry);
          if (item.productId.isNotEmpty) {
            items.add(item);
          }
        }
      }
      return List<CartItem>.unmodifiable(items);
    } catch (_) {
      return const <CartItem>[];
    }
  }

  @override
  Future<void> saveItems(List<CartItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await _prefs?.setString(AppStorageKeys.cartItems, encoded);
  }

  @override
  Future<void> clear() async {
    await _prefs?.remove(AppStorageKeys.cartItems);
  }
}
