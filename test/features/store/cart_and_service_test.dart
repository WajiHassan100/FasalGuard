import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/cart/domain/cart_action_result.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/store/domain/product_repository.dart';
import 'package:fasalguard/features/store/domain/store_rules.dart';

class _MutableFakeProductRepository implements ProductRepository {
  _MutableFakeProductRepository(this.products);

  List<Product> products;

  @override
  Future<List<Product>> getAll({
    ProductCategory? category,
    String? cropId,
    bool sponsoredOnly = false,
    String? query,
  }) async {
    return products;
  }

  @override
  Future<Product> getById(String id) async {
    for (final p in products) {
      if (p.id == id) return p;
    }
    throw DataUnavailable('Missing $id', entity: 'product', id: id);
  }

  @override
  Future<List<Product>> getRecommendedForDisease(String diseaseId) async {
    return products
        .where((p) => p.relatedDiseaseIds.contains(diseaseId))
        .toList();
  }
}

Product _makeProduct({
  required String id,
  required int pricePkr,
  bool inStock = true,
  ProductCategory category = ProductCategory.fungicide,
}) {
  return Product(
    id: id,
    names: LocalizedText(
      en: 'Product $id',
      ur: 'پراڈکٹ $id',
      urLatn: 'Product $id',
    ),
    category: category,
    activeIngredient: 'TestIngredient',
    packSize: 250,
    unit: 'ml',
    pricePkr: pricePkr,
    rating: 4.5,
    reviewCount: 20,
    brandName: 'Test Brand (Demo)',
    sponsored: false,
    partnerLabel: null,
    inStock: inStock,
    deliveryDays: 2,
    relatedDiseaseIds: const ['wheat_leaf_rust'],
    relatedCropIds: const ['wheat'],
    iconKey: category.id,
    isDemo: true,
  );
}

void main() {
  group('CartNotifier, StoreRules, CartTotals, and CartService', () {
    test('adds, merges same product, enforces max 10 limit, and rejects OOS', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeRepo = _MutableFakeProductRepository([
        _makeProduct(id: 'p1', pricePkr: 1000, inStock: true),
        _makeProduct(id: 'p_oos', pricePkr: 900, inStock: false),
      ]);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productRepositoryProvider.overrideWithValue(fakeRepo),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);

      final r1 = await notifier.add('p1', quantity: 4);
      expect(r1.status, CartActionStatus.added);
      expect(container.read(cartCountProvider), 4);

      final r2 = await notifier.add('p1', quantity: 6);
      expect(r2.status, CartActionStatus.updated);
      expect(container.read(cartCountProvider), 10);

      final r3 = await notifier.add('p1', quantity: 1);
      expect(r3.status, CartActionStatus.maxReached);
      expect(r3.cappedAtMax, isFalse);
      expect(container.read(cartCountProvider), 10);

      final rSet11 = await notifier.setQuantity('p1', 11);
      expect(rSet11.status, CartActionStatus.maxReached);
      expect(container.read(cartCountProvider), 10);

      final rOos = await notifier.add('p_oos', quantity: 1);
      expect(rOos.status, CartActionStatus.outOfStock);
      expect(container.read(cartProvider).length, 1);
    });

    test('remove and undoRemove preserve order, and persists across containers', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeRepo = _MutableFakeProductRepository([
        _makeProduct(id: 'p1', pricePkr: 1000),
        _makeProduct(id: 'p2', pricePkr: 1500),
      ]);

      final c1 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productRepositoryProvider.overrideWithValue(fakeRepo),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(c1.dispose);

      await c1.read(cartProvider.notifier).add('p1', quantity: 2);
      await c1.read(cartProvider.notifier).add('p2', quantity: 1);
      expect(c1.read(cartProvider).map((e) => e.productId).toList(), ['p1', 'p2']);

      final removed = await c1.read(cartProvider.notifier).remove('p1');
      expect(removed.status, CartActionStatus.removed);
      expect(c1.read(cartProvider).map((e) => e.productId).toList(), ['p2']);

      final undone = await c1.read(cartProvider.notifier).undoRemove();
      expect(undone?.status, CartActionStatus.restored);
      expect(c1.read(cartProvider).map((e) => e.productId).toList(), ['p1', 'p2']);

      // Fresh container loads persisted cart from SharedPreferences
      final c2 = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productRepositoryProvider.overrideWithValue(fakeRepo),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(c2.dispose);
      expect(c2.read(cartCountProvider), 3);
      expect(c2.read(cartProvider).map((e) => e.productId).toList(), ['p1', 'p2']);
    });

    test('CartService.addRecommendedForApproval marks agent metadata', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeRepo = _MutableFakeProductRepository([
        _makeProduct(id: 'p_agent', pricePkr: 1450),
      ]);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productRepositoryProvider.overrideWithValue(fakeRepo),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(container.dispose);

      final result = await container
          .read(cartServiceProvider)
          .addRecommendedForApproval(
            'p_agent',
            2,
            'Recommended for wheat leaf rust spray tomorrow morning',
            'wheat_leaf_rust',
          );

      expect(result.status, CartActionStatus.added);
      final item = container.read(cartProvider).single;
      expect(item.source, CartItemSource.agent);
      expect(
        item.agentReason,
        'Recommended for wheat leaf rust spray tomorrow morning',
      );
      expect(item.diseaseId, 'wheat_leaf_rust');
      expect(item.quantity, 2);
    });

    test('free-delivery threshold below, exactly at, and above Rs. 5,000', () {
      expect(StoreRules.deliveryFeeForSubtotal(4999), 150);
      expect(StoreRules.freeDeliveryRemainingFor(4999), 1);

      expect(StoreRules.deliveryFeeForSubtotal(5000), 0);
      expect(StoreRules.freeDeliveryRemainingFor(5000), 0);

      expect(StoreRules.deliveryFeeForSubtotal(6500), 0);
      expect(StoreRules.freeDeliveryRemainingFor(6500), 0);
    });

    test('cartTotalsProvider marks removed catalog items unavailable with no price', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final p1 = _makeProduct(id: 'p1', pricePkr: 1200);
      final pGhost = _makeProduct(id: 'p_deleted', pricePkr: 2000);
      final fakeRepo = _MutableFakeProductRepository([p1, pGhost]);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productRepositoryProvider.overrideWithValue(fakeRepo),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(container.dispose);

      await container.read(cartProvider.notifier).add('p1', quantity: 2);
      await container.read(cartProvider.notifier).add('p_deleted', quantity: 1);

      // Remove p_deleted from catalog and refresh catalog provider
      fakeRepo.products = [p1];
      container.invalidate(catalogProductsProvider);
      await container.read(catalogProductsProvider.future);

      final totals = container.read(cartTotalsProvider).requireValue;
      expect(totals.hasUnavailableItems, isTrue);
      expect(totals.subtotal, 2400);
      expect(totals.deliveryFee, 150);
      expect(totals.total, 2550);
      final ghostLine =
          totals.lines.firstWhere((l) => l.item.productId == 'p_deleted');
      expect(ghostLine.isAvailable, isFalse);
      expect(ghostLine.unitPricePkr, isNull);
      expect(ghostLine.lineTotalPkr, isNull);
    });
  });
}
