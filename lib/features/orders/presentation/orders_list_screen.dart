import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../store/domain/store_rules.dart';
import '../domain/order.dart';
import 'orders_providers.dart';
import 'widgets/payment_widgets.dart';

/// Persisted demo order history screen (`/orders`), sorted newest-first.
class OrdersListScreen extends ConsumerWidget {
  const OrdersListScreen({super.key});

  static final DateFormat _dateFmt = DateFormat('dd MMM yyyy, hh:mm a', 'en_US');

  String _statusLabel(BuildContext context, OrderStatus status) {
    final l10n = context.l10n;
    return switch (status) {
      OrderStatus.placed => l10n.orderStatusPlaced,
      OrderStatus.packed => l10n.orderStatusPacked,
      OrderStatus.outForDelivery => l10n.orderStatusOutForDelivery,
      OrderStatus.delivered => l10n.orderStatusDelivered,
    };
  }

  String _paymentChipLabel(AppLocalizations l10n, Order order) {
    final methodLabel = switch (order.paymentMethod) {
      PaymentMethod.cashOnDelivery => l10n.cartCashOnDelivery,
      PaymentMethod.jazzCash => l10n.paymentJazzCashTitle,
      PaymentMethod.easyPaisa => l10n.paymentEasyPaisaTitle,
    };
    if (!order.paymentMethod.requiresManualVerification) {
      return methodLabel;
    }
    final statusLabel = switch (order.paymentStatus) {
      PaymentVerificationStatus.pendingVerification =>
        l10n.paymentStatusPendingTitle,
      PaymentVerificationStatus.approved => l10n.paymentStatusApprovedTitle,
      PaymentVerificationStatus.rejected => l10n.paymentStatusRejectedTitle,
      PaymentVerificationStatus.notRequired => methodLabel,
    };
    return '$methodLabel • $statusLabel';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final orders = ref.watch(ordersProvider);
    final now = ref.watch(orderTickerProvider);

    return Scaffold(
      appBar: FasalAppBar.light(
        title: l10n.myOrdersTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.store);
          }
        },
        actions: [
          IconButton(
            key: const ValueKey('orders_refresh_button'),
            tooltip: l10n.orderRefreshStatusTooltip,
            onPressed: () => ref.read(ordersProvider.notifier).reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppTokens.spaceXs),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DemoDataLabel(label: l10n.orderDemoTracking),
            const SizedBox(height: AppTokens.spaceMd),
            if (orders.isEmpty)
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTokens.spaceSm,
                    ),
                    child: EmptyStateCard(
                      icon: Icons.receipt_long_outlined,
                      illustration: EmptyIllustrationKind.orders,
                      title: l10n.orderEmptyTitle,
                      subtitle: l10n.orderEmptySubtitle,
                      actionLabel: l10n.cartBrowseStore,
                      actionIcon: Icons.storefront_rounded,
                      onAction: () => context.go(AppRoutes.store),
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.spaceSm + 4),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final status = deriveOrderStatus(order, now);
                    final count = order.totalItemCount;
                    final countText = count == 1
                        ? l10n.orderSingleItemCount
                        : l10n.orderMultipleItemsCount(count);
                    final totalText =
                        l10n.pricePkr(StoreRules.formatNumber(order.total));

                    return AppCard(
                      key: ValueKey('order_card_${order.id}'),
                      onTap: () =>
                          context.push(AppRoutes.orderDetailPath(order.id)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppTokens.spaceSm,
                              runSpacing: AppTokens.spaceXs,
                              children: [
                                Text(
                                  order.id,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                StatusChip(
                                  level: status == OrderStatus.delivered
                                      ? StatusLevel.healthy
                                      : StatusLevel.attention,
                                  label: _statusLabel(context, status),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceXs),
                          Text(
                            _dateFmt.format(order.placedAt),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceXs),
                          Row(
                            children: [
                              PaymentMethodLogo(
                                method: order.paymentMethod,
                                size: 28,
                              ),
                              const SizedBox(width: AppTokens.spaceXs + 2),
                              Expanded(
                                child: Text(
                                  _paymentChipLabel(l10n, order),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: order.paymentStatus ==
                                            PaymentVerificationStatus.rejected
                                        ? AppColors.warningText
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  countText,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                totalText,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
