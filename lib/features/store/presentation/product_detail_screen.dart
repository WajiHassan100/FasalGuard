import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/catalog_origin_provider.dart';
import '../../../core/data/data_origin.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../cart/domain/cart_action_result.dart';
import '../../cart/domain/cart_item.dart';
import '../../cart/presentation/cart_providers.dart';
import '../domain/product.dart';
import '../domain/store_rules.dart';
import 'store_providers.dart';
import 'widgets/product_visual_tile.dart';

/// Product Detail view (`/store/product/:id`) inside the bottom navigation shell.
class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _selectedQty = 1;
  bool _isAdding = false;

  bool _isChemicalCategory(ProductCategory category) {
    return category == ProductCategory.pesticide ||
        category == ProductCategory.fungicide ||
        category == ProductCategory.insecticide;
  }

  Future<void> _handleAddToCart(Product product) async {
    if (_isAdding || !product.inStock) return;
    setState(() => _isAdding = true);

    final result = await ref
        .read(cartProvider.notifier)
        .add(product.id, quantity: _selectedQty);

    if (!mounted) return;
    setState(() => _isAdding = false);

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (result.status) {
      case CartActionStatus.added:
      case CartActionStatus.updated:
        messenger.showSnackBar(SnackBar(content: Text(l10n.storeCartAdded)));
      case CartActionStatus.maxReached:
        messenger
            .showSnackBar(SnackBar(content: Text(l10n.storeMaxQtyReached)));
      case CartActionStatus.outOfStock:
        messenger.showSnackBar(SnackBar(content: Text(l10n.storeOutOfStock)));
      case CartActionStatus.removed:
      case CartActionStatus.restored:
      case CartActionStatus.productUnavailable:
      case CartActionStatus.invalidQuantity:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = ref.watch(localeControllerProvider);
    final detailAsync = ref.watch(productDetailProvider(widget.productId));
    final productsOrigin = ref.watch(
      catalogOriginProvider.select((s) => s.products ?? s.overall),
    );
    final cartCount = ref.watch(cartCountProvider);

    return Scaffold(
      appBar: FasalAppBar.light(
        titleWidget: detailAsync.whenOrNull(
              data: (data) => Text(
                data.product.names.resolve(language),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ) ??
            Text(l10n.agriStoreTitle),
        actions: [
          IconButton(
            tooltip: l10n.storeCartTooltip,
            onPressed: () => context.push(AppRoutes.cart),
            icon: Badge(
              backgroundColor: AppColors.accent,
              textColor: AppColors.textPrimary,
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          const SizedBox(width: AppTokens.spaceXs),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: Center(
            child: ErrorStateCard(
              icon: Icons.inventory_2_outlined,
              message: l10n.productLoadError,
              retryLabel: l10n.retryLabel,
              onRetry: () =>
                  ref.invalidate(productDetailProvider(widget.productId)),
            ),
          ),
        ),
        data: (detail) {
          final product = detail.product;
          final theme = Theme.of(context);
          final priceText =
              l10n.pricePkr(StoreRules.formatNumber(product.pricePkr));
          final deliveryText = product.deliveryDays == 1
              ? l10n.productDeliveryOneDay
              : l10n.productDeliveryDays(product.deliveryDays);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DataOriginBadge(
                    key: const ValueKey('product_detail_origin_badge'),
                    origin: productsOrigin,
                  ),
                ),
                if (product.isDemo ||
                    productsOrigin.type == DataOriginType.bundledFallback) ...[
                  const SizedBox(height: AppTokens.spaceXs + 2),
                  DemoDataLabel(label: l10n.storeDemoStrip),
                ],
                const SizedBox(height: AppTokens.spaceMd),
                ProductVisualTile(
                  iconKey: product.iconKey,
                  product: product,
                  language: language,
                  height: 204,
                  iconSize: 64,
                  borderRadius: AppTokens.cardRadius,
                  dimmed: !product.inStock,
                  largeStudio: true,
                ),
                FutureBuilder<Set<String>>(
                  initialData: ProductAssetManifestCache.peekCachedKeys(),
                  future: ProductAssetManifestCache.loadAssetKeys(
                    DefaultAssetBundle.of(context),
                  ),
                  builder: (context, snapshot) {
                    final keys = snapshot.data;
                    final showPackCaption =
                        keys != null &&
                        findProductOverrideAssetPath(product.id, keys) == null;
                    if (!showPackCaption) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(
                        top: AppTokens.spaceXs + 2,
                      ),
                      child: Text(
                        l10n.productPackIllustrationCaption,
                        key: const ValueKey('product_detail_pack_caption'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.spaceMd),
                if (product.sponsored) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: const SponsoredBadge(),
                  ),
                  if (product.partnerLabel != null) ...[
                    const SizedBox(height: AppTokens.spaceXs),
                    Text(
                      product.partnerLabel!.resolve(language),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppTokens.spaceSm),
                ],
                Text(
                  product.names.resolve(language),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  children: [
                    Text(
                      priceText,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.accent,
                          size: 22,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${product.rating.toStringAsFixed(1)} (${product.reviewCount})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!product.inStock) ...[
                  const SizedBox(height: AppTokens.spaceSm),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StatusChip(
                      level: StatusLevel.warning,
                      label: l10n.storeOutOfStock,
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.spaceMd),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SpecRow(
                        icon: Icons.scale_outlined,
                        label: l10n.productPackSize,
                        value: ProductVisualTile.formatPackSize(
                          product.packSize,
                          product.unit,
                        ),
                      ),
                      const Divider(height: 20),
                      _SpecRow(
                        icon: Icons.storefront_outlined,
                        label: l10n.productBrandLabel,
                        value: product.brandName,
                      ),
                      if (product.activeIngredient != null) ...[
                        const Divider(height: 20),
                        _SpecRow(
                          icon: Icons.science_outlined,
                          label: l10n.productActiveIngredient,
                          value: product.activeIngredient!,
                        ),
                      ],
                      const Divider(height: 20),
                      _SpecRow(
                        icon: Icons.local_shipping_outlined,
                        label: deliveryText,
                        value: '',
                        singleLine: true,
                      ),
                    ],
                  ),
                ),
                if (detail.relatedCrops.isNotEmpty ||
                    detail.relatedDiseases.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.spaceMd),
                  SectionHeader(title: l10n.productGoodFor),
                  const SizedBox(height: AppTokens.spaceXs),
                  Wrap(
                    spacing: AppTokens.spaceSm,
                    runSpacing: AppTokens.spaceSm,
                    children: [
                      for (final crop in detail.relatedCrops)
                        _TagPill(
                          icon: Icons.eco_outlined,
                          label: crop.names.resolve(language),
                          backgroundColor: AppColors.primarySoft,
                          iconColor: AppColors.primaryDark,
                        ),
                      for (final disease in detail.relatedDiseases)
                        _TagPill(
                          icon: Icons.biotech_outlined,
                          label: disease.names.resolve(language),
                          backgroundColor: AppColors.surfaceTint,
                          iconColor: AppColors.textPrimary,
                        ),
                    ],
                  ),
                ],
                if (_isChemicalCategory(product.category)) ...[
                  const SizedBox(height: AppTokens.spaceMd),
                  StatusBanner(
                    tone: StatusBannerTone.caution,
                    icon: Icons.health_and_safety_outlined,
                    message: l10n.productSafetyWarning,
                  ),
                ],
                const SizedBox(height: AppTokens.spaceLg),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: detailAsync.whenOrNull(
        data: (detail) => _StickyAddToCartBar(
          quantity: _selectedQty,
          inStock: detail.product.inStock,
          isLoading: _isAdding,
          onDecrement: _selectedQty > CartItem.minQuantity
              ? () => setState(() => _selectedQty--)
              : null,
          onIncrement: _selectedQty < CartItem.maxQuantity
              ? () => setState(() => _selectedQty++)
              : null,
          onAdd: detail.product.inStock
              ? () => _handleAddToCart(detail.product)
              : null,
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTokens.chipRadius),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.icon,
    required this.label,
    required this.value,
    this.singleLine = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primaryDark),
        const SizedBox(width: AppTokens.spaceSm + 2),
        Expanded(
          child: singleLine
              ? Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _StickyAddToCartBar extends StatelessWidget {
  const _StickyAddToCartBar({
    required this.quantity,
    required this.inStock,
    required this.isLoading,
    required this.onDecrement,
    required this.onIncrement,
    required this.onAdd,
  });

  final int quantity;
  final bool inStock;
  final bool isLoading;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppColors.card,
      elevation: 8,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border.withValues(alpha: 0.7)),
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
          child: Row(
            children: [
              Semantics(
                label: l10n.productQuantityLabel,
                child: Container(
                  height: AppTokens.buttonMinHeight,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const ValueKey('detail_qty_decrement'),
                        onPressed: inStock ? onDecrement : null,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: AppTokens.buttonMinHeight,
                        ),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '$quantity',
                          key: const ValueKey('detail_qty_value'),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('detail_qty_increment'),
                        onPressed: inStock ? onIncrement : null,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: AppTokens.buttonMinHeight,
                        ),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm + 4),
              Expanded(
                child: PrimaryButton(
                  key: const ValueKey('detail_add_to_cart_button'),
                  label: inStock ? l10n.productAddToCart : l10n.storeOutOfStock,
                  icon: inStock ? Icons.add_shopping_cart_rounded : null,
                  isLoading: isLoading,
                  onPressed: onAdd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
