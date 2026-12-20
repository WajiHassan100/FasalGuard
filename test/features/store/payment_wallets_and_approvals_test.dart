import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/admin/data/firestore_admin_service.dart';
import 'package:fasalguard/features/admin/presentation/admin_providers.dart';
import 'package:fasalguard/features/admin/presentation/admin_tools_screen.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/orders/data/external_url_launcher.dart';
import 'package:fasalguard/features/orders/data/firestore_order_repository.dart';
import 'package:fasalguard/features/orders/data/order_firestore_mapper.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/orders/domain/payment_accounts.dart';
import 'package:fasalguard/features/orders/domain/payment_verification.dart';
import 'package:fasalguard/features/orders/presentation/order_tracking_screen.dart';
import 'package:fasalguard/features/orders/presentation/orders_providers.dart';
import 'package:fasalguard/features/orders/presentation/widgets/payment_widgets.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/profile/presentation/plan_providers.dart';
import 'package:fasalguard/features/profile/presentation/widgets/plan_comparison_card.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async =>
      assets[assetPath]!;
}

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _FixedOrderTickerNotifier extends OrderTickerNotifier {
  _FixedOrderTickerNotifier(this.fixedNow);
  final DateTime fixedNow;

  @override
  DateTime build() => fixedNow;
}

class _FakeExternalUrlLauncher implements ExternalUrlLauncher {
  bool resultToReturn = true;
  final List<Uri> openedUris = <Uri>[];

  @override
  Future<bool> openUrl(Uri uri) async {
    openedUris.add(uri);
    return resultToReturn;
  }
}

class _StubWeatherRepo implements WeatherRepository {
  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    throw const WeatherUnavailable(WeatherErrorReason.offline);
  }
}

Map<String, Map<String, dynamic>> _loadSeeds() {
  const paths = <String>[
    'assets/data/crops.json',
    'assets/data/diseases.json',
    'assets/data/treatments.json',
    'assets/data/products.json',
    'assets/data/mandi_seed.json',
    'assets/data/mandi_markets.json',
  ];
  return <String, Map<String, dynamic>>{
    for (final path in paths)
      path: jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
  };
}

void main() {
  late Map<String, Map<String, dynamic>> seedAssets;

  setUpAll(() {
    seedAssets = _loadSeeds();
  });

  group('PaymentAccounts, Order models, and asset logo resolution', () {
    test('exposes verified JazzCash, EasyPaisa, and WhatsApp details', () {
      expect(PaymentAccounts.whatsAppWaMeDigits, '923169000344');
      expect(PaymentAccounts.jazzCash.accountTitle, 'Waji ul Hassan');
      expect(PaymentAccounts.jazzCash.accountNumber, '03325361032');
      expect(PaymentAccounts.easyPaisa.accountTitle, 'Ijaz Hussain');
      expect(PaymentAccounts.easyPaisa.accountNumber, '03494758708');

      final order = Order(
        id: 'FG-778899',
        placedAt: DateTime.utc(2026, 12, 20, 8),
        items: const [
          OrderLineSnapshot(
            productId: 'prod_propiconazole_25ec',
            names: LocalizedText(
              en: 'Tilt',
              ur: 'ٹلٹ',
              urLatn: 'Tilt',
            ),
            unitPricePkr: 1500,
            quantity: 1,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 1500,
        deliveryFee: 150,
        total: 1650,
        paymentMethod: PaymentMethod.easyPaisa,
        deliveryAddress: 'Chak 45 NB, Multan',
        city: 'multan',
        contactPhoneMasked: '',
      );

      final uri = PaymentAccounts.buildWhatsAppPaymentUri(
        order: order,
        cityName: 'Multan',
      );
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/923169000344');
      final text = uri.queryParameters['text'] ?? '';
      expect(text, contains('FG-778899'));
      expect(text, contains('Rs. 1650'));
      expect(text, contains('EasyPaisa'));
      expect(text, contains('Ijaz Hussain'));
      expect(text, contains('03494758708'));
      expect(text, contains('Multan'));
    });

    test('manual payment orders stay Placed until admin approves', () {
      final placedAt = DateTime.utc(2026, 12, 20, 8, 0);
      final pendingOrder = Order(
        id: 'FG-WAIT01',
        placedAt: placedAt,
        items: const [],
        subtotal: 1000,
        deliveryFee: 150,
        total: 1150,
        paymentMethod: PaymentMethod.jazzCash,
        deliveryAddress: 'Multan Road',
        city: 'multan',
        contactPhoneMasked: '',
      );

      expect(
        pendingOrder.paymentStatus,
        PaymentVerificationStatus.pendingVerification,
      );
      expect(
        deriveOrderStatus(pendingOrder, placedAt.add(const Duration(minutes: 20))),
        OrderStatus.placed,
      );

      final approvedOrder = pendingOrder.copyWith(
        paymentStatus: PaymentVerificationStatus.approved,
        paymentReviewedAt: placedAt.add(const Duration(minutes: 20)),
        manualAdvanceSteps: 1,
      );
      expect(
        deriveOrderStatus(approvedOrder, placedAt.add(const Duration(minutes: 20))),
        OrderStatus.packed,
      );
    });

    test('resolves bundled real payment logo assets when present and null otherwise', () {
      expect(
        resolvePaymentLogoAssetPath(
          PaymentMethod.jazzCash,
          const {'assets/images/payments/jazzcash.png'},
        ),
        'assets/images/payments/jazzcash.png',
      );
      expect(
        resolvePaymentLogoAssetPath(
          PaymentMethod.easyPaisa,
          const {'assets/images/payments/easypaisa.webp'},
        ),
        'assets/images/payments/easypaisa.webp',
      );
      expect(
        resolvePaymentLogoAssetPath(
          PaymentMethod.jazzCash,
          const {'assets/images/products/prod_propiconazole_25ec.webp'},
        ),
        isNull,
      );
      expect(File('assets/images/payments/jazzcash.png').existsSync(), isTrue);
      expect(File('assets/images/payments/easypaisa.jpg').existsSync(), isTrue);
    });

    test('FirestoreOrderRepository & FirestoreAdminService sync and review payment_verifications', () async {
      final firestore = FakeFirebaseFirestore();
      const farmerUid = 'farmer_uid_1';
      final placedAt = DateTime.utc(2026, 12, 20, 9, 0);

      final orderRepo = FirestoreOrderRepository(
        firestore: firestore,
        readUid: () => farmerUid,
      );
      final walletOrder = Order(
        id: 'FG-JC9911',
        placedAt: placedAt,
        items: const [
          OrderLineSnapshot(
            productId: 'prod_propiconazole_25ec',
            names: LocalizedText(en: 'Tilt', ur: 'ٹلٹ', urLatn: 'Tilt'),
            unitPricePkr: 1500,
            quantity: 2,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 3000,
        deliveryFee: 150,
        total: 3150,
        paymentMethod: PaymentMethod.jazzCash,
        deliveryAddress: 'Chak 10, Multan',
        city: 'multan',
        contactPhoneMasked: '',
      );

      await orderRepo.saveOrder(walletOrder);
      await Future<void>.delayed(Duration.zero);

      final adminService = FirestoreAdminService(firestore: firestore);
      final queue = await adminService.fetchPaymentVerifications();
      expect(queue, hasLength(1));
      expect(queue.single.orderId, 'FG-JC9911');
      expect(queue.single.userUid, farmerUid);
      expect(queue.single.paymentMethod, PaymentMethod.jazzCash);
      expect(
        queue.single.paymentStatus,
        PaymentVerificationStatus.pendingVerification,
      );

      await adminService.reviewPaymentVerification(
        record: queue.single,
        status: PaymentVerificationStatus.approved,
        adminNote: 'Screenshot verified, packing order now.',
        nextOrderSteps: 1,
      );

      final updatedOrderSnap = await firestore
          .doc(FirestorePaths.orderDoc(farmerUid, 'FG-JC9911'))
          .get();
      final updatedOrder = OrderFirestoreMapper.fromFirestore(
        updatedOrderSnap.data()!,
        documentId: 'FG-JC9911',
      );
      expect(updatedOrder, isNotNull);
      expect(updatedOrder!.paymentStatus, PaymentVerificationStatus.approved);
      expect(
        updatedOrder.paymentAdminNote,
        'Screenshot verified, packing order now.',
      );
      expect(updatedOrder.manualAdvanceSteps, 1);
    });
  });

  group('Cart, WhatsApp launch & Admin Approval widget flows', () {
    testWidgets('Cart lets farmer pick JazzCash/EasyPaisa, copy number, place order & open WhatsApp', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>?;
          copiedTexts.add('${args?['text'] ?? ''}');
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.preferredLocale: 'en',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeLauncher = _FakeExternalUrlLauncher();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seedAssets)),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
          weatherRepositoryProvider.overrideWithValue(_StubWeatherRepo()),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          orderRefreshIntervalProvider.overrideWithValue(
            const Duration(minutes: 10),
          ),
          externalUrlLauncherProvider.overrideWithValue(fakeLauncher),
        ],
      );

      await container.read(authSessionProvider.notifier).completeGoogleSignIn();
      await container.read(farmProfileProvider.notifier).saveProfile(
            FarmProfile(
              fullName: 'Hassan Raza',
              cityId: 'multan',
              landAcres: 4.0,
              crops: const ['wheat'],
              createdAt: DateTime(2026),
            ),
          );
      await container.read(cartProvider.notifier).add('prod_propiconazole_25ec');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(appRouterProvider).go(AppRoutes.cart);
      await tester.pumpAndSettle();

      final cartScrollable = find
          .descendant(
            of: find.descendant(
              of: find.byType(Scaffold).last,
              matching: find.byType(ListView),
            ),
            matching: find.byType(Scrollable),
          )
          .first;

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('cart_address_field')),
        200,
        scrollable: cartScrollable,
      );
      await tester.enterText(
        find.byKey(const ValueKey('cart_address_field')),
        'Chak 45 NB, Tehsil Multan',
      );
      await tester.pumpAndSettle();

      // Switch to JazzCash and verify details
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('payment_option_jazzcash')),
        200,
        scrollable: cartScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('payment_option_jazzcash')));
      await tester.pumpAndSettle();
      expect(find.text('Waji ul Hassan'), findsOneWidget);
      expect(find.text('03325361032'), findsOneWidget);

      // Switch to EasyPaisa, copy number, and place order
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('payment_option_easypaisa')),
        200,
        scrollable: cartScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('payment_option_easypaisa')));
      await tester.pumpAndSettle();
      expect(find.text('Ijaz Hussain'), findsOneWidget);
      expect(find.text('03494758708'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('cart_copy_payment_number')),
        200,
        scrollable: cartScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('cart_copy_payment_number')));
      await tester.pumpAndSettle();
      expect(copiedTexts, contains('03494758708'));

      await tester.tap(find.byKey(const ValueKey('cart_place_order_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cart_confirm_order_button')));
      await tester.pumpAndSettle();

      // Order Tracking shows Pending Verification + Send on WhatsApp (03169000344)
      expect(
        find.byKey(const ValueKey('order_payment_status_pendingVerification')),
        findsOneWidget,
      );
      final whatsAppBtn = find.byKey(const ValueKey('order_send_whatsapp_button'));
      await tester.ensureVisible(whatsAppBtn);
      await tester.pumpAndSettle();
      await tester.tap(whatsAppBtn);
      await tester.pumpAndSettle();

      expect(fakeLauncher.openedUris, hasLength(1));
      expect(fakeLauncher.openedUris.single.path, '/923169000344');
      expect(
        fakeLauncher.openedUris.single.queryParameters['text'],
        contains('03494758708'),
      );

      // Verify calm SnackBar fallback when WhatsApp cannot open
      fakeLauncher.resultToReturn = false;
      await tester.tap(whatsAppBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('0316-9000344'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
    });

    testWidgets('Admin approves pending order with update note and farmer Tracking updates cleanly', (
      tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      const farmerUid = 'farmer_order_1';
      const adminUid = 'admin_uid_1';
      final placedAt = DateTime.utc(2026, 12, 20, 7, 30);

      await firestore.doc(FirestorePaths.adminDoc(adminUid)).set({'role': 'admin'});

      final initialOrder = Order(
        id: 'FG-JC2026',
        placedAt: placedAt,
        items: const [
          OrderLineSnapshot(
            productId: 'prod_propiconazole_25ec',
            names: LocalizedText(en: 'Tilt', ur: 'ٹلٹ', urLatn: 'Tilt'),
            unitPricePkr: 1500,
            quantity: 1,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 1500,
        deliveryFee: 150,
        total: 1650,
        paymentMethod: PaymentMethod.jazzCash,
        deliveryAddress: 'Chak 45 NB, Multan',
        city: 'multan',
        contactPhoneMasked: '',
      );

      await firestore
          .doc(FirestorePaths.orderDoc(farmerUid, 'FG-JC2026'))
          .set(OrderFirestoreMapper.toFirestore(initialOrder));
      await firestore
          .doc(FirestorePaths.paymentVerificationDoc('FG-JC2026'))
          .set(
            PaymentVerificationRecord.fromOrder(
              order: initialOrder,
              userUid: farmerUid,
            ).toFirestore(),
          );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final adminContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue(adminUid),
          assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seedAssets)),
          adminRepositoryProvider.overrideWith(
            (ref) => FirestoreAdminService(
              firestore: firestore,
              assetLoader: _DiskAssetJsonLoader(seedAssets),
            ),
          ),
          orderRefreshIntervalProvider.overrideWithValue(
            const Duration(minutes: 10),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: adminContainer,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AdminToolsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('admin_payment_card_FG-JC2026')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('admin_payment_note_FG-JC2026')),
        'Payment confirmed via WhatsApp. Dispatching today.',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('admin_approve_payment_FG-JC2026')),
      );
      await tester.tap(
        find.byKey(const ValueKey('admin_approve_payment_FG-JC2026')),
      );
      await tester.pumpAndSettle();

      // Switch to farmer view and confirm status + admin note appear cleanly
      final farmerContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue(farmerUid),
          assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seedAssets)),
          orderTickerProvider.overrideWith(
            () => _FixedOrderTickerNotifier(placedAt.add(const Duration(seconds: 30))),
          ),
        ],
      );
      await farmerContainer.read(ordersProvider.notifier).reload();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: farmerContainer,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const OrderTrackingScreen(orderId: 'FG-JC2026'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('order_payment_status_approved')),
        findsOneWidget,
      );
      expect(
        find.text('Payment confirmed via WhatsApp. Dispatching today.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('order_current_status_label')))
            .data,
        'Packed',
      );
      expect(
        find.byKey(const ValueKey('order_send_whatsapp_button')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      adminContainer.dispose();
      farmerContainer.dispose();
    });

    testWidgets('Cart wallet card, OrderTracking & Admin Payment Approvals render without overflow in en, ur RTL & ur_Latn at 1.3x', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
        oldHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      final firestore = FakeFirebaseFirestore();
      const adminUid = 'admin_sweep_1';
      const farmerUid = 'farmer_sweep_1';
      final placedAt = DateTime.utc(2026, 12, 20, 8, 0);
      await firestore.doc(FirestorePaths.adminDoc(adminUid)).set({'role': 'admin'});

      final rejectedOrder = Order(
        id: 'FG-SWP01',
        placedAt: placedAt,
        items: const [
          OrderLineSnapshot(
            productId: 'prod_propiconazole_25ec',
            names: LocalizedText(en: 'Tilt', ur: 'ٹلٹ', urLatn: 'Tilt'),
            unitPricePkr: 1500,
            quantity: 1,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 1500,
        deliveryFee: 150,
        total: 1650,
        paymentMethod: PaymentMethod.easyPaisa,
        paymentStatus: PaymentVerificationStatus.rejected,
        paymentAdminNote: 'Screenshot blurred, resend on WhatsApp.',
        paymentReviewedAt: placedAt.add(const Duration(minutes: 5)),
        deliveryAddress: 'Chak 45 NB, Multan',
        city: 'multan',
        contactPhoneMasked: '',
      );

      await firestore
          .doc(FirestorePaths.orderDoc(farmerUid, 'FG-SWP01'))
          .set(OrderFirestoreMapper.toFirestore(rejectedOrder));
      await firestore
          .doc(FirestorePaths.paymentVerificationDoc('FG-SWP01'))
          .set(
            PaymentVerificationRecord.fromOrder(
              order: rejectedOrder,
              userUid: farmerUid,
            ).toFirestore(),
          );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      for (final lang in AppLanguage.values) {
        final adminContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(firestore),
            currentUidProvider.overrideWithValue(adminUid),
            assetJsonLoaderProvider.overrideWithValue(
              _DiskAssetJsonLoader(seedAssets),
            ),
            adminRepositoryProvider.overrideWith(
              (ref) => FirestoreAdminService(
                firestore: firestore,
                assetLoader: _DiskAssetJsonLoader(seedAssets),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: adminContainer,
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: lang.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const AdminToolsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final farmerContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(firestore),
            currentUidProvider.overrideWithValue(farmerUid),
            assetJsonLoaderProvider.overrideWithValue(
              _DiskAssetJsonLoader(seedAssets),
            ),
            orderTickerProvider.overrideWith(
              () => _FixedOrderTickerNotifier(placedAt),
            ),
          ],
        );
        await farmerContainer.read(ordersProvider.notifier).reload();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: farmerContainer,
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: lang.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const OrderTrackingScreen(orderId: 'FG-SWP01'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: lang.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: PaymentAccountInstructionsCard(
                  account: PaymentAccounts.easyPaisa,
                  amountPkr: 1650,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        adminContainer.dispose();
        farmerContainer.dispose();
      }

      final overflows = errors
          .where((e) => e.exceptionAsString().contains('RenderFlex overflowed'))
          .toList();
      expect(overflows, isEmpty);
    });

    testWidgets('Pro upgrade sheet lets farmer pay via JazzCash/EasyPaisa, send WhatsApp, and Admin activates Cloud Pro', (
      tester,
    ) async {
      final firestore = FakeFirebaseFirestore();
      const farmerUid = 'farmer_pro_1';
      const adminUid = 'admin_pro_1';
      final now = DateTime.utc(2026, 12, 20, 10, 0);

      await firestore.doc(FirestorePaths.adminDoc(adminUid)).set({'role': 'admin'});
      await firestore.doc(FirestorePaths.userDoc(farmerUid)).set(<String, dynamic>{
        'schemaVersion': FirestorePaths.schemaVersion,
        'plan': 'free',
        'profile': <String, dynamic>{
          'fullName': 'Tariq Farmer',
          'cityId': 'multan',
          'landAcres': 5.0,
          'crops': const ['wheat'],
          'createdAt': now,
          'updatedAt': now,
          'schemaVersion': FirestorePaths.schemaVersion,
        },
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeLauncher = _FakeExternalUrlLauncher();

      final farmerContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue(farmerUid),
          externalUrlLauncherProvider.overrideWithValue(fakeLauncher),
          assetJsonLoaderProvider.overrideWithValue(
            _DiskAssetJsonLoader(seedAssets),
          ),
        ],
      );
      await farmerContainer.read(farmProfileProvider.notifier).reload();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: farmerContainer,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(
              body: DemoProSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Official bundled images render synchronously on frame 1 (Image widgets present).
      expect(find.byType(Image), findsWidgets);

      // Default JazzCash + switch to EasyPaisa shows official merchant details.
      expect(find.text('Waji ul Hassan'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pro_payment_option_easypaisa')));
      await tester.pumpAndSettle();
      expect(find.text('Ijaz Hussain'), findsOneWidget);
      expect(find.text('03494758708'), findsOneWidget);

      final submitBtn = find.byKey(const ValueKey('pro_submit_whatsapp_button'));
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(fakeLauncher.openedUris, hasLength(1));
      expect(fakeLauncher.openedUris.single.path, '/923169000344');
      expect(
        fakeLauncher.openedUris.single.queryParameters['text'],
        contains('FasalGuard Pro'),
      );
      expect(
        find.byKey(const ValueKey('pro_request_status_banner')),
        findsOneWidget,
      );

      final submittedRecord = farmerContainer.read(proUpgradeRequestProvider);
      expect(submittedRecord, isNotNull);
      expect(submittedRecord!.isProPlan, isTrue);
      expect(submittedRecord.orderId, startsWith('PRO-'));

      // Admin opens AdminToolsScreen, sees Pro request, adds note, and approves Cloud Pro.
      final adminContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue(adminUid),
          assetJsonLoaderProvider.overrideWithValue(
            _DiskAssetJsonLoader(seedAssets),
          ),
          adminRepositoryProvider.overrideWith(
            (ref) => FirestoreAdminService(
              firestore: firestore,
              assetLoader: _DiskAssetJsonLoader(seedAssets),
            ),
          ),
          orderRefreshIntervalProvider.overrideWithValue(
            const Duration(minutes: 10),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: adminContainer,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AdminToolsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(ValueKey('admin_payment_card_${submittedRecord.orderId}')),
        findsOneWidget,
      );
      expect(find.textContaining('Pro Plan Subscription'), findsOneWidget);

      await tester.enterText(
        find.byKey(ValueKey('admin_payment_note_${submittedRecord.orderId}')),
        'Pro plan verified and activated.',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(ValueKey('admin_approve_payment_${submittedRecord.orderId}')),
      );
      await tester.tap(
        find.byKey(ValueKey('admin_approve_payment_${submittedRecord.orderId}')),
      );
      await tester.pumpAndSettle();

      // Reload farmer cloud plan and verify Cloud Pro is active!
      await farmerContainer.read(proUpgradeRequestProvider.notifier).refreshFromCloud();
      expect(farmerContainer.read(effectiveUserPlanProvider).isCloudPro, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      farmerContainer.dispose();
      adminContainer.dispose();
    });
  });
}
