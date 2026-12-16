import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/router/onboarding_redirect.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/store/data/local_product_repository.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/store/domain/store_query.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StoreQuery filtering, search, sorting, and sponsored separation', () {
    late List<Product> catalog;

    setUpAll(() async {
      final repo = LocalProductRepository(latencyOverride: Duration.zero);
      catalog = await repo.getAll();
    });

    test('category groups map pesticides together and match fertilizers & seeds', () {
      final pesticidesView = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(category: StoreCategoryFilter.pesticides),
      );
      expect(pesticidesView.gridProducts, isNotEmpty);
      expect(
        pesticidesView.gridProducts.every(
          (p) =>
              p.category == ProductCategory.pesticide ||
              p.category == ProductCategory.fungicide ||
              p.category == ProductCategory.insecticide,
        ),
        isTrue,
      );

      final fertilizersView = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(category: StoreCategoryFilter.fertilizers),
      );
      expect(fertilizersView.gridProducts, isNotEmpty);
      expect(
        fertilizersView.gridProducts
            .every((p) => p.category == ProductCategory.fertilizer),
        isTrue,
      );

      final seedsView = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(category: StoreCategoryFilter.seeds),
      );
      expect(seedsView.gridProducts, isNotEmpty);
      expect(
        seedsView.gridProducts.every((p) => p.category == ProductCategory.seed),
        isTrue,
      );
    });

    test('forMyCropsOnly matches saved profile crop ids', () {
      final view = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(forMyCropsOnly: true),
        myCropIds: const ['rice'],
      );
      expect(view.gridProducts, isNotEmpty);
      expect(
        view.gridProducts.every((p) => p.relatedCropIds.contains('rice')),
        isTrue,
      );
    });

    test('supports English, active ingredient, and Urdu search', () {
      final englishView = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(searchQuery: 'propiconazole'),
      );
      expect(
        englishView.gridProducts.any((p) => p.id == 'prod_propiconazole_25ec'),
        isTrue,
      );

      final urduView = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(searchQuery: 'پھپھوندی'),
      );
      expect(urduView.gridProducts, isNotEmpty);
    });

    test('sorting respects price and rating without sponsored bias', () {
      final lowHigh = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(sort: StoreSortOption.priceLowHigh),
      );
      for (var i = 1; i < lowHigh.gridProducts.length; i++) {
        expect(
          lowHigh.gridProducts[i - 1].pricePkr <=
              lowHigh.gridProducts[i].pricePkr,
          isTrue,
        );
      }

      // First item in natural catalog may or may not be sponsored, and
      // price-low-high must put the lowest price first even if non-sponsored.
      final highLow = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(sort: StoreSortOption.priceHighLow),
      );
      for (var i = 1; i < highLow.gridProducts.length; i++) {
        expect(
          highLow.gridProducts[i - 1].pricePkr >=
              highLow.gridProducts[i].pricePkr,
          isTrue,
        );
      }

      final byRating = StoreQuery.apply(
        catalog,
        filter: const StoreFilterState(sort: StoreSortOption.rating),
      );
      for (var i = 1; i < byRating.gridProducts.length; i++) {
        expect(
          byRating.gridProducts[i - 1].rating >=
              byRating.gridProducts[i].rating,
          isTrue,
        );
      }

      expect(
        byRating.featuredSponsored.every((p) => p.sponsored),
        isTrue,
      );
    });
  });

  group('M4 route redirect rules', () {
    test('allows store/cart/orders when done and blocks when onboarding incomplete', () {
      for (final route in [
        AppRoutes.cart,
        AppRoutes.orders,
        AppRoutes.storeProductPath('prod_propiconazole_25ec'),
        AppRoutes.orderDetailPath('FG-123456'),
      ]) {
        expect(
          resolveOnboardingRedirect(
            location: route,
            step: OnboardingStep.done,
            splashCompleted: true,
          ),
          isNull,
        );
        expect(
          resolveOnboardingRedirect(
            location: route,
            step: OnboardingStep.languageNeeded,
            splashCompleted: true,
          ),
          AppRoutes.language,
        );
      }
    });
  });
}
