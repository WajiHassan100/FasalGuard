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
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/orders/presentation/orders_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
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

class _InstantWeatherRepo implements WeatherRepository {
  _InstantWeatherRepo(this.forecast);

  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    return forecast;
  }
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

  group('Restyled UI smoke tests across 3 languages at 1.3x text scale', () {
    for (final (localeCode, expectedDir) in [
      ('en', TextDirection.ltr),
      ('ur_Latn', TextDirection.ltr),
      ('ur', TextDirection.rtl),
    ]) {
      testWidgets(
        'renders onboarding & completed screens in $localeCode ($expectedDir) without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });

          final errors = <FlutterErrorDetails>[];
          final prevError = FlutterError.onError;
          FlutterError.onError = errors.add;

          try {
            // 1) Fresh install: Splash -> Language -> Login -> Farm Setup
            SharedPreferences.setMockInitialValues({
              AppStorageKeys.preferredLocale: localeCode,
            });
            final freshPrefs = await SharedPreferences.getInstance();
            final freshContainer = ProviderContainer(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(freshPrefs),
                assetJsonLoaderProvider.overrideWithValue(assetLoader),
                firebaseStartupStatusProvider.overrideWithValue(
                  const FirebaseStartupStatus(
                    isInitialized: true,
                    isAnonymousSignedIn: true,
                  ),
                ),
                weatherRepositoryProvider
                    .overrideWithValue(_InstantWeatherRepo(sampleForecast)),
              ],
            );

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: freshContainer,
                child: const FasalGuardApp(),
              ),
            );
            await tester.pump();
            expect(find.byType(LinearProgressIndicator), findsOneWidget);

            await tester.pump(const Duration(milliseconds: 1300));
            await tester.pumpAndSettle();

            // Language screen
            expect(
              Directionality.of(tester.element(find.byType(Scaffold).first)),
              expectedDir,
            );
            expect(errors, isEmpty, reason: 'Language overflow in $localeCode');

            await freshContainer.read(languageChosenProvider.notifier).markChosen();
            freshContainer.read(appRouterProvider).go(AppRoutes.login);
            await tester.pumpAndSettle();

            // Google sign-in onboarding screen
            expect(
              find.byKey(const ValueKey('login_continue_google_button')),
              findsOneWidget,
            );
            expect(
              find.byKey(const ValueKey('login_continue_guest_button')),
              findsOneWidget,
            );
            expect(errors, isEmpty, reason: 'Login overflow in $localeCode');

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            freshContainer.dispose();

            // 2) Completed user: Farm Setup (edit), Home, Tabs, Store, Detail, Cart, Orders
            SharedPreferences.setMockInitialValues({
              AppStorageKeys.languageChosen: true,
              AppStorageKeys.preferredLocale: localeCode,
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
                    .overrideWithValue(_InstantWeatherRepo(sampleForecast)),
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
                    fullName: 'Tariq Mahmood',
                    cityId: 'multan',
                    landAcres: 4.5,
                    crops: const ['wheat', 'cotton'],
                    createdAt: DateTime(2026),
                  ),
                );
            await container.read(cartServiceProvider).addRecommendedForApproval(
                  'prod_propiconazole_25ec',
                  2,
                  'Leaf rust spray window ready',
                  'wheat_leaf_rust',
                );

            final product = (await container.read(catalogProductsProvider.future))
                .firstWhere((p) => p.id == 'prod_propiconazole_25ec');
            await container.read(ordersProvider.notifier).addOrder(
                  Order(
                    id: 'FG-R1TEST',
                    placedAt: DateTime(2026, 12, 17, 9, 0),
                    items: [
                      OrderLineSnapshot(
                        productId: product.id,
                        names: product.names,
                        unitPricePkr: product.pricePkr,
                        quantity: 1,
                        source: CartItemSource.agent,
                        iconKey: product.iconKey,
                      ),
                    ],
                    subtotal: product.pricePkr,
                    deliveryFee: 150,
                    total: product.pricePkr + 150,
                    deliveryAddress: 'Chak 45, Multan',
                    city: 'multan',
                    contactPhoneMasked: '+92 3** *** **67',
                  ),
                );

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: const FasalGuardApp(),
              ),
            );
            await tester.pumpAndSettle();

            final router = container.read(appRouterProvider);
            for (final route in [
              AppRoutes.home,
              AppRoutes.cropDoctor,
              AppRoutes.mandi,
              AppRoutes.store,
              AppRoutes.profile,
              AppRoutes.farmSetup,
              AppRoutes.storeProductPath('prod_propiconazole_25ec'),
              AppRoutes.cart,
              AppRoutes.orders,
              AppRoutes.orderDetailPath('FG-R1TEST'),
            ]) {
              router.go(route);
              await tester.pumpAndSettle();
              expect(
                Directionality.of(tester.element(find.byType(Scaffold).last)),
                expectedDir,
              );
              expect(errors, isEmpty, reason: 'Overflow on $route ($localeCode)');
            }

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            container.dispose();
          } finally {
            FlutterError.onError = prevError;
          }
        },
      );
    }
  });
}
