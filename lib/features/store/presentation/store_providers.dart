import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../crops/domain/crop.dart';
import '../../diseases/domain/disease.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../domain/product.dart';
import '../domain/store_query.dart';

/// Holds current UI filter, search query, and sort state for the Agri-Store.
class StoreFilterNotifier extends Notifier<StoreFilterState> {
  @override
  StoreFilterState build() => const StoreFilterState();

  void setCategory(StoreCategoryFilter category) {
    state = state.copyWith(category: category);
  }

  void toggleForMyCrops() {
    state = state.copyWith(forMyCropsOnly: !state.forMyCropsOnly);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSort(StoreSortOption sort) {
    state = state.copyWith(sort: sort);
  }

  void clearFilters() {
    state = StoreFilterState(sort: state.sort);
  }
}

final storeFilterProvider =
    NotifierProvider<StoreFilterNotifier, StoreFilterState>(
  StoreFilterNotifier.new,
);

/// Reactive filtered and sorted Agri-Store catalog view.
final storeCatalogViewProvider = Provider<AsyncValue<StoreCatalogView>>((ref) {
  final filter = ref.watch(storeFilterProvider);
  final profile = ref.watch(farmProfileProvider);
  final myCropIds = profile?.crops ?? const <String>[];

  return ref.watch(catalogProductsProvider).whenData(
        (catalog) => StoreQuery.apply(
          catalog,
          filter: filter,
          myCropIds: myCropIds,
        ),
      );
});

/// Product detail view model including localized related crops and diseases.
@immutable
class ProductDetailData {
  const ProductDetailData({
    required this.product,
    required this.relatedCrops,
    required this.relatedDiseases,
  });

  final Product product;
  final List<Crop> relatedCrops;
  final List<Disease> relatedDiseases;
}

/// Loads full detail metadata for a single product by id.
final productDetailProvider = FutureProvider.family<ProductDetailData, String>(
  (ref, productId) async {
    final productRepo = ref.watch(productRepositoryProvider);
    final cropRepo = ref.watch(cropRepositoryProvider);
    final diseaseRepo = ref.watch(diseaseRepositoryProvider);

    final product = await productRepo.getById(productId);
    final allCrops = await cropRepo.getAll();
    final cropById = <String, Crop>{
      for (final crop in allCrops) crop.id: crop,
    };

    final relatedCrops = <Crop>[
      for (final cropId in product.relatedCropIds)
        if (cropById.containsKey(cropId)) cropById[cropId]!,
    ];

    final relatedDiseases = <Disease>[];
    for (final diseaseId in product.relatedDiseaseIds) {
      try {
        relatedDiseases.add(await diseaseRepo.getById(diseaseId));
      } catch (_) {
        // Ignore missing cross-reference cleanly if catalog subsets are used in tests.
      }
    }

    return ProductDetailData(
      product: product,
      relatedCrops: List<Crop>.unmodifiable(relatedCrops),
      relatedDiseases: List<Disease>.unmodifiable(relatedDiseases),
    );
  },
  retry: (_, _) => null,
);
