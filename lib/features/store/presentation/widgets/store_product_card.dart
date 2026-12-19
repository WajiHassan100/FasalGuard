import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/sponsored_badge.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../domain/product.dart';
import '../../domain/store_rules.dart';
import 'product_visual_tile.dart';

/// 2-column Agri-Store product card with live cart stepper transition.
class StoreProductCard extends StatelessWidget {
  const StoreProductCard({
    super.key,
    required this.product,
    required this.language,
    required this.quantityInCart,
    required this.onTap,
    required this.onAdd,
    required this.onDecrement,
    required this.onIncrement,
  });

  final Product product;
  final AppLanguage language;
  final int quantityInCart;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final packText =
        ProductVisualTile.formatPackSize(product.packSize, product.unit);
    final priceText = l10n.pricePkr(StoreRules.formatNumber(product.pricePkr));

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      backgroundColor: product.inStock ? AppColors.card : AppColors.background,
      child: Opacity(
        opacity: product.inStock ? 1.0 : 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductVisualTile(
              iconKey: product.iconKey,
              product: product,
              language: language,
              height: 108,
              dimmed: !product.inStock,
            ),
            if (product.sponsored) ...[
              const SizedBox(height: AppTokens.spaceSm),
              const SponsoredBadge(),
            ],
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              product.names.resolve(language),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              packText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${product.rating.toStringAsFixed(1)} (${product.reviewCount})',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              priceText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            if (!product.inStock) ...[
              StatusChip(
                level: StatusLevel.warning,
                label: l10n.storeOutOfStock,
              ),
              const SizedBox(height: AppTokens.spaceXs),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Text(
                    l10n.storeAddButton,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ] else if (quantityInCart <= 0)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  key: ValueKey('store_add_${product.id}'),
                  onPressed: onAdd,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: Text(
                    l10n.storeAddButton,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            else
              _CardQuantityStepper(
                key: ValueKey('store_stepper_${product.id}'),
                quantity: quantityInCart,
                onDecrement: onDecrement,
                onIncrement: onIncrement,
              ),
          ],
        ),
      ),
    );
  }
}

class _CardQuantityStepper extends StatelessWidget {
  const _CardQuantityStepper({
    super.key,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
        border: Border.all(color: AppColors.primary, width: 1.4),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onDecrement,
            constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
            padding: EdgeInsets.zero,
            icon: Icon(
              quantity <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
              color: AppColors.primaryDark,
            ),
          ),
          Expanded(
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
            ),
          ),
          IconButton(
            onPressed: onIncrement,
            constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.add_rounded,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}
