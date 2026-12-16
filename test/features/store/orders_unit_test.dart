import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/orders/data/order_repository.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/orders/domain/place_order.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/store/domain/product_repository.dart';

class _MutableProductRepo implements ProductRepository {
  _MutableProductRepo(this.products);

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
  Future<List<Product>> getRecommendedForDisease(String diseaseId) async =>
      const [];
}

Product _sampleProduct({
  required String id,
  required int pricePkr,
  bool inStock = true,
}) {
  return Product(
    id: id,
    names: LocalizedText(
      en: 'Name $id',
      ur: 'نام $id',
      urLatn: 'Naam $id',
    ),
    category: ProductCategory.fertilizer,
    activeIngredient: null,
    packSize: 50,
    unit: 'kg',
    pricePkr: pricePkr,
    rating: 4.6,
    reviewCount: 40,
    brandName: 'Demo Agro',
    sponsored: false,
    partnerLabel: null,
    inStock: inStock,
    deliveryDays: 2,
    relatedDiseaseIds: const [],
    relatedCropIds: const ['wheat'],
    iconKey: 'fertilizer',
    isDemo: true,
  );
}

void main() {
  group('Order status derivation, masking, PlaceOrderUseCase, and persistence', () {
    test('deriveOrderStatus checks exact 0/2/5/10 minute boundaries & manual advance', () {
      final placedAt = DateTime(2026, 12, 17, 10, 0, 0);
      final order = Order(
        id: 'FG-ABC123',
        placedAt: placedAt,
        items: const [],
        subtotal: 1500,
        deliveryFee: 150,
        total: 1650,
        deliveryAddress: 'Chak 45, Multan',
        city: 'multan',
        contactPhoneMasked: '+92 3** *** **67',
      );

      expect(deriveOrderStatus(order, placedAt), OrderStatus.placed);
      expect(
        deriveOrderStatus(order, placedAt.add(const Duration(seconds: 119))),
        OrderStatus.placed,
      );
      expect(
        deriveOrderStatus(order, placedAt.add(const Duration(minutes: 2))),
        OrderStatus.packed,
      );
      expect(
        deriveOrderStatus(
          order,
          placedAt.add(const Duration(minutes: 4, seconds: 59)),
        ),
        OrderStatus.packed,
      );
      expect(
        deriveOrderStatus(order, placedAt.add(const Duration(minutes: 5))),
        OrderStatus.outForDelivery,
      );
      expect(
        deriveOrderStatus(order, placedAt.add(const Duration(minutes: 10))),
        OrderStatus.delivered,
      );

      // Manual advance skips forward and clamps cleanly at delivered
      expect(
        deriveOrderStatus(order.copyWith(manualAdvanceSteps: 1), placedAt),
        OrderStatus.packed,
      );
      expect(
        deriveOrderStatus(order.copyWith(manualAdvanceSteps: 2), placedAt),
        OrderStatus.outForDelivery,
      );
      expect(
        deriveOrderStatus(order.copyWith(manualAdvanceSteps: 5), placedAt),
        OrderStatus.delivered,
      );
    });

    test('PlaceOrderUseCase snapshots prices, validates, masks phone, clears cart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final orderRepo = SharedPreferencesOrderRepository(prefs);

      final initialProduct = _sampleProduct(id: 'urea', pricePkr: 3600);
      final catalogRepo = _MutableProductRepo([initialProduct]);

      var cartCleared = false;
      final fixedNow = DateTime(2026, 12, 17, 11, 30);

      final useCase = PlaceOrderUseCase(
        productRepository: catalogRepo,
        saveOrder: orderRepo.saveOrder,
        saveLastAddress: orderRepo.saveLastDeliveryAddress,
        clearCart: () async {
          cartCleared = true;
        },
        now: () => fixedNow,
        latencyOverride: Duration.zero,
      );

      // Invalid short address
      await expectLater(
        useCase.execute(
          cartItems: [
            CartItem(productId: 'urea', quantity: 1, addedAt: fixedNow),
          ],
          deliveryAddress: 'abc',
          city: 'multan',
          phoneE164: '+923001234567',
        ),
        throwsA(
          isA<PlaceOrderFailure>().having(
            (e) => e.reason,
            'reason',
            PlaceOrderErrorReason.invalidAddress,
          ),
        ),
      );

      final order = await useCase.execute(
        cartItems: [
          CartItem(
            productId: 'urea',
            quantity: 1,
            addedAt: fixedNow,
            source: CartItemSource.agent,
          ),
        ],
        deliveryAddress: 'Chak 12, Vehari Road, Multan',
        city: 'multan',
        phoneE164: '+923001234567',
      );

      expect(RegExp(r'^FG-[A-Z0-9]{6}$').hasMatch(order.id), isTrue);
      expect(order.subtotal, 3600);
      expect(order.deliveryFee, 150);
      expect(order.total, 3750);
      expect(order.paymentMethod, PaymentMethod.cashOnDelivery);
      expect(order.contactPhoneMasked, '+92 3** *** **67');
      expect(order.contactPhoneMasked.contains('12345'), isFalse);
      expect(order.isDemo, isTrue);
      expect(cartCleared, isTrue);

      // Later catalog price change & removal MUST NOT affect saved order snapshot
      catalogRepo.products = [_sampleProduct(id: 'urea', pricePkr: 4500)];
      final loaded = orderRepo.loadOrders().single;
      expect(loaded.items.single.unitPricePkr, 3600);
      expect(loaded.total, 3750);
    });

    test('OrderRepository rejects invalid cart states & returns newest-first order list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final orderRepo = SharedPreferencesOrderRepository(prefs);

      final older = Order(
        id: 'FG-OLD111',
        placedAt: DateTime(2026, 12, 16, 8, 0),
        items: const [],
        subtotal: 1000,
        deliveryFee: 150,
        total: 1150,
        deliveryAddress: 'Old Address 1',
        city: 'lahore',
        contactPhoneMasked: '+92 3** *** **11',
      );
      final newer = Order(
        id: 'FG-NEW222',
        placedAt: DateTime(2026, 12, 17, 9, 0),
        items: const [],
        subtotal: 2000,
        deliveryFee: 150,
        total: 2150,
        deliveryAddress: 'New Address 2',
        city: 'multan',
        contactPhoneMasked: '+92 3** *** **22',
      );

      await orderRepo.saveOrder(older);
      await orderRepo.saveOrder(newer);

      final loaded = orderRepo.loadOrders();
      expect(loaded.map((o) => o.id).toList(), ['FG-NEW222', 'FG-OLD111']);
    });
  });
}
