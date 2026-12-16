import 'package:flutter/foundation.dart';

import 'product.dart';

/// UI category chip groups for browsing the Agri-Store.
enum StoreCategoryFilter {
  all,
  pesticides,
  fertilizers,
  seeds;

  bool matches(ProductCategory category) {
    return switch (this) {
      StoreCategoryFilter.all => true,
      StoreCategoryFilter.pesticides =>
        category == ProductCategory.pesticide ||
            category == ProductCategory.fungicide ||
            category == ProductCategory.insecticide,
      StoreCategoryFilter.fertilizers => category == ProductCategory.fertilizer,
      StoreCategoryFilter.seeds => category == ProductCategory.seed,
    };
  }
}

/// Available product sorting modes (never biased by sponsored status).
enum StoreSortOption {
  relevance,
  priceLowHigh,
  priceHighLow,
  rating,
}

/// Result of applying store filters, search, and sorting to the catalog.
@immutable
class StoreCatalogView {
  const StoreCatalogView({
    required this.gridProducts,
    required this.featuredSponsored,
  });

  /// All matching products for the main 2-column grid, unaffected by sponsored status.
  final List<Product> gridProducts;

  /// Subset of [gridProducts] marked as sponsored for the Featured partners row.
  final List<Product> featuredSponsored;
}

/// Immutable filter/search/sort state for the Agri-Store catalog.
@immutable
class StoreFilterState {
  const StoreFilterState({
    this.category = StoreCategoryFilter.all,
    this.forMyCropsOnly = false,
    this.searchQuery = '',
    this.sort = StoreSortOption.relevance,
  });

  final StoreCategoryFilter category;
  final bool forMyCropsOnly;
  final String searchQuery;
  final StoreSortOption sort;

  bool get hasActiveFilters =>
      category != StoreCategoryFilter.all ||
      forMyCropsOnly ||
      searchQuery.trim().isNotEmpty;

  StoreFilterState copyWith({
    StoreCategoryFilter? category,
    bool? forMyCropsOnly,
    String? searchQuery,
    StoreSortOption? sort,
  }) {
    return StoreFilterState(
      category: category ?? this.category,
      forMyCropsOnly: forMyCropsOnly ?? this.forMyCropsOnly,
      searchQuery: searchQuery ?? this.searchQuery,
      sort: sort ?? this.sort,
    );
  }
}

/// Pure catalog filtering and sorting helpers (keeps sponsored unbiased).
abstract final class StoreQuery {
  StoreQuery._();

  /// Normalizes English, Roman Urdu, and Urdu keyboard variants for search matching.
  static String normalizeSearchText(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll('\u064A', '\u06CC')
        .replaceAll('\u0643', '\u06A9')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Filters and sorts [catalog] according to [filter] and [myCropIds].
  static StoreCatalogView apply(
    List<Product> catalog, {
    required StoreFilterState filter,
    List<String> myCropIds = const <String>[],
  }) {
    final normalizedQuery = normalizeSearchText(filter.searchQuery);
    final myCropSet = myCropIds.toSet();

    final indexed = <(int, Product)>[];
    for (var i = 0; i < catalog.length; i++) {
      final product = catalog[i];
      if (!filter.category.matches(product.category)) continue;

      if (filter.forMyCropsOnly) {
        final matchesCrop = product.relatedCropIds.any(myCropSet.contains);
        if (!matchesCrop) continue;
      }

      if (normalizedQuery.isNotEmpty) {
        final haystack = normalizeSearchText([
          product.names.en,
          product.names.ur,
          product.names.urLatn,
          if (product.activeIngredient != null) product.activeIngredient!,
        ].join(' '));
        if (!haystack.contains(normalizedQuery)) continue;
      }

      indexed.add((i, product));
    }

    switch (filter.sort) {
      case StoreSortOption.relevance:
        break;
      case StoreSortOption.priceLowHigh:
        indexed.sort((a, b) {
          final cmp = a.$2.pricePkr.compareTo(b.$2.pricePkr);
          return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
        });
      case StoreSortOption.priceHighLow:
        indexed.sort((a, b) {
          final cmp = b.$2.pricePkr.compareTo(a.$2.pricePkr);
          return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
        });
      case StoreSortOption.rating:
        indexed.sort((a, b) {
          final ratingCmp = b.$2.rating.compareTo(a.$2.rating);
          if (ratingCmp != 0) return ratingCmp;
          final reviewsCmp = b.$2.reviewCount.compareTo(a.$2.reviewCount);
          return reviewsCmp != 0 ? reviewsCmp : a.$1.compareTo(b.$1);
        });
    }

    final sortedProducts = List<Product>.unmodifiable(
      indexed.map((entry) => entry.$2),
    );
    final featuredSponsored = List<Product>.unmodifiable(
      sortedProducts.where((product) => product.sponsored),
    );

    return StoreCatalogView(
      gridProducts: sortedProducts,
      featuredSponsored: featuredSponsored,
    );
  }
}
