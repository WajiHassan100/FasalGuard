import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/product.dart';
import 'product_pack_art.dart';

/// Optional asset extensions checked under `assets/images/products/<productId>`.
const List<String> kProductOverrideExtensions = <String>[
  '.webp',
  '.png',
  '.jpg',
];

/// Pure helper locating a bundled image override for [productId] in [assetKeys].
String? findProductOverrideAssetPath(
  String productId,
  Iterable<String> assetKeys,
) {
  final set = assetKeys is Set<String> ? assetKeys : assetKeys.toSet();
  for (final ext in kProductOverrideExtensions) {
    final candidate = 'assets/images/products/$productId$ext';
    if (set.contains(candidate)) return candidate;
  }
  return null;
}

/// Resolves a product photo from [assetKeys], preferring the exact [product.id]
/// asset and falling back to a representative same-category/shape studio photo.
String? resolveProductPhotoAssetPath(
  Product product,
  Iterable<String> assetKeys,
) {
  final set = assetKeys is Set<String> ? assetKeys : assetKeys.toSet();
  final exact = findProductOverrideAssetPath(product.id, set);
  if (exact != null) return exact;

  final shape = resolvePackShape(product.category, product.unit);
  final candidates = switch ((product.category, shape)) {
    (ProductCategory.fungicide, PackShape.bottle) => const <String>[
      'prod_propiconazole_25ec',
      'prod_tebuconazole_25ew',
      'prod_azoxy_difen_sc',
    ],
    (ProductCategory.fungicide, _) => const <String>[
      'prod_sulfur_80wg',
      'prod_tricyclazole_75wp',
    ],
    (ProductCategory.insecticide, PackShape.bottle) => const <String>[
      'prod_pyriproxyfen_10ec',
      'prod_emamectin_19ec',
    ],
    (ProductCategory.insecticide, _) => const <String>[
      'prod_acetamiprid_20sp',
    ],
    (ProductCategory.pesticide, PackShape.bottle) => const <String>[
      'prod_atrazine_38sc',
    ],
    (ProductCategory.pesticide, _) => const <String>[
      'prod_clodinafop_15wp',
      'prod_fipronil_03g',
    ],
    (ProductCategory.fertilizer, _) => const <String>[
      'prod_zinc_sulfate_33',
      'prod_npk_20_20_20',
      'prod_fipronil_03g',
    ],
    (ProductCategory.seed, _) => const <String>[
      'prod_wheat_rust_tolerant_seed',
    ],
  };

  var hash = 0x811c9dc5;
  for (final code in product.id.codeUnits) {
    hash ^= code;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  final start = hash % candidates.length;
  for (var i = 0; i < candidates.length; i++) {
    final fallbackId = candidates[(start + i) % candidates.length];
    final match = findProductOverrideAssetPath(fallbackId, set);
    if (match != null) return match;
  }
  return null;
}

/// Lightweight process-wide cache for Flutter's generated [AssetManifest].
abstract final class ProductAssetManifestCache {
  static Future<Set<String>>? _cachedAssetsFuture;

  /// Resolves available asset keys once per app run (or empty set if unavailable).
  static Future<Set<String>> loadAssetKeys(AssetBundle bundle) {
    return _cachedAssetsFuture ??= _readManifest(bundle);
  }

  static Future<Set<String>> _readManifest(AssetBundle bundle) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      return manifest.listAssets().toSet();
    } catch (_) {
      return const <String>{};
    }
  }

  /// Resets the in-memory cache (for deterministic unit/widget tests).
  @visibleForTesting
  static void resetForTest() {
    _cachedAssetsFuture = null;
  }
}

/// Single entry point displaying product visuals across Store, Detail, Cart,
/// Orders, Crop Doctor, and Agent/Voice action cards.
///
/// Rendering precedence:
/// 1. Optional bundled override under `assets/images/products/<id>.(webp|png|jpg)`
/// 2. Deterministic code-drawn [ProductPackArt] when [product] metadata exists
/// 3. Soft category gradient + Material [iconKey] fallback (unavailable / forceFallback)
class ProductVisualTile extends StatefulWidget {
  const ProductVisualTile({
    super.key,
    required this.iconKey,
    this.product,
    this.language = AppLanguage.english,
    this.height = 88,
    this.width,
    this.iconSize = 38,
    this.borderRadius = AppTokens.buttonRadius,
    this.dimmed = false,
    this.largeStudio = false,
    this.forceIconFallback = false,
    this.overrideAssetKeys,
    this.overrideImageBuilder,
  });

  final String iconKey;
  final Product? product;
  final AppLanguage language;
  final double height;
  final double? width;
  final double iconSize;
  final double borderRadius;
  final bool dimmed;
  final bool largeStudio;
  final bool forceIconFallback;
  final Iterable<String>? overrideAssetKeys;
  final Widget Function(BuildContext context, String assetPath)?
      overrideImageBuilder;

  static String formatPackSize(double packSize, String unit) {
    final formattedNum = packSize == packSize.roundToDouble()
        ? packSize.round().toString()
        : packSize.toStringAsFixed(1);
    return '$formattedNum $unit';
  }

  @override
  State<ProductVisualTile> createState() => _ProductVisualTileState();
}

class _ProductVisualTileState extends State<ProductVisualTile> {
  String? _resolvedAssetPath;
  bool _assetFailed = false;

  @override
  void initState() {
    super.initState();
    _resolveAssetPathSyncOrAsync();
  }

  @override
  void didUpdateWidget(covariant ProductVisualTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product?.id != widget.product?.id ||
        oldWidget.overrideAssetKeys != widget.overrideAssetKeys) {
      _assetFailed = false;
      _resolveAssetPathSyncOrAsync();
    }
  }

  void _resolveAssetPathSyncOrAsync() {
    final product = widget.product;
    if (product == null || widget.forceIconFallback) {
      _resolvedAssetPath = null;
      return;
    }
    final explicit = widget.overrideAssetKeys;
    if (explicit != null) {
      _resolvedAssetPath = resolveProductPhotoAssetPath(product, explicit);
      return;
    }
    _resolvedAssetPath = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final product = widget.product;
    if (product == null ||
        widget.forceIconFallback ||
        widget.overrideAssetKeys != null) {
      return;
    }
    final bundle = DefaultAssetBundle.of(context);
    ProductAssetManifestCache.loadAssetKeys(bundle).then((keys) {
      if (!mounted || widget.product?.id != product.id) return;
      final match = resolveProductPhotoAssetPath(product, keys);
      if (match != _resolvedAssetPath) {
        setState(() => _resolvedAssetPath = match);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final effectiveKey = product?.iconKey ?? widget.iconKey;

    if (!widget.forceIconFallback &&
        !_assetFailed &&
        _resolvedAssetPath != null) {
      final path = _resolvedAssetPath!;
      final Widget image = widget.overrideImageBuilder != null
          ? widget.overrideImageBuilder!(context, path)
          : Image.asset(
              path,
              key: ValueKey('product_photo_${product?.id ?? path}'),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !_assetFailed) {
                    setState(() => _assetFailed = true);
                  }
                });
                return _buildPackArtOrIcon(product, effectiveKey);
              },
            );
      final radius = BorderRadius.circular(widget.borderRadius);
      final Widget framedPhoto = Container(
        width: widget.width ?? double.infinity,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.studioBackdrop,
          borderRadius: radius,
          border: Border.all(color: AppColors.border.withValues(alpha: 0.45)),
        ),
        clipBehavior: Clip.antiAlias,
        child: image,
      );
      return RepaintBoundary(
        child: widget.dimmed
            ? Opacity(
                opacity: 0.55,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    0.2126, 0.7152, 0.0722, 0, 0, //
                    0.2126, 0.7152, 0.0722, 0, 0, //
                    0.2126, 0.7152, 0.0722, 0, 0, //
                    0, 0, 0, 1, 0, //
                  ]),
                  child: framedPhoto,
                ),
              )
            : framedPhoto,
      );
    }

    return _buildPackArtOrIcon(product, effectiveKey);
  }

  Widget _buildPackArtOrIcon(Product? product, String fallbackIconKey) {
    if (product != null && !widget.forceIconFallback) {
      return ProductPackArt(
        productId: product.id,
        category: product.category,
        unit: product.unit,
        packSizeText: ProductVisualTile.formatPackSize(
          product.packSize,
          product.unit,
        ),
        brandName: product.brandName,
        productName: product.names.resolve(widget.language),
        activeIngredient: product.activeIngredient,
        dimmed: widget.dimmed,
        largeStudio: widget.largeStudio,
        width: widget.width,
        height: widget.height,
        borderRadius: widget.borderRadius,
      );
    }

    return _buildIconFallback(fallbackIconKey);
  }

  Widget _buildIconFallback(String iconKey) {
    final palette = _paletteForIconKey(iconKey);
    final colors = widget.dimmed
        ? <Color>[
            AppColors.surfaceTint,
            AppColors.border.withValues(alpha: 0.45),
          ]
        : palette.colors;

    return Container(
      key: ValueKey('product_icon_fallback_$iconKey'),
      width: widget.width ?? double.infinity,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        palette.icon,
        size: widget.iconSize,
        color: widget.dimmed ? AppColors.textSecondary : palette.iconColor,
      ),
    );
  }
}

class _TilePalette {
  const _TilePalette({
    required this.icon,
    required this.iconColor,
    required this.colors,
  });

  final IconData icon;
  final Color iconColor;
  final List<Color> colors;
}

_TilePalette _paletteForIconKey(String iconKey) {
  return switch (iconKey) {
    'fungicide' => const _TilePalette(
        icon: Icons.shield_outlined,
        iconColor: AppColors.primary,
        colors: AppColors.tileFungicideGradient,
      ),
    'insecticide' => const _TilePalette(
        icon: Icons.pest_control_rounded,
        iconColor: AppColors.tileInsecticideIcon,
        colors: AppColors.tileInsecticideGradient,
      ),
    'pesticide' => const _TilePalette(
        icon: Icons.science_rounded,
        iconColor: AppColors.tilePesticideIcon,
        colors: AppColors.tilePesticideGradient,
      ),
    'fertilizer' => const _TilePalette(
        icon: Icons.eco_rounded,
        iconColor: AppColors.primary,
        colors: AppColors.tileFertilizerGradient,
      ),
    'seed' => const _TilePalette(
        icon: Icons.grass_rounded,
        iconColor: AppColors.soilBrown,
        colors: AppColors.tileSeedGradient,
      ),
    _ => const _TilePalette(
        icon: Icons.inventory_2_outlined,
        iconColor: AppColors.primaryDark,
        colors: [AppColors.surfaceTint, AppColors.primarySoft],
      ),
  };
}
