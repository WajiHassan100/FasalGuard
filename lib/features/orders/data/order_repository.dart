import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/order.dart';

/// Persistence contract for demo orders and the farmer's last delivery address.
abstract interface class OrderRepository {
  List<Order> loadOrders();
  Future<void> saveOrder(Order order);
  Future<void> updateOrder(Order order);
  String? loadLastDeliveryAddress();
  Future<void> saveLastDeliveryAddress(String address);
  Future<void> clearAll();
}

/// SharedPreferences JSON implementation of [OrderRepository] (newest first).
class SharedPreferencesOrderRepository implements OrderRepository {
  SharedPreferencesOrderRepository(this._prefs);

  final SharedPreferences? _prefs;

  List<Order> _sortedNewestFirst(List<Order> list) {
    final sorted = List<Order>.of(list)
      ..sort((a, b) => b.placedAt.compareTo(a.placedAt));
    return List<Order>.unmodifiable(sorted);
  }

  @override
  List<Order> loadOrders() {
    final raw = _prefs?.getString(AppStorageKeys.demoOrders);
    if (raw == null || raw.isEmpty) return const <Order>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <Order>[];

      final orders = <Order>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          final order = Order.fromJson(entry);
          if (order.id.isNotEmpty) {
            orders.add(order);
          }
        }
      }
      return _sortedNewestFirst(orders);
    } catch (_) {
      return const <Order>[];
    }
  }

  Future<void> _persistOrders(List<Order> orders) async {
    final encoded = jsonEncode(orders.map((e) => e.toJson()).toList());
    await _prefs?.setString(AppStorageKeys.demoOrders, encoded);
  }

  @override
  Future<void> saveOrder(Order order) async {
    final existing = loadOrders();
    final updated = _sortedNewestFirst([
      order,
      ...existing.where((e) => e.id != order.id),
    ]);
    await _persistOrders(updated);
  }

  @override
  Future<void> updateOrder(Order order) async {
    final existing = loadOrders();
    final updated = _sortedNewestFirst(
      existing.map((e) => e.id == order.id ? order : e).toList(),
    );
    await _persistOrders(updated);
  }

  @override
  String? loadLastDeliveryAddress() {
    final raw = _prefs?.getString(AppStorageKeys.lastDeliveryAddress);
    if (raw == null || raw.trim().isEmpty) return null;
    return raw.trim();
  }

  @override
  Future<void> saveLastDeliveryAddress(String address) async {
    await _prefs?.setString(
      AppStorageKeys.lastDeliveryAddress,
      address.trim(),
    );
  }

  @override
  Future<void> clearAll() async {
    await _prefs?.remove(AppStorageKeys.demoOrders);
    await _prefs?.remove(AppStorageKeys.lastDeliveryAddress);
  }
}
