import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/catalog_origin_provider.dart';
import '../../../core/data/data_providers.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../cart/domain/cart_action_result.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../data/firestore_product_repository.dart';
import '../domain/product.dart';
import '../domain/store_query.dart';
import 'store_providers.dart';
import 'widgets/featured_partners_row.dart';
import 'widgets/store_product_card.dart';

/// Agri-Store browsing screen (Screen 12) with demo inventory, category filters,
/// multilingual search, sort options, and live cart synchronization.
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key});

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(storeFilterProvider).searchQuery;
    _searchController = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAllFilters() {
    _searchController.clear();
    ref.read(storeFilterProvider.notifier).clearFilters();
  }

  Future<void> _addToCart(Product product) async {
    final result = await ref.read(cartProvider.notifier).add(product.id);
    if (!mounted) return;
    _showCartFeedback(result);
  }

  Future<void> _updateQuantity(Product product, int nextQty) async {
    final notifier = ref.read(cartProvider.notifier);
    final result = await notifier.setQuantity(product.id, nextQty);
    if (!mounted) return;
    _showCartFeedback(result);
  }

  void _showCartFeedback(CartActionResult result) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    switch (result.status) {
      case CartActionStatus.maxReached:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.storeMaxQtyReached)));
      case CartActionStatus.removed:
        messenger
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
      case CartActionStatus.outOfStock:
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.storeOutOfStock)));
      case CartActionStatus.added:
      case CartActionStatus.updated:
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
    final filter = ref.watch(storeFilterProvider);
    final catalogAsync = ref.watch(storeCatalogViewProvider);
    final productsOrigin = ref.watch(
      catalogOriginProvider.select((s) => s.products ?? s.overall),
    );
    final cartItems = ref.watch(cartProvider);
    final cartCount = ref.watch(cartCountProvider);
    final profile = ref.watch(farmProfileProvider);
    final hasProfileCrops = profile != null && profile.crops.isNotEmpty;

    final cartQuantities = <String, int>{
      for (final item in cartItems) item.productId: item.quantity,
    };

    return Scaffold(
      appBar: FasalAppBar.shell(
        title: l10n.agriStoreTitle,
        actions: [
          IconButton(
            key: const ValueKey('store_orders_button'),
            tooltip: l10n.storeMyOrdersTooltip,
            onPressed: () => context.push(AppRoutes.orders),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          IconButton(
            key: const ValueKey('store_cart_button'),
            tooltip: l10n.storeCartTooltip,
            onPressed: () => context.push(AppRoutes.cart),
            icon: Badge(
              backgroundColor: AppColors.accent,
              textColor: AppColors.textPrimary,
              isLabelVisible: cartCount > 0,
              label: Text(
                '$cartCount',
                key: const ValueKey('store_cart_badge'),
              ),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          const SizedBox(width: AppTokens.spaceXs),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final repo = ref.read(productRepositoryProvider);
          if (repo is FirestoreProductRepository) {
            repo.invalidateCache();
          }
          ref.invalidate(catalogProductsProvider);
          await ref.read(catalogProductsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceSm,
                AppTokens.spaceMd,
                AppTokens.spaceSm,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DataOriginBadge(
                        key: const ValueKey('store_data_origin_badge'),
                        origin: productsOrigin,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceXs + 2),
                    DemoDataLabel(label: l10n.storeDemoStrip),
                    const SizedBox(height: AppTokens.spaceMd),
                    TextField(
                      key: const ValueKey('store_search_field'),
                      controller: _searchController,
                      onChanged: (value) => ref
                          .read(storeFilterProvider.notifier)
                          .setSearchQuery(value),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: l10n.storeSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: filter.searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: l10n.storeClearFilters,
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(storeFilterProvider.notifier)
                                      .setSearchQuery('');
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm + 4),
                    _StoreFilterBar(
                      filter: filter,
                      hasProfileCrops: hasProfileCrops,
                      onCategoryChanged: (cat) => ref
                          .read(storeFilterProvider.notifier)
                          .setCategory(cat),
                      onToggleMyCrops: () => ref
                          .read(storeFilterProvider.notifier)
                          .toggleForMyCrops(),
                      onSortChanged: (sort) =>
                          ref.read(storeFilterProvider.notifier).setSort(sort),
                    ),
                  ],
                ),
              ),
            ),
            ...catalogAsync.when(
              loading: () => const [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppTokens.spaceMd,
                    AppTokens.spaceSm,
                    AppTokens.spaceMd,
                    108,
                  ),
                  sliver: SliverToBoxAdapter(child: _StoreLoadingSkeleton()),
                ),
              ],
              error: (_, _) => [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.spaceMd,
                    AppTokens.spaceMd,
                    AppTokens.spaceMd,
                    108,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _StoreErrorCard(
                      onRetry: () {
                        final repo = ref.read(productRepositoryProvider);
                        if (repo is FirestoreProductRepository) {
                          repo.invalidateCache();
                        }
                        ref.invalidate(catalogProductsProvider);
                      },
                    ),
                  ),
                ),
              ],
              data: (view) => [
                if (view.featuredSponsored.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.spaceMd,
                      AppTokens.spaceSm,
                      AppTokens.spaceMd,
                      AppTokens.spaceMd,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: FeaturedPartnersRow(
                        products: view.featuredSponsored,
                        language: language,
                        cartQuantities: cartQuantities,
                        onProductTap: (product) => context.push(
                          AppRoutes.storeProductPath(product.id),
                        ),
                        onAdd: _addToCart,
                      ),
                    ),
                  ),
                if (view.gridProducts.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.spaceMd,
                      AppTokens.spaceMd,
                      AppTokens.spaceMd,
                      108,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _StoreEmptyCard(
                        hasActiveFilters: filter.hasActiveFilters,
                        onClearFilters: _clearAllFilters,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.spaceMd,
                      AppTokens.spaceXs,
                      AppTokens.spaceMd,
                      108,
                    ),
                    sliver: SliverList.builder(
                      itemCount: (view.gridProducts.length + 1) ~/ 2,
                      itemBuilder: (context, rowIndex) {
                        final firstIndex = rowIndex * 2;
                        final secondIndex = firstIndex + 1;
                        final firstProduct = view.gridProducts[firstIndex];
                        final secondProduct =
                            secondIndex < view.gridProducts.length
                                ? view.gridProducts[secondIndex]
                                : null;

                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppTokens.spaceSm + 4),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: StoreProductCard(
                                    product: firstProduct,
                                    language: language,
                                    quantityInCart:
                                        cartQuantities[firstProduct.id] ?? 0,
                                    onTap: () => context.push(
                                      AppRoutes.storeProductPath(
                                        firstProduct.id,
                                      ),
                                    ),
                                    onAdd: () => _addToCart(firstProduct),
                                    onDecrement: () => _updateQuantity(
                                      firstProduct,
                                      (cartQuantities[firstProduct.id] ?? 1) -
                                          1,
                                    ),
                                    onIncrement: () => _updateQuantity(
                                      firstProduct,
                                      (cartQuantities[firstProduct.id] ?? 0) +
                                          1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppTokens.spaceSm + 4),
                                Expanded(
                                  child: secondProduct == null
                                      ? const SizedBox.shrink()
                                      : StoreProductCard(
                                          product: secondProduct,
                                          language: language,
                                          quantityInCart:
                                              cartQuantities[secondProduct.id] ??
                                                  0,
                                          onTap: () => context.push(
                                            AppRoutes.storeProductPath(
                                              secondProduct.id,
                                            ),
                                          ),
                                          onAdd: () =>
                                              _addToCart(secondProduct),
                                          onDecrement: () => _updateQuantity(
                                            secondProduct,
                                            (cartQuantities[secondProduct.id] ??
                                                    1) -
                                                1,
                                          ),
                                          onIncrement: () => _updateQuantity(
                                            secondProduct,
                                            (cartQuantities[secondProduct.id] ??
                                                    0) +
                                                1,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreFilterBar extends StatelessWidget {
  const _StoreFilterBar({
    required this.filter,
    required this.hasProfileCrops,
    required this.onCategoryChanged,
    required this.onToggleMyCrops,
    required this.onSortChanged,
  });

  final StoreFilterState filter;
  final bool hasProfileCrops;
  final ValueChanged<StoreCategoryFilter> onCategoryChanged;
  final VoidCallback onToggleMyCrops;
  final ValueChanged<StoreSortOption> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final categories = <(StoreCategoryFilter, String)>[
      (StoreCategoryFilter.all, l10n.storeCategoryAll),
      (StoreCategoryFilter.pesticides, l10n.storeCategoryPesticides),
      (StoreCategoryFilter.fertilizers, l10n.storeCategoryFertilizers),
      (StoreCategoryFilter.seeds, l10n.storeCategorySeeds),
    ];

    final sortLabel = switch (filter.sort) {
      StoreSortOption.relevance => l10n.storeSortLabel,
      StoreSortOption.priceLowHigh => l10n.storeSortPriceLowHigh,
      StoreSortOption.priceHighLow => l10n.storeSortPriceHighLow,
      StoreSortOption.rating => l10n.storeSortRating,
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final (cat, label) in categories) ...[
            ChoiceChip(
              key: ValueKey('store_cat_${cat.name}'),
              label: Text(label),
              selected: filter.category == cat,
              onSelected: (_) => onCategoryChanged(cat),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
            const SizedBox(width: AppTokens.spaceSm),
          ],
          FilterChip(
            key: const ValueKey('store_filter_my_crops'),
            label: Text(l10n.storeForMyCrops),
            selected: filter.forMyCropsOnly,
            onSelected: hasProfileCrops ? (_) => onToggleMyCrops() : null,
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
          const SizedBox(width: AppTokens.spaceSm),
          PopupMenuButton<StoreSortOption>(
            key: const ValueKey('store_sort_menu'),
            initialValue: filter.sort,
            onSelected: onSortChanged,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: StoreSortOption.relevance,
                child: Text(l10n.storeSortRelevance),
              ),
              PopupMenuItem(
                value: StoreSortOption.priceLowHigh,
                child: Text(l10n.storeSortPriceLowHigh),
              ),
              PopupMenuItem(
                value: StoreSortOption.priceHighLow,
                child: Text(l10n.storeSortPriceHighLow),
              ),
              PopupMenuItem(
                value: StoreSortOption.rating,
                child: Text(l10n.storeSortRating),
              ),
            ],
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                border: Border.all(
                  color: filter.sort == StoreSortOption.relevance
                      ? AppColors.border
                      : AppColors.primary,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort_rounded, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    sortLabel,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreLoadingSkeleton extends StatelessWidget {
  const _StoreLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget box(double height) => Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surfaceTint,
            borderRadius: BorderRadius.circular(AppTokens.cardRadius),
          ),
        );

    return Column(
      children: [
        box(130),
        const SizedBox(height: AppTokens.spaceMd),
        Row(
          children: [
            Expanded(child: box(220)),
            const SizedBox(width: AppTokens.spaceSm + 4),
            Expanded(child: box(220)),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSm + 4),
        Row(
          children: [
            Expanded(child: box(220)),
            const SizedBox(width: AppTokens.spaceSm + 4),
            Expanded(child: box(220)),
          ],
        ),
      ],
    );
  }
}

class _StoreErrorCard extends StatelessWidget {
  const _StoreErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ErrorStateCard(
      icon: Icons.store_mall_directory_outlined,
      message: l10n.storeLoadError,
      retryLabel: l10n.retryLabel,
      onRetry: onRetry,
    );
  }
}

class _StoreEmptyCard extends StatelessWidget {
  const _StoreEmptyCard({
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyStateCard(
      icon: Icons.search_off_rounded,
      illustration: EmptyIllustrationKind.store,
      title: l10n.storeEmptyTitle,
      actionLabel: hasActiveFilters ? l10n.storeClearFilters : null,
      onAction: hasActiveFilters ? onClearFilters : null,
      actionIcon: Icons.filter_alt_off_outlined,
    );
  }
}
