import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/demo_data_label.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../store/domain/store_rules.dart';
import '../domain/order.dart';
import 'orders_providers.dart';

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final orders = ref.watch(ordersProvider);
    final now = ref.watch(orderTickerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.store);
            }
          },
          icon: const BackButtonIcon(),
        ),
        title: Text(l10n.myOrdersTitle),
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
                  child: AppCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 48,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        Text(
                          l10n.orderEmptyTitle,
                          style: theme.textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Text(
                          l10n.orderEmptySubtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppTokens.spaceLg),
                        PrimaryButton(
                          label: l10n.cartBrowseStore,
                          icon: Icons.storefront_rounded,
                          onPressed: () => context.go(AppRoutes.store),
                        ),
                      ],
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  order.id,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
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
                          const SizedBox(height: AppTokens.spaceXs),
                          Text(
                            _dateFmt.format(order.placedAt),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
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
