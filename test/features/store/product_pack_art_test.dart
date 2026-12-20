import 'dart:convert';
import 'dart:io';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/store/presentation/product_detail_screen.dart';
import 'package:fasalguard/features/store/presentation/widgets/product_pack_art.dart';
import 'package:fasalguard/features/store/presentation/widgets/product_visual_tile.dart';
import 'package:fasalguard/shared/widgets/shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DiskAssetsLoader implements AssetJsonLoader {
  const _DiskAssetsLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

void main() {
  late List<Product> seedProducts;
  late Map<String, Map<String, dynamic>> diskAssets;

  setUpAll(() async {
    final paths = <String>[
      'assets/data/crops.json',
      'assets/data/diseases.json',
      'assets/data/treatments.json',
      'assets/data/products.json',
      'assets/data/mandi_markets.json',
    ];
    diskAssets = <String, Map<String, dynamic>>{};
    for (final p in paths) {
      diskAssets[p] =
          jsonDecode(await File(p).readAsString()) as Map<String, dynamic>;
    }
    final items = diskAssets['assets/data/products.json']!['items'] as List;
    seedProducts = items
        .map((raw) => Product.fromJson(raw as Map<String, dynamic>))
        .toList(growable: false);
  });

  group('ProductPackArt domain mapping & determinism', () {
    test('resolvePackShape maps category and liquid vs dry unit correctly', () {
      expect(
        resolvePackShape(ProductCategory.fungicide, 'ml'),
        PackShape.bottle,
      );
      expect(
        resolvePackShape(ProductCategory.insecticide, 'L'),
        PackShape.bottle,
      );
      expect(
        resolvePackShape(ProductCategory.pesticide, 'litres'),
        PackShape.bottle,
      );
      expect(
        resolvePackShape(ProductCategory.fungicide, 'g'),
        PackShape.pouch,
      );
      expect(
        resolvePackShape(ProductCategory.pesticide, 'kg'),
        PackShape.pouch,
      );
      expect(
        resolvePackShape(ProductCategory.fertilizer, 'kg'),
        PackShape.sack,
      );
      expect(
        resolvePackShape(ProductCategory.seed, 'kg'),
        PackShape.seedPacket,
      );
    });

    test('resolvePackVisualSpec is deterministic for all seed products', () {
      expect(seedProducts.length, greaterThanOrEqualTo(20));

      for (final product in seedProducts) {
        final a = resolvePackVisualSpec(
          productId: product.id,
          category: product.category,
          unit: product.unit,
        );
        final b = resolvePackVisualSpec(
          productId: product.id,
          category: product.category,
          unit: product.unit,
        );
        final dimmed = resolvePackVisualSpec(
          productId: product.id,
          category: product.category,
          unit: product.unit,
          dimmed: true,
        );

        expect(a, equals(b));
        expect(dimmed.primaryColor, isNot(equals(a.primaryColor)));
        expect(dimmed.shape, equals(a.shape));
        expect(dimmed.pattern, equals(a.pattern));
      }
    });

    test('findProductOverrideAssetPath honors webp > png > jpg order', () {
      const id = 'prod_propiconazole_25ec';
      expect(
        findProductOverrideAssetPath(id, <String>{
          'assets/images/products/$id.jpg',
          'assets/images/products/$id.png',
          'assets/images/products/$id.webp',
        }),
        'assets/images/products/$id.webp',
      );
      expect(
        findProductOverrideAssetPath(id, <String>{
          'assets/images/products/$id.jpg',
          'assets/images/products/$id.png',
        }),
        'assets/images/products/$id.png',
      );
      expect(
        findProductOverrideAssetPath(id, <String>{
          'assets/images/products/$id.jpg',
        }),
        'assets/images/products/$id.jpg',
      );
      expect(
        findProductOverrideAssetPath(id, const <String>{
          'assets/images/products/other.png',
        }),
        isNull,
      );
    });

    test(
      'resolveProductPhotoAssetPath maps all 24 seed products to existing bundled WebP studio photos with exact-match priority',
      () {
        final bundledAssets = Directory('assets/images/products')
            .listSync()
            .whereType<File>()
            .map((f) => f.path.replaceAll('\\', '/'))
            .where((p) => p.endsWith('.webp'))
            .toSet();
        expect(bundledAssets.length, greaterThanOrEqualTo(14));

        for (final product in seedProducts) {
          final resolved = resolveProductPhotoAssetPath(product, bundledAssets);
          expect(
            resolved,
            isNotNull,
            reason: '${product.id} must resolve to a bundled studio photo',
          );
          expect(File(resolved!).existsSync(), isTrue);

          final withFakeExact = <String>{
            ...bundledAssets,
            'assets/images/products/${product.id}.png',
          };
          final exactOrWebp =
              resolveProductPhotoAssetPath(product, withFakeExact);
          expect(exactOrWebp, contains(product.id));
          expect(
            resolveProductPhotoAssetPath(product, const <String>{}),
            isNull,
          );
        }
      },
    );
  });

  group('ProductVisualTile override, fallback & multi-locale layout', () {
    setUp(() => ProductAssetManifestCache.resetForTest());

    testWidgets(
      'uses ProductPackArt by default, uses override image when present, and falls back to icon on forceFallback',
      (tester) async {
        final sample = seedProducts.first;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SizedBox(
                width: 140,
                child: ProductVisualTile(
                  iconKey: sample.iconKey,
                  product: sample,
                  overrideAssetKeys: const <String>{},
                ),
              ),
            ),
          ),
        );
        expect(
          find.byKey(ValueKey('product_pack_art_${sample.id}')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('product_icon_fallback_${sample.iconKey}')),
          findsNothing,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SizedBox(
                width: 140,
                child: ProductVisualTile(
                  iconKey: sample.iconKey,
                  product: sample,
                  overrideAssetKeys: <String>{
                    'assets/images/products/${sample.id}.png',
                  },
                  overrideImageBuilder: (_, assetPath) => ColoredBox(
                    key: ValueKey('override_rendered_$assetPath'),
                    color: Colors.green,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          find.byKey(
            ValueKey('override_rendered_assets/images/products/${sample.id}.png'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('product_pack_art_${sample.id}')),
          findsNothing,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SizedBox(
                width: 140,
                child: ProductVisualTile(
                  iconKey: sample.iconKey,
                  product: sample,
                  forceIconFallback: true,
                  overrideAssetKeys: const <String>{},
                ),
              ),
            ),
          ),
        );
        expect(
          find.byKey(ValueKey('product_icon_fallback_${sample.iconKey}')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('product_pack_art_${sample.id}')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'long product names fit without overflow in en, ur RTL & ur_Latn at 1.3x scale',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prev = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          prev?.call(details);
        };
        addTearDown(() => FlutterError.onError = prev);

        const longProduct = Product(
          id: 'prod_long_name_test',
          names: LocalizedText(
            en: 'Ultra Broad Spectrum Systemic Fungicide Concentrate Max Formula',
            ur: 'الٹرا براڈ اسپیکٹرم سسٹمک پھپھوندی کش زرعی دوا اسپیشل پیک فارمولا',
            urLatn:
                'Ultra Broad Spectrum Systemic Phaphoondi Kash Zarai Dawa Special Pack',
          ),
          category: ProductCategory.fungicide,
          activeIngredient: 'Azoxystrobin + Tebuconazole Special Suspension',
          packSize: 1000,
          unit: 'ml',
          pricePkr: 3450,
          rating: 4.7,
          reviewCount: 42,
          brandName: 'Sabz Kisan Agro Chemicals International',
          sponsored: false,
          partnerLabel: null,
          inStock: true,
          deliveryDays: 2,
          relatedDiseaseIds: <String>[],
          relatedCropIds: <String>[],
          iconKey: 'fungicide',
          isDemo: true,
        );

        for (final lang in AppLanguage.values) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
                locale: lang.locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (_, child) => Directionality(
                  textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                  child: child!,
                ),
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 148,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ProductVisualTile(
                            iconKey: longProduct.iconKey,
                            product: longProduct,
                            language: lang,
                            height: 108,
                            overrideAssetKeys: const <String>{},
                          ),
                          const SizedBox(height: 12),
                          ProductVisualTile(
                            iconKey: longProduct.iconKey,
                            product: longProduct,
                            language: lang,
                            width: 148,
                            height: 148,
                            largeStudio: true,
                            overrideAssetKeys: const <String>{},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(
            find.byKey(ValueKey('product_pack_art_${longProduct.id}')),
            findsNWidgets(2),
          );
        }

        expect(errors, isEmpty);
      },
    );

    testWidgets(
      'ProductDetailScreen displays pack art and localized illustration caption across all locales',
      (tester) async {
        final target = seedProducts.first;
        for (final lang in AppLanguage.values) {
          SharedPreferences.setMockInitialValues(<String, Object>{
            AppStorageKeys.preferredLocale: lang.storageCode,
          });
          final prefs = await SharedPreferences.getInstance();
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              firebaseFirestoreProvider.overrideWithValue(null),
              assetJsonLoaderProvider.overrideWithValue(
                _DiskAssetsLoader(diskAssets),
              ),
              dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
            ],
          );

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
                locale: lang.locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (_, child) => Directionality(
                  textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                  child: child!,
                ),
                home: ProductDetailScreen(productId: target.id),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(ValueKey('product_photo_${target.id}')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('product_detail_pack_caption')),
            findsOneWidget,
          );
          final expectedSnippet = switch (lang) {
            AppLanguage.english => 'Representative image',
            AppLanguage.urdu => 'نمائندہ تصویر',
            AppLanguage.romanUrdu => 'Numainda tasveer',
          };
          expect(
            find.textContaining(expectedSnippet),
            findsOneWidget,
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          container.dispose();
        }
      },
    );

    testWidgets(
      'All EmptyIllustrationKind values render inside EmptyStateCard cleanly at 360x640 1.3x',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prev = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          prev?.call(details);
        };
        addTearDown(() => FlutterError.onError = prev);

        for (final lang in AppLanguage.values) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
                locale: lang.locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (_, child) => Directionality(
                  textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                  child: child!,
                ),
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final kind in EmptyIllustrationKind.values) ...[
                          EmptyStateCard(
                            icon: Icons.info_outline_rounded,
                            illustration: kind,
                            title: 'Empty ${kind.name}',
                            subtitle: 'Helpful guidance for ${kind.name}',
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(find.byType(EmptyStateIllustration), findsNWidgets(7));
        }

        expect(errors, isEmpty);
      },
    );
  });
}
