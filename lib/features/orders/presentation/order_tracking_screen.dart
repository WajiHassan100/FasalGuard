import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../admin/presentation/admin_providers.dart';
import '../../cart/domain/cart_item.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../store/domain/product.dart';
import '../../store/domain/store_rules.dart';
import '../../store/presentation/widgets/product_visual_tile.dart';
import '../domain/order.dart';
import '../domain/payment_accounts.dart';
import 'orders_providers.dart';
import 'widgets/payment_widgets.dart';

/// Simulated Cash-on-Delivery order tracking screen (`/orders/:id`, Screen 13 Part 2).
class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  static final DateFormat _timeFmt = DateFormat('hh:mm a', 'en_US');
  static final DateFormat _dateTimeFmt = DateFormat('dd MMM yyyy, hh:mm a', 'en_US');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = ref.watch(localeControllerProvider);
    final order = ref.watch(orderByIdProvider(orderId));
    final now = ref.watch(orderTickerProvider);
    final isAdmin = ref.watch(isAdminProvider).asData?.value ?? false;
    final catalogProducts =
        ref.watch(catalogProductsProvider).asData?.value ?? const <Product>[];
    final productsById = <String, Product>{
      for (final product in catalogProducts) product.id: product,
    };

    return Scaffold(
      appBar: FasalAppBar.light(
        title: order?.id ?? l10n.myOrdersTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.orders);
          }
        },
        actions: [
          IconButton(
            key: const ValueKey('order_refresh_status_button'),
            tooltip: l10n.orderRefreshStatusTooltip,
            onPressed: () => ref.read(ordersProvider.notifier).reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: l10n.myOrdersTitle,
            onPressed: () => context.push(AppRoutes.orders),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          const SizedBox(width: AppTokens.spaceXs),
        ],
      ),
      body: order == null
          ? Padding(
              padding: const EdgeInsets.all(AppTokens.spaceMd),
              child: Center(
                child: EmptyStateCard(
                  icon: Icons.receipt_long_outlined,
                  title: l10n.orderNotFound,
                  actionLabel: l10n.orderViewAll,
                  onAction: () => context.go(AppRoutes.orders),
                ),
              ),
            )
          : _OrderTrackingBody(
              order: order,
              now: now,
              language: language,
              timeFormatter: _timeFmt,
              dateTimeFormatter: _dateTimeFmt,
              isAdmin: isAdmin,
              productsById: productsById,
            ),
    );
  }
}

class _OrderTrackingBody extends ConsumerWidget {
  const _OrderTrackingBody({
    required this.order,
    required this.now,
    required this.language,
    required this.timeFormatter,
    required this.dateTimeFormatter,
    required this.isAdmin,
    required this.productsById,
  });

  final Order order;
  final DateTime now;
  final AppLanguage language;
  final DateFormat timeFormatter;
  final DateFormat dateTimeFormatter;
  final bool isAdmin;
  final Map<String, Product> productsById;

  String _stepLabel(BuildContext context, OrderStatus status) {
    final l10n = context.l10n;
    return switch (status) {
      OrderStatus.placed => l10n.orderStatusPlaced,
      OrderStatus.packed => l10n.orderStatusPacked,
      OrderStatus.outForDelivery => l10n.orderStatusOutForDelivery,
      OrderStatus.delivered => l10n.orderStatusDelivered,
    };
  }

  String _paymentMethodLabel(AppLocalizations l10n, PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cashOnDelivery => l10n.cartCashOnDelivery,
      PaymentMethod.jazzCash => l10n.paymentJazzCashTitle,
      PaymentMethod.easyPaisa => l10n.paymentEasyPaisaTitle,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final currentStatus = deriveOrderStatus(order, now);
    final currentIndex = currentStatus.index;
    final cityName =
        PakistanCities.findById(order.city)?.localizedName(language) ??
            order.city;

    final subtotalText =
        l10n.pricePkr(StoreRules.formatNumber(order.subtotal));
    final deliveryText = order.deliveryFee == 0
        ? l10n.cartFree
        : l10n.pricePkr(StoreRules.formatNumber(order.deliveryFee));
    final totalText = l10n.pricePkr(StoreRules.formatNumber(order.total));

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        AppTokens.spaceLg,
      ),
      children: [
        DemoDataLabel(label: l10n.orderDemoTracking),
        const SizedBox(height: AppTokens.spaceMd),
        AppCard(
          backgroundColor: AppColors.primarySoft.withValues(alpha: 0.6),
          borderColor: AppColors.primary.withValues(alpha: 0.35),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.orderPlacedHeader,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.orderIdLabel}: ${order.id}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(
                      dateTimeFormatter.format(order.placedAt),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ],
            ),
          ),
        if (order.paymentMethod.requiresManualVerification) ...[
          const SizedBox(height: AppTokens.spaceMd),
          _ManualPaymentVerificationCard(
            order: order,
            cityName: cityName,
          ),
        ],
        const SizedBox(height: AppTokens.spaceMd),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _stepLabel(context, currentStatus),
                    key: const ValueKey('order_current_status_label'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  DemoDataLabel(label: l10n.orderDemoTracking),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              for (var i = 0; i < OrderStatus.values.length; i++) ...[
                _TrackingStepRow(
                  step: OrderStatus.values[i],
                  label: _stepLabel(context, OrderStatus.values[i]),
                  isDone: i < currentIndex ||
                      (i == OrderStatus.values.length - 1 &&
                          currentIndex == OrderStatus.values.length - 1),
                  isCurrent: i == currentIndex &&
                      currentIndex != OrderStatus.values.length - 1,
                  isLast: i == OrderStatus.values.length - 1,
                  timestampText: _timestampSubtitle(
                    context,
                    order,
                    OrderStatus.values[i],
                    currentIndex,
                    now,
                  ),
                ),
              ],
              if (isAdmin && currentStatus != OrderStatus.delivered) ...[
                const SizedBox(height: AppTokens.spaceSm),
                SizedBox(
                  height: AppTokens.buttonMinHeight,
                  child: OutlinedButton.icon(
                    key: const ValueKey('order_skip_demo_button'),
                    onPressed: () => ref
                        .read(ordersProvider.notifier)
                        .skipToNextStep(order.id),
                    icon: const Icon(Icons.fast_forward_rounded),
                    label: Text(l10n.orderSkipNextStepDemo),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),
        SectionHeader(title: l10n.orderItemsTitle),
        const SizedBox(height: AppTokens.spaceSm),
        AppCard(
          child: Column(
            children: [
              for (var i = 0; i < order.items.length; i++) ...[
                _SnapshotItemRow(
                  item: order.items[i],
                  product: productsById[order.items[i].productId],
                  language: language,
                ),
                if (i < order.items.length - 1) const Divider(height: 20),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),
        SectionHeader(title: l10n.cartDeliveryDetails),
        const SizedBox(height: AppTokens.spaceSm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(
                icon: Icons.location_city_outlined,
                label: l10n.cartCityLabel,
                value: cityName,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              _DetailLine(
                icon: Icons.home_outlined,
                label: l10n.cartAddressLabel,
                value: order.deliveryAddress,
              ),
              if (order.contactPhoneMasked.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSm),
                _DetailLine(
                  icon: Icons.phone_outlined,
                  label: l10n.cartPhoneLabel,
                  value: order.contactPhoneMasked,
                  forceLtr: true,
                ),
              ],
              const SizedBox(height: AppTokens.spaceSm),
              _DetailLine(
                icon: Icons.payments_outlined,
                label: l10n.cartPaymentMethodTitle,
                value: _paymentMethodLabel(l10n, order.paymentMethod),
              ),
              ],
            ),
          ),
        if (order.paymentMethod.requiresManualVerification) ...[
          const SizedBox(height: AppTokens.spaceMd),
          _ManualPaymentVerificationCard(
            order: order,
            cityName: cityName,
          ),
        ],
        const SizedBox(height: AppTokens.spaceMd),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TotalRow(label: l10n.cartSubtotal, value: subtotalText),
              const SizedBox(height: AppTokens.spaceXs + 2),
              _TotalRow(label: l10n.cartDeliveryFeeDemo, value: deliveryText),
              const Divider(height: 20),
              _TotalRow(
                label: l10n.cartTotal,
                value: totalText,
                emphasize: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),
        SizedBox(
          height: AppTokens.buttonMinHeight,
          child: OutlinedButton.icon(
            onPressed: () => context.go(AppRoutes.orders),
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(l10n.orderViewAll),
          ),
        ),
      ],
    );
  }

  String? _timestampSubtitle(
    BuildContext context,
    Order order,
    OrderStatus step,
    int currentIndex,
    DateTime now,
  ) {
    if (step.index > currentIndex) return null;
    final natural = naturalOrderStepTime(order, step, now);
    if (natural != null) return timeFormatter.format(natural);
    return context.l10n.orderSimulatedStepTag;
  }
}

class _TrackingStepRow extends StatelessWidget {
  const _TrackingStepRow({
    required this.step,
    required this.label,
    required this.isDone,
    required this.isCurrent,
    required this.isLast,
    this.timestampText,
  });

  final OrderStatus step;
  final String label;
  final bool isDone;
  final bool isCurrent;
  final bool isLast;
  final String? timestampText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circleColor = isDone
        ? AppColors.primary
        : isCurrent
            ? AppColors.accent
            : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                key: ValueKey('order_step_${step.id}'),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: (isDone || isCurrent)
                      ? circleColor
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: circleColor, width: 2),
                ),
                child: isDone
                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                    : isCurrent
                        ? const Icon(
                            Icons.local_shipping_outlined,
                            size: 16,
                            color: AppColors.textPrimary,
                          )
                        : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: isDone ? AppColors.primary : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppTokens.spaceSm + 4),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight:
                          (isDone || isCurrent) ? FontWeight.w700 : FontWeight.w500,
                      color: (isDone || isCurrent)
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (timestampText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      timestampText!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotItemRow extends StatelessWidget {
  const _SnapshotItemRow({
    required this.item,
    required this.language,
    this.product,
  });

  final OrderLineSnapshot item;
  final AppLanguage language;
  final Product? product;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final unitText = l10n.pricePkr(StoreRules.formatNumber(item.unitPricePkr));
    final totalText = l10n.pricePkr(StoreRules.formatNumber(item.lineTotalPkr));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductVisualTile(
          iconKey: item.iconKey,
          product: product,
          language: language,
          width: 52,
          height: 52,
          iconSize: 24,
          borderRadius: 12,
        ),
        const SizedBox(width: AppTokens.spaceSm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.names.resolve(language),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${item.quantity} × $unitText',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              if (item.source == CartItemSource.agent)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.cartAddedByAgent,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 12,
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        Text(
          totalText,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
          ),
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
    this.forceLtr = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool forceLtr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valWidget = Text(
      value,
      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primaryDark),
        const SizedBox(width: AppTokens.spaceSm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              if (forceLtr)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: valWidget,
                )
              else
                valWidget,
            ],
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)
        : theme.textTheme.bodyLarge;

    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(
          value,
          style: style?.copyWith(
            color: emphasize ? AppColors.primaryDark : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ManualPaymentVerificationCard extends ConsumerWidget {
  const _ManualPaymentVerificationCard({
    required this.order,
    required this.cityName,
  });

  final Order order;
  final String cityName;

  Future<void> _sendScreenshotOnWhatsApp(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = context.l10n;
    final uri = PaymentAccounts.buildWhatsAppPaymentUri(
      order: order,
      cityName: cityName,
    );
    final opened = await ref.read(externalUrlLauncherProvider).openUrl(uri);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.paymentWhatsAppOpenError(PaymentAccounts.whatsAppDisplay),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final account = PaymentAccounts.forMethod(order.paymentMethod);

    final (StatusBannerTone tone, IconData icon, String title, String? body) =
        switch (order.paymentStatus) {
      PaymentVerificationStatus.approved => (
        StatusBannerTone.good,
        Icons.verified_rounded,
        l10n.paymentStatusApprovedTitle,
        null,
      ),
      PaymentVerificationStatus.rejected => (
        StatusBannerTone.warning,
        Icons.error_outline_rounded,
        l10n.paymentStatusRejectedTitle,
        l10n.paymentStatusRejectedBody,
      ),
      PaymentVerificationStatus.pendingVerification ||
      PaymentVerificationStatus.notRequired => (
        StatusBannerTone.caution,
        Icons.schedule_rounded,
        l10n.paymentStatusPendingTitle,
        l10n.paymentStatusPendingBody,
      ),
    };

    return Column(
      key: const ValueKey('order_payment_verification_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusBanner(
          key: ValueKey('order_payment_status_${order.paymentStatus.id}'),
          tone: tone,
          icon: icon,
          message: body == null ? title : '$title — $body',
        ),
        if (order.paymentAdminNote != null &&
            order.paymentAdminNote!.trim().isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceSm),
          AppCard(
            key: const ValueKey('order_admin_note_card'),
            variant: AppCardVariant.tinted,
            backgroundColor: AppColors.primarySoft.withValues(alpha: 0.45),
            borderColor: AppColors.primary.withValues(alpha: 0.35),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.admin_panel_settings_outlined,
                  size: 20,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.orderAdminNoteLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.paymentAdminNote!,
                        key: const ValueKey('order_admin_note_text'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (account != null &&
            order.paymentStatus != PaymentVerificationStatus.approved) ...[
          const SizedBox(height: AppTokens.spaceSm + 2),
          PaymentAccountInstructionsCard(
            account: account,
            amountPkr: order.total,
            copyButtonKey: const ValueKey('order_copy_payment_number'),
          ),
          const SizedBox(height: AppTokens.spaceSm + 2),
          PrimaryButton(
            key: const ValueKey('order_send_whatsapp_button'),
            label: l10n.paymentSendWhatsAppButton,
            icon: Icons.chat_rounded,
            onPressed: () => _sendScreenshotOnWhatsApp(context, ref),
          ),
        ],
      ],
    );
  }
}
