import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../orders/presentation/orders_providers.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../../auth/domain/account_auth.dart';

/// Injectable clock for testing 7-day dismissal of the Home backup banner.
final accountBannerNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Persists 7-day dismissal of the Home "Keep your data safe" card.
class AccountBannerDismissedNotifier extends Notifier<bool> {
  static const Duration dismissDuration = Duration(days: 7);

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final now = ref.watch(accountBannerNowProvider);
    final raw = prefs?.getString(AppStorageKeys.accountLinkBannerDismissedAt);
    if (raw == null || raw.isEmpty) return false;
    final dismissedAt = DateTime.tryParse(raw)?.toUtc();
    if (dismissedAt == null) return false;
    final elapsed = now().toUtc().difference(dismissedAt);
    return elapsed < dismissDuration;
  }

  Future<void> dismissFor7Days() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    final now = ref.read(accountBannerNowProvider);
    await prefs?.setString(
      AppStorageKeys.accountLinkBannerDismissedAt,
      now().toUtc().toIso8601String(),
    );
  }
}

final accountBannerDismissedProvider =
    NotifierProvider<AccountBannerDismissedNotifier, bool>(
      AccountBannerDismissedNotifier.new,
    );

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
