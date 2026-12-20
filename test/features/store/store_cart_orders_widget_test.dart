import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/cart/presentation/cart_screen.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/orders/presentation/orders_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/store/presentation/store_screen.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _FileAssetJsonLoader implements AssetJsonLoader {
  const _FileAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _InstantWeatherRepository implements WeatherRepository {
  _InstantWeatherRepository(this.forecast);

  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    return forecast;
  }
}

Future<ProviderContainer> _createCompletedContainer({
  required WeatherForecast sampleForecast,
  required AssetJsonLoader assetLoader,
  String initialLocale = 'en',
}) async {
  SharedPreferences.setMockInitialValues({
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: initialLocale,
  });
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      assetJsonLoaderProvider.overrideWithValue(assetLoader),
      splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
      firebaseStartupStatusProvider.overrideWithValue(
        const FirebaseStartupStatus(
          isInitialized: true,
          isAnonymousSignedIn: true,
        ),
      ),
      weatherRepositoryProvider
          .overrideWithValue(_InstantWeatherRepository(sampleForecast)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      orderRefreshIntervalProvider
          .overrideWithValue(const Duration(minutes: 10)),
    ],
  );

  await container
      .read(authSessionProvider.notifier)
      .loginWithPhone('+923001234567');
  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Muhammad Bilal',
          cityId: 'multan',
          landAcres: 5.0,
          crops: const ['wheat', 'cotton'],
          createdAt: DateTime(2026),
        ),
      );

  return container;
}

void main() {
  late WeatherForecast sampleForecast;
  late AssetJsonLoader assetLoader;

  setUpAll(() async {
    final raw =
        await File('test/fixtures/open_meteo_sample.json').readAsString();
    sampleForecast = WeatherForecast.fromOpenMeteoJson(
      jsonDecode(raw) as Map<String, dynamic>,
      cityId: 'multan',
      fetchedAt: DateTime.utc(2026, 12, 17, 7, 30),
    );

    final assetPaths = [
      'assets/data/crops.json',
      'assets/data/diseases.json',
      'assets/data/treatments.json',
      'assets/data/products.json',
    ];
    final preloaded = <String, Map<String, dynamic>>{};
    for (final path in assetPaths) {
      preloaded[path] =
          jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
    }
    assetLoader = _FileAssetJsonLoader(preloaded);
  });

  testWidgets('Store grid Add -> stepper & Cart -> COD order -> Tracking stepper', (
    tester,
  ) async {
    final container = await _createCompletedContainer(
      sampleForecast: sampleForecast,
      assetLoader: assetLoader,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate directly to Store tab
    container.read(appRouterProvider).go(AppRoutes.store);
    await tester.pumpAndSettle();

    // Scroll Store grid so Add button for Propiconazole builds & is visible
    final addButton =
        find.byKey(const ValueKey('store_add_prod_propiconazole_25ec'));
    final storeScrollable = find.descendant(
      of: find.descendant(
        of: find.byType(StoreScreen),
        matching: find.byType(CustomScrollView),
      ),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      addButton,
      200,
      scrollable: storeScrollable.first,
    );
    await tester.pumpAndSettle();
    expect(addButton, findsOneWidget);

    await tester.tap(addButton);
    await tester.pumpAndSettle();

    // Button becomes inline quantity stepper and cart badge shows 1
    expect(
      find.byKey(const ValueKey('store_stepper_prod_propiconazole_25ec')),
      findsOneWidget,
    );
    expect(find.text('1'), findsWidgets);
    expect(find.byKey(const ValueKey('store_cart_badge')), findsOneWidget);

    // Go to Cart screen
    await tester.tap(find.byKey(const ValueKey('store_cart_button')));
    await tester.pumpAndSettle();

    // Validation prevents placing order without min 5 chars address
    expect(find.byKey(const ValueKey('cart_validation_reason')), findsOneWidget);
    final placeBtn = find.byKey(const ValueKey('cart_place_order_button'));
    expect(placeBtn, findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('cart_address_field')),
      'Chak 45, Multan',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cart_validation_reason')), findsNothing);

    await tester.tap(placeBtn);
    await tester.pumpAndSettle();

    // Confirmation bottom sheet appears
    expect(find.textContaining('in cash on delivery'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cart_confirm_order_button')));
    await tester.pumpAndSettle();

    // Lands on Order Tracking screen with Placed step & demo skip hidden for non-admin farmers
    expect(find.text('Order placed'), findsOneWidget);
    expect(find.text('Placed'), findsWidgets);
    expect(find.byKey(const ValueKey('order_skip_demo_button')), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('order_current_status_label')))
          .data,
      'Placed',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    container.dispose();
  });

  testWidgets('Store and Cart render in Urdu RTL at 1.3x text scale without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    final errors = <FlutterErrorDetails>[];
    final previousHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };

    try {
      final container = await _createCompletedContainer(
        sampleForecast: sampleForecast,
        assetLoader: assetLoader,
        initialLocale: 'ur',
      );
      addTearDown(container.dispose);

      // Pre-populate an agent cart item so Cart screen exercises all cards in Urdu RTL
      await container.read(cartServiceProvider).addRecommendedForApproval(
            'prod_propiconazole_25ec',
            2,
            'گندم کے پتوں کے زنگ کے لیے تجویز کردہ دوا',
            'wheat_leaf_rust',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      container.read(appRouterProvider).go(AppRoutes.store);
      await tester.pumpAndSettle();

      // Open Product Detail inside shell and verify no overflow
      container
          .read(appRouterProvider)
          .go(AppRoutes.storeProductPath('prod_propiconazole_25ec'));
      await tester.pumpAndSettle();

      // Switch to Cart screen and verify layout + agent banner in Urdu RTL @ 1.3x
      container.read(appRouterProvider).go(AppRoutes.cart);
      await tester.pumpAndSettle();
      expect(find.text('فصل گارڈ ایجنٹ کی تجویز'), findsOneWidget);
      expect(errors, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
    } finally {
      FlutterError.onError = previousHandler;
    }
  });

  testWidgets('Google/guest session shows optional phone field in Cart and places order with or without phone', (
    tester,
  ) async {
    final container = await _createCompletedContainer(
      sampleForecast: sampleForecast,
      assetLoader: assetLoader,
    );
    addTearDown(container.dispose);

    await container.read(authSessionProvider.notifier).updateContactPhone('');
    await container.read(authSessionProvider.notifier).completeGoogleSignIn();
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
            of: find.byType(CartScreen),
            matching: find.byType(ListView),
          ),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('cart_phone_field')),
      200,
      scrollable: cartScrollable,
    );
    expect(find.byKey(const ValueKey('cart_phone_field')), findsOneWidget);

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

    // Invalid phone blocks checkout cleanly with localized feedback.
    await tester.ensureVisible(find.byKey(const ValueKey('cart_phone_field')));
    await tester.enterText(
      find.byKey(const ValueKey('cart_phone_field')),
      '0211234567',
    );
    await tester.pumpAndSettle();
    expect(find.text('Number must start with 3 or 03'), findsWidgets);

    // Clearing optional phone allows placing the COD order cleanly.
    await tester.enterText(
      find.byKey(const ValueKey('cart_phone_field')),
      '',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('cart_place_order_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cart_confirm_order_button')));
    await tester.pumpAndSettle();

    final orders = container.read(ordersProvider);
    expect(orders, hasLength(1));
    expect(orders.first.contactPhoneMasked, isEmpty);

    // Also entering a valid optional phone persists masked contact on next order.
    await container.read(cartProvider.notifier).add('prod_propiconazole_25ec');
    container.read(appRouterProvider).go(AppRoutes.cart);
    await tester.pumpAndSettle();

    final cartScrollable2 = find
        .descendant(
          of: find.descendant(
            of: find.byType(CartScreen),
            matching: find.byType(ListView),
          ),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('cart_phone_field')),
      200,
      scrollable: cartScrollable2,
    );
    await tester.enterText(
      find.byKey(const ValueKey('cart_phone_field')),
      '03001234567',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cart_place_order_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cart_confirm_order_button')));
    await tester.pumpAndSettle();

    final ordersAfter = container.read(ordersProvider);
    expect(ordersAfter, hasLength(2));
    expect(ordersAfter.first.contactPhoneMasked, '+92 3** *** **67');
    expect(container.read(authSessionProvider).phoneE164, '+923001234567');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    container.dispose();
  });
}
