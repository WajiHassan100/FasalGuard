import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/domain/auth_session.dart';
import '../../auth/domain/phone_validator.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/payment_accounts.dart';
import '../../orders/domain/place_order.dart';
import '../../orders/presentation/orders_providers.dart';
import '../../orders/presentation/widgets/payment_widgets.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../store/domain/store_rules.dart';
import '../../store/presentation/widgets/product_visual_tile.dart';
import '../domain/cart_action_result.dart';
import '../domain/cart_item.dart';
import '../domain/cart_totals.dart';
import 'cart_providers.dart';

/// Shopping cart, Cash-on-Delivery checkout, and delivery summary (Screen 13, Part 1).
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  PaymentMethod _selectedPayment = PaymentMethod.cashOnDelivery;
  bool _addressTouched = false;
  bool _phoneTouched = false;
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    final savedAddress = ref.read(lastDeliveryAddressProvider);
    _addressController = TextEditingController(text: savedAddress);
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _updateQty(String productId, int qty) async {
    final result = await ref.read(cartProvider.notifier).setQuantity(productId, qty);
    if (!mounted) return;
    final l10n = context.l10n;
    if (result.status == CartActionStatus.maxReached) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.storeMaxQtyReached)));
    } else if (result.status == CartActionStatus.outOfStock) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.storeOutOfStock)));
    }
  }

  Future<void> _removeItem(String productId) async {
    await ref.read(cartProvider.notifier).remove(productId);
    if (!mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.cartItemRemoved),
          action: SnackBarAction(
            label: l10n.cartUndo,
            onPressed: () {
              ref.read(cartProvider.notifier).undoRemove();
            },
          ),
        ),
      );
  }

  String? _resolveOptionalPhoneError(AppLocalizations l10n) {
    final raw = _phoneController.text.trim();
    if (raw.isEmpty) return null;
    final result = PakistanPhoneValidator.validateAndNormalize(raw);
    if (result.isValid) return null;
    return switch (result.error) {
      null => null,
      PhoneValidationError.empty => null,
      PhoneValidationError.invalidPrefix => l10n.phoneErrorInvalidPrefix,
      PhoneValidationError.tooShort => l10n.phoneErrorTooShort,
      PhoneValidationError.tooLong => l10n.phoneErrorTooLong,
    };
  }

  String _effectivePhoneE164(AuthSession session) {
    if (session.phoneE164.isNotEmpty) return session.phoneE164;
    final raw = _phoneController.text.trim();
    if (raw.isEmpty) return '';
    return PakistanPhoneValidator.validateAndNormalize(raw).normalizedE164 ?? '';
  }

  String? _validationError(
    CartTotals totals,
    String cityId,
    AuthSession authSession,
  ) {
    final l10n = context.l10n;
    if (totals.isEmpty) return '';
    if (totals.hasUnavailableItems) return l10n.cartInvalidRemoveUnavailable;
    if (totals.hasOutOfStockItems) return l10n.cartInvalidOutOfStock;
    if (cityId.trim().isEmpty) return l10n.cartInvalidCity;
    if (_addressController.text.trim().length < StoreRules.minAddressLength) {
      return l10n.cartAddressError;
    }
    if (authSession.phoneE164.isEmpty) {
      final phoneError = _resolveOptionalPhoneError(l10n);
      if (phoneError != null) return phoneError;
    }
    return null;
  }

  Future<void> _showConfirmSheet(CartTotals totals, String cityId) async {
    final l10n = context.l10n;
    final totalFormatted =
        l10n.pricePkr(StoreRules.formatNumber(totals.total));
    final selectedAccount = PaymentAccounts.forMethod(_selectedPayment);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.cardRadius),
        ),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    PaymentMethodLogo(method: _selectedPayment, size: 38),
                    const SizedBox(width: AppTokens.spaceSm + 4),
                    Expanded(
                      child: Text(
                        l10n.cartConfirmTitle,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                AppCard(
                  backgroundColor: AppColors.primarySoft,
                  borderColor: AppColors.primary.withValues(alpha: 0.4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        totalFormatted,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceXs),
                      Text(
                        selectedAccount == null
                            ? l10n.cartConfirmPayLine(totalFormatted)
                            : l10n.paymentConfirmWalletLine(
                                totalFormatted,
                                selectedAccount.providerLabel,
                                selectedAccount.accountNumber,
                              ),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                PrimaryButton(
                  key: const ValueKey('cart_confirm_order_button'),
                  label: l10n.cartConfirmButton,
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                SecondaryButton(
                  key: const ValueKey('cart_cancel_order_button'),
                  label: l10n.cartCancelButton,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      await _placeOrder(cityId);
    }
  }

  Future<void> _placeOrder(String cityId) async {
    if (_isPlacingOrder) return;
    setState(() => _isPlacingOrder = true);

    try {
      final cartItems = ref.read(cartProvider);
      final authSession = ref.read(authSessionProvider);
      final phoneE164 = _effectivePhoneE164(authSession);

      final order = await ref.read(placeOrderProvider).execute(
            cartItems: cartItems,
            deliveryAddress: _addressController.text.trim(),
            city: cityId,
            phoneE164: phoneE164,
            paymentMethod: _selectedPayment,
          );

      if (authSession.phoneE164.isEmpty && phoneE164.isNotEmpty) {
        await ref
            .read(authSessionProvider.notifier)
            .updateContactPhone(phoneE164);
      }

      if (!mounted) return;
      context.pushReplacement(AppRoutes.orderDetailPath(order.id));
    } on PlaceOrderFailure catch (failure) {
      if (!mounted) return;
      setState(() => _isPlacingOrder = false);
      final l10n = context.l10n;
      final message = switch (failure.reason) {
        PlaceOrderErrorReason.emptyCart => l10n.cartEmptyTitle,
        PlaceOrderErrorReason.unavailableItems =>
          l10n.cartInvalidRemoveUnavailable,
        PlaceOrderErrorReason.outOfStockItems => l10n.cartInvalidOutOfStock,
        PlaceOrderErrorReason.invalidAddress => l10n.cartAddressError,
        PlaceOrderErrorReason.missingProfile => l10n.cartInvalidCity,
      };
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPlacingOrder = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.storeLoadError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = ref.watch(localeControllerProvider);
    final totalsAsync = ref.watch(cartTotalsProvider);
    final profile = ref.watch(farmProfileProvider);
    final authSession = ref.watch(authSessionProvider);
    final cityId = profile?.cityId ?? '';
    final cityDisplay =
        PakistanCities.findById(cityId)?.localizedName(language) ?? '';
    final maskedPhone = maskPakistaniPhone(authSession.phoneE164);

    return Scaffold(
      appBar: FasalAppBar.light(
        title: l10n.cartTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.store);
          }
        },
        actions: [
          IconButton(
            key: const ValueKey('cart_my_orders_button'),
            tooltip: l10n.myOrdersTitle,
            onPressed: () => context.push(AppRoutes.orders),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          const SizedBox(width: AppTokens.spaceXs),
        ],
      ),
      body: totalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: Center(
            child: ErrorStateCard(
              icon: Icons.shopping_cart_outlined,
              message: l10n.storeLoadError,
              retryLabel: l10n.retryLabel,
              onRetry: () => ref.invalidate(catalogProductsProvider),
            ),
          ),
        ),
        data: (totals) {
          if (totals.isEmpty) {
            return LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - AppTokens.spaceMd * 2)
                        .clamp(0.0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DemoDataLabel(label: l10n.storeDemoStrip),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTokens.spaceMd,
                        ),
                        child: EmptyStateCard(
                          icon: Icons.shopping_cart_outlined,
                          illustration: EmptyIllustrationKind.cart,
                          title: l10n.cartEmptyTitle,
                          subtitle: l10n.cartEmptySubtitle,
                          actionKey: const ValueKey('cart_browse_store_button'),
                          actionLabel: l10n.cartBrowseStore,
                          actionIcon: Icons.storefront_rounded,
                          onAction: () => context.go(AppRoutes.store),
                        ),
                      ),
                      const SizedBox.shrink(),
                    ],
                  ),
                ),
              ),
            );
          }

          final trimmedLen = _addressController.text.trim().length;
          final showAddressError =
              _addressTouched && trimmedLen < StoreRules.minAddressLength;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceSm,
              AppTokens.spaceMd,
              AppTokens.spaceLg,
            ),
            children: [
              DemoDataLabel(label: l10n.storeDemoStrip),
              const SizedBox(height: AppTokens.spaceMd),
              for (final line in totals.lines) ...[
                Dismissible(
                  key: ValueKey('dismiss_${line.item.productId}'),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _removeItem(line.item.productId),
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppColors.warningSoft,
                      borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.warningRed,
                      size: 28,
                    ),
                  ),
                  child: _CartItemCard(
                    line: line,
                    language: language,
                    onRemove: () => _removeItem(line.item.productId),
                    onDecrement: line.item.quantity > CartItem.minQuantity
                        ? () => _updateQty(
                              line.item.productId,
                              line.item.quantity - 1,
                            )
                        : null,
                    onIncrement: () => _updateQty(
                      line.item.productId,
                      line.item.quantity + 1,
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm + 4),
              ],
              const SizedBox(height: AppTokens.spaceSm),
              SectionHeader(title: l10n.cartDeliveryDetails),
              const SizedBox(height: AppTokens.spaceSm),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoRow(
                      icon: Icons.location_city_outlined,
                      label: l10n.cartCityLabel,
                      value: cityDisplay.isEmpty ? '-' : cityDisplay,
                    ),
                    const Divider(height: 20),
                    if (maskedPhone.isNotEmpty)
                      _InfoRow(
                        icon: Icons.phone_outlined,
                        label: l10n.cartPhoneLabel,
                        value: maskedPhone,
                        forceLtrValue: true,
                      )
                    else
                      TextField(
                        key: const ValueKey('cart_phone_field'),
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        maxLength: 11,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        onChanged: (_) {
                          setState(() {
                            _phoneTouched = true;
                          });
                        },
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.phone_outlined),
                          prefixText: '+92 ',
                          labelText: l10n.cartPhoneLabel,
                          hintText: l10n.phoneNumberHint,
                          helperText: l10n.cartPhoneOptionalHint,
                          counterText: '',
                          errorText: _phoneTouched
                              ? _resolveOptionalPhoneError(l10n)
                              : null,
                        ),
                      ),
                    const Divider(height: 20),
                    TextField(
                      key: const ValueKey('cart_address_field'),
                      controller: _addressController,
                      minLines: 2,
                      maxLines: 3,
                      onChanged: (_) {
                        setState(() {
                          _addressTouched = true;
                        });
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        labelText: l10n.cartAddressLabel,
                        hintText: l10n.cartAddressHint,
                        errorText:
                            showAddressError ? l10n.cartAddressError : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              SectionHeader(title: l10n.cartPaymentMethodTitle),
              const SizedBox(height: AppTokens.spaceSm),
              _PaymentOptionCard(
                key: const ValueKey('payment_option_cod'),
                method: PaymentMethod.cashOnDelivery,
                title: l10n.cartCashOnDelivery,
                subtitle: l10n.cartCashOnDeliveryDesc,
                selected: _selectedPayment == PaymentMethod.cashOnDelivery,
                onTap: () => setState(
                  () => _selectedPayment = PaymentMethod.cashOnDelivery,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              _PaymentOptionCard(
                key: const ValueKey('payment_option_jazzcash'),
                method: PaymentMethod.jazzCash,
                title: l10n.paymentJazzCashTitle,
                subtitle: l10n.paymentJazzCashDesc,
                selected: _selectedPayment == PaymentMethod.jazzCash,
                onTap: () => setState(
                  () => _selectedPayment = PaymentMethod.jazzCash,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              _PaymentOptionCard(
                key: const ValueKey('payment_option_easypaisa'),
                method: PaymentMethod.easyPaisa,
                title: l10n.paymentEasyPaisaTitle,
                subtitle: l10n.paymentEasyPaisaDesc,
                selected: _selectedPayment == PaymentMethod.easyPaisa,
                onTap: () => setState(
                  () => _selectedPayment = PaymentMethod.easyPaisa,
                ),
              ),
              if (PaymentAccounts.forMethod(_selectedPayment) != null) ...[
                const SizedBox(height: AppTokens.spaceSm + 2),
                PaymentAccountInstructionsCard(
                  key: const ValueKey('cart_wallet_instructions_card'),
                  account: PaymentAccounts.forMethod(_selectedPayment)!,
                  amountPkr: totals.total,
                  copyButtonKey: const ValueKey('cart_copy_payment_number'),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              SectionHeader(title: l10n.cartSummaryTitle),
              const SizedBox(height: AppTokens.spaceSm),
              _PriceSummaryCard(totals: totals),
            ],
          );
        },
      ),
      bottomNavigationBar: totalsAsync.whenOrNull(
        data: (totals) {
          if (totals.isEmpty) return null;
          final validationMessage =
              _validationError(totals, cityId, authSession);
          final canPlaceOrder = validationMessage == null && !_isPlacingOrder;

          return Material(
            color: AppColors.card,
            elevation: 8,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.7),
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceSm + 4,
                AppTokens.spaceMd,
                AppTokens.spaceSm + 4,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (validationMessage != null &&
                        validationMessage.isNotEmpty) ...[
                      Text(
                        validationMessage,
                        key: const ValueKey('cart_validation_reason'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.warningText,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                      ),
                      const SizedBox(height: AppTokens.spaceXs + 2),
                    ],
                    PrimaryButton(
                      key: const ValueKey('cart_place_order_button'),
                      label: _selectedPayment == PaymentMethod.cashOnDelivery
                          ? l10n.cartPlaceOrderCta
                          : l10n.cartPlaceOrderWalletCta(
                              PaymentAccounts.forMethod(_selectedPayment)!
                                  .providerLabel,
                            ),
                      isLoading: _isPlacingOrder,
                      onPressed: canPlaceOrder
                          ? () => _showConfirmSheet(totals, cityId)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.line,
    required this.language,
    required this.onRemove,
    required this.onDecrement,
    required this.onIncrement,
  });

  final CartLineItem line;
  final AppLanguage language;
  final VoidCallback onRemove;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final item = line.item;
    final product = line.product;

    if (product == null) {
      return AppCard(
        backgroundColor: AppColors.warningSoft,
        borderColor: AppColors.warningRed.withValues(alpha: 0.6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.warningRed,
              size: 28,
            ),
            const SizedBox(width: AppTokens.spaceSm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productId,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  StatusChip(
                    level: StatusLevel.warning,
                    label: l10n.cartNoLongerAvailable,
                  ),
                ],
              ),
            ),
            TextButton.icon(
              key: ValueKey('cart_remove_${item.productId}'),
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(l10n.cartRemoveItem),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.warningRed,
                minimumSize: const Size(48, 48),
              ),
            ),
          ],
        ),
      );
    }

    final unitPriceText =
        l10n.pricePkr(StoreRules.formatNumber(product.pricePkr));
    final lineTotalText =
        l10n.pricePkr(StoreRules.formatNumber(line.lineTotalPkr!));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.source == CartItemSource.agent) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                border: Border.all(color: AppColors.accent, width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.cartAddedByAgent,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (item.agentReason != null) ...[
              const SizedBox(height: AppTokens.spaceXs + 2),
              Text(
                item.agentReason!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
            const SizedBox(height: 2),
            Text(
              l10n.cartReviewBeforeOrdering,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryDark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductVisualTile(
                iconKey: product.iconKey,
                product: product,
                language: language,
                width: 64,
                height: 64,
                iconSize: 28,
                borderRadius: 12,
                dimmed: !product.inStock,
              ),
              const SizedBox(width: AppTokens.spaceSm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.names.resolve(language),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$unitPriceText  •  ${ProductVisualTile.formatPackSize(product.packSize, product.unit)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    if (!product.inStock) ...[
                      const SizedBox(height: AppTokens.spaceXs),
                      StatusChip(
                        level: StatusLevel.warning,
                        label: l10n.storeOutOfStock,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('cart_remove_${item.productId}'),
                tooltip: l10n.cartRemoveItem,
                onPressed: onRemove,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.warningRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm + 4),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              children: [
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: ValueKey('cart_dec_${item.productId}'),
                        onPressed: onDecrement,
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${item.quantity}',
                          key: ValueKey('cart_qty_${item.productId}'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        key: ValueKey('cart_inc_${item.productId}'),
                        onPressed: product.inStock ? onIncrement : null,
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ),
                Text(
                  lineTotalText,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.forceLtrValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool forceLtrValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueText = Text(
      value,
      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
    );

    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primaryDark),
        const SizedBox(width: AppTokens.spaceSm + 2),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        if (forceLtrValue)
          Flexible(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: valueText,
            ),
          )
        else
          Flexible(child: valueText),
      ],
    );
  }
}

class _PriceSummaryCard extends StatelessWidget {
  const _PriceSummaryCard({required this.totals});

  final CartTotals totals;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final subtotalText =
        l10n.pricePkr(StoreRules.formatNumber(totals.subtotal));
    final deliveryText = totals.deliveryFee == 0
        ? l10n.cartFree
        : l10n.pricePkr(StoreRules.formatNumber(totals.deliveryFee));
    final totalText = l10n.pricePkr(StoreRules.formatNumber(totals.total));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryRow(label: l10n.cartSubtotal, value: subtotalText),
          const SizedBox(height: AppTokens.spaceSm),
          _SummaryRow(label: l10n.cartDeliveryFeeDemo, value: deliveryText),
          if (totals.freeDeliveryRemaining > 0) ...[
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              tone: StatusBannerTone.good,
              icon: Icons.local_shipping_outlined,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              message: l10n.cartFreeDeliveryHint(
                l10n.pricePkr(
                  StoreRules.formatNumber(totals.freeDeliveryRemaining),
                ),
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cartTotal,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                totalText,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PaymentOptionCard extends StatelessWidget {
  const _PaymentOptionCard({
    super.key,
    required this.method,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      borderColor: selected ? AppColors.primary : AppColors.border,
      backgroundColor: selected
          ? AppColors.primarySoft.withValues(alpha: 0.45)
          : AppColors.card,
      child: Row(
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? AppColors.primaryDark : AppColors.textSecondary,
            size: 24,
          ),
          const SizedBox(width: AppTokens.spaceSm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          PaymentMethodLogo(method: method, size: 42),
        ],
      ),
    );
  }
}
