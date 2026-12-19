import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/sponsored_badge.dart';
import '../../domain/product.dart';
import '../../domain/store_rules.dart';
import 'product_visual_tile.dart';

/// Horizontal strip showcasing sponsored verified partner products separately
/// from the main product grid order.
class FeaturedPartnersRow extends StatelessWidget {
  const FeaturedPartnersRow({
    super.key,
    required this.products,
    required this.language,
    required this.cartQuantities,
    required this.onProductTap,
    required this.onAdd,
  });

  final List<Product> products;
  final AppLanguage language;
  final Map<String, int> cartQuantities;
  final ValueChanged<Product> onProductTap;
  final ValueChanged<Product> onAdd;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.storeFeaturedPartners),
        const SizedBox(height: AppTokens.spaceSm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < products.length; i++) ...[
                  SizedBox(
                    width: 260,
                    child: _FeaturedPartnerCard(
                      product: products[i],
                      language: language,
                      quantityInCart: cartQuantities[products[i].id] ?? 0,
                      onTap: () => onProductTap(products[i]),
                      onAdd: () => onAdd(products[i]),
                      theme: theme,
                    ),
                  ),
                  if (i < products.length - 1)
                    const SizedBox(width: AppTokens.spaceSm + 4),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FeaturedPartnerCard extends StatelessWidget {
  const _FeaturedPartnerCard({
    required this.product,
    required this.language,
    required this.quantityInCart,
    required this.onTap,
    required this.onAdd,
    required this.theme,
  });

  final Product product;
  final AppLanguage language;
  final int quantityInCart;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final partnerText =
        product.partnerLabel?.resolve(language) ?? product.brandName;
    final priceText = l10n.pricePkr(StoreRules.formatNumber(product.pricePkr));

    return AppCard.tinted(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      backgroundColor: AppColors.accentSoft.withValues(alpha: 0.34),
      borderColor: AppColors.accent.withValues(alpha: 0.78),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SponsoredBadge(),
          const SizedBox(height: AppTokens.spaceXs + 2),
          Text(
            partnerText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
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
              const SizedBox(width: AppTokens.spaceSm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.names.resolve(language),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ProductVisualTile.formatPackSize(
                        product.packSize,
                        product.unit,
                      ),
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
          const Spacer(),
          const SizedBox(height: AppTokens.spaceSm + 2),
          Text(
            priceText,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.tonal(
              onPressed: product.inStock ? onAdd : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primaryDark,
              ),
              child: Text(
                quantityInCart > 0
                    ? '${l10n.storeAddButton} ($quantityInCart)'
                    : l10n.storeAddButton,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
