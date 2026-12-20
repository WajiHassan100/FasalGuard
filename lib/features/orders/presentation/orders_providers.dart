import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../cart/presentation/cart_providers.dart';
import '../data/external_url_launcher.dart';
import '../data/firestore_order_repository.dart';
import '../data/order_repository.dart';
import '../domain/order.dart';
import '../domain/place_order.dart';

/// Injectable clock used for order timestamps and status derivation tests.
final orderClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Launches WhatsApp screenshot links from Order Tracking.
final externalUrlLauncherProvider = Provider<ExternalUrlLauncher>(
  (ref) => MethodChannelExternalUrlLauncher(),
);

/// Auto-refresh interval for simulated order tracking progress.
final orderRefreshIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);

/// Auto-disposing periodic clock ticker for order tracking UI updates.
class OrderTickerNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final interval = ref.watch(orderRefreshIntervalProvider);
    final clock = ref.watch(orderClockProvider);
    final timer = Timer.periodic(interval, (_) {
      state = clock();
    });
    ref.onDispose(timer.cancel);
    return clock();
  }
}

final orderTickerProvider =
    NotifierProvider.autoDispose<OrderTickerNotifier, DateTime>(
  OrderTickerNotifier.new,
);

/// Provides the active [OrderRepository] implementation.
final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  if (firestore != null) {
    return FirestoreOrderRepository(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
      preferences: prefs,
    );
  }
  return SharedPreferencesOrderRepository(prefs);
});

/// Holds and persists the farmer's last used delivery address.
class LastDeliveryAddressNotifier extends Notifier<String> {
  @override
  String build() {
    ref.watch(ordersProvider);
    return ref.watch(orderRepositoryProvider).loadLastDeliveryAddress() ?? '';
  }

  Future<void> saveAddress(String address) async {
    final trimmed = address.trim();
    state = trimmed;
    await ref.read(orderRepositoryProvider).saveLastDeliveryAddress(trimmed);
  }
}

final lastDeliveryAddressProvider =
    NotifierProvider<LastDeliveryAddressNotifier, String>(
  LastDeliveryAddressNotifier.new,
);

/// Holds persisted demo orders sorted newest-first.
class OrdersNotifier extends Notifier<List<Order>> {
  int _mutationEpoch = 0;

  @override
  List<Order> build() {
    final repo = ref.watch(orderRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is FirestoreOrderRepository) {
      if (uid != null && uid.isNotEmpty) {
        Future.microtask(reload);
      }
      return repo.loadOrders();
    }
    return repo.loadOrders();
  }

  Future<void> reload() async {
    final repo = ref.read(orderRepositoryProvider);
    final startEpoch = _mutationEpoch;
    if (repo is FirestoreOrderRepository) {
      final loaded = await repo.hydrate();
      if (!ref.mounted || startEpoch != _mutationEpoch) return;
      state = loaded;
      return;
    }
    state = repo.loadOrders();
  }

  Future<void> addOrder(Order order) async {
    _mutationEpoch += 1;
    final next = [
      order,
      ...state.where((e) => e.id != order.id),
    ]..sort((a, b) => b.placedAt.compareTo(a.placedAt));
    state = List<Order>.unmodifiable(next);
    await ref.read(orderRepositoryProvider).saveOrder(order);
  }

  /// Advances a simulated order status by one step (for live demo evaluation).
  Future<void> skipToNextStep(String orderId) async {
    final index = state.indexWhere((o) => o.id == orderId);
    if (index == -1) return;

    final current = state[index];
    final now = ref.read(orderClockProvider)();
    final derived = deriveOrderStatus(current, now);
    if (derived == OrderStatus.delivered) return;

    _mutationEpoch += 1;
    final updated = current.copyWith(
      manualAdvanceSteps: current.manualAdvanceSteps + 1,
    );
    final mutable = List<Order>.of(state);
    mutable[index] = updated;
    state = List<Order>.unmodifiable(mutable);
    await ref.read(orderRepositoryProvider).updateOrder(updated);
  }

  Future<void> clearAll() async {
    _mutationEpoch += 1;
    state = const <Order>[];
    await ref.read(orderRepositoryProvider).clearAll();
  }
}

final ordersProvider = NotifierProvider<OrdersNotifier, List<Order>>(
  OrdersNotifier.new,
);

/// Looks up a single persisted demo order by its [id].
final orderByIdProvider = Provider.family<Order?, String>((ref, id) {
  final orders = ref.watch(ordersProvider);
  for (final order in orders) {
    if (order.id == id) return order;
  }
  return null;
});

/// Places a demo Cash-on-Delivery order and updates persisted cart/order state.
final placeOrderProvider = Provider<PlaceOrderUseCase>((ref) {
  return PlaceOrderUseCase(
    productRepository: ref.watch(productRepositoryProvider),
    saveOrder: ref.read(ordersProvider.notifier).addOrder,
    saveLastAddress: ref.read(lastDeliveryAddressProvider.notifier).saveAddress,
    clearCart: ref.read(cartProvider.notifier).clear,
    now: ref.watch(orderClockProvider),
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});
