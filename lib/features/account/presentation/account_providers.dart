import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/account_auth.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../orders/presentation/orders_providers.dart';
import '../../scheduler/presentation/scheduler_providers.dart';

/// Counts records saved in the active temporary session across all 5 stores
/// before switching into an existing Google account.
final anonymousSessionDataSummaryProvider = Provider<AnonymousSessionDataSummary>(
  (ref) {
    final cart = ref.watch(cartProvider);
    final tasks = ref.watch(sprayTasksProvider);
    final alerts = ref.watch(priceAlertsProvider);
    final orders = ref.watch(ordersProvider);
    final scans = ref.watch(scanRecordsProvider).asData?.value ?? const [];
    return AnonymousSessionDataSummary(
      cartCount: cart.length,
      taskCount: tasks.length,
      alertCount: alerts.length,
      orderCount: orders.length,
      scanCount: scans.length,
    );
  },
);
