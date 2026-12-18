import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';

/// Categories available in the FasalGuard Agri-Store.
enum ProductCategory {
  pesticide('pesticide'),
  fungicide('fungicide'),
  insecticide('insecticide'),
  fertilizer('fertilizer'),
  seed('seed');

  const ProductCategory(this.id);

  final String id;

  static ProductCategory fromId(String raw) {
    for (final cat in values) {
      if (cat.id == raw) return cat;
    }
    throw DataUnavailable(
      'Unknown product category: $raw',
      entity: 'product',
      id: raw,
    );
  }
}

/// Agri-Store catalog product record (demo/seed inventory).
@immutable
class Product {
  const Product({
    required this.id,
    required this.names,
    required this.category,
    required this.activeIngredient,
    required this.packSize,
    required this.unit,
    required this.pricePkr,
    required this.rating,
    required this.reviewCount,
    required this.brandName,
    required this.sponsored,
    required this.partnerLabel,
    required this.inStock,
    required this.deliveryDays,
    required this.relatedDiseaseIds,
    required this.relatedCropIds,
    required this.iconKey,
    required this.isDemo,
  });

  factory Product.fromJson(
    Map<String, dynamic> json, {
    bool requireDemoSeed = true,
  }) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const DataUnavailable('Missing product id', entity: 'product');
    }

    final names = LocalizedText.fromJson(
      json['names'],
      entity: 'product',
      id: id,
      fieldName: 'names',
    );

    final rawCategory = json['category'];
    if (rawCategory is! String || rawCategory.trim().isEmpty) {
      throw DataUnavailable('Missing category', entity: 'product', id: id);
    }
    final category = ProductCategory.fromId(rawCategory.trim());

    final rawActiveIngredient = json['activeIngredient'];
    if (rawActiveIngredient != null &&
        (rawActiveIngredient is! String || rawActiveIngredient.trim().isEmpty)) {
      throw DataUnavailable(
        'Invalid activeIngredient',
        entity: 'product',
        id: id,
      );
    }

    final packSize = json['packSize'];
    final unit = json['unit'];
    final pricePkr = json['pricePkr'];
    final rating = json['rating'];
    final reviewCount = json['reviewCount'];
    final brandName = json['brandName'];
    final sponsored = json['sponsored'];
    final rawPartnerLabel = json['partnerLabel'];
    final inStock = json['inStock'];
    final deliveryDays = json['deliveryDays'];
    final rawRelatedDiseases = json['relatedDiseaseIds'];
    final rawRelatedCrops = json['relatedCropIds'];
    final iconKey = json['iconKey'];

    if (packSize is! num || packSize <= 0) {
      throw DataUnavailable('Invalid packSize', entity: 'product', id: id);
    }
    if (unit is! String || unit.trim().isEmpty) {
      throw DataUnavailable('Missing unit', entity: 'product', id: id);
    }
    if (pricePkr is! int || pricePkr <= 0) {
      throw DataUnavailable(
        'Invalid pricePkr (must be > 0)',
        entity: 'product',
        id: id,
      );
    }
    final minRating = requireDemoSeed ? 3.5 : 0.0;
    final maxRating = requireDemoSeed ? 4.9 : 5.0;
    if (rating is! num || rating < minRating || rating > maxRating) {
      throw DataUnavailable('Invalid rating', entity: 'product', id: id);
    }
    if (reviewCount is! int || reviewCount < 0) {
      throw DataUnavailable('Invalid reviewCount', entity: 'product', id: id);
    }
    if (brandName is! String || brandName.trim().isEmpty) {
      throw DataUnavailable('Missing brandName', entity: 'product', id: id);
    }
    if (sponsored is! bool) {
      throw DataUnavailable('Missing sponsored bool', entity: 'product', id: id);
    }

    final LocalizedText? partnerLabel = sponsored
        ? LocalizedText.fromJson(
            rawPartnerLabel,
            entity: 'product',
            id: id,
            fieldName: 'partnerLabel',
          )
        : (rawPartnerLabel == null
            ? null
            : LocalizedText.fromJson(
                rawPartnerLabel,
                entity: 'product',
                id: id,
                fieldName: 'partnerLabel',
              ));

    if (inStock is! bool) {
      throw DataUnavailable('Missing inStock bool', entity: 'product', id: id);
    }
    if (deliveryDays is! int || deliveryDays <= 0) {
      throw DataUnavailable('Invalid deliveryDays', entity: 'product', id: id);
    }
    if (rawRelatedDiseases is! List || rawRelatedCrops is! List) {
      throw DataUnavailable(
        'Invalid relatedDiseaseIds or relatedCropIds',
        entity: 'product',
        id: id,
      );
    }

    final relatedDiseaseIds = rawRelatedDiseases
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    final relatedCropIds = rawRelatedCrops
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    if (relatedDiseaseIds.length != rawRelatedDiseases.length ||
        relatedCropIds.length != rawRelatedCrops.length) {
      throw DataUnavailable(
        'Invalid string entry in related ids',
        entity: 'product',
        id: id,
      );
    }
    if (iconKey is! String || iconKey.trim().isEmpty) {
      throw DataUnavailable('Missing iconKey', entity: 'product', id: id);
    }
    final rawIsDemo = json['isDemo'];
    if (rawIsDemo is! bool || (requireDemoSeed && rawIsDemo != true)) {
      throw DataUnavailable(
        'Invalid or missing product isDemo flag',
        entity: 'product',
        id: id,
      );
    }

    return Product(
      id: id.trim(),
      names: names,
      category: category,
      activeIngredient: (rawActiveIngredient as String?)?.trim(),
      packSize: packSize.toDouble(),
      unit: unit.trim(),
      pricePkr: pricePkr,
      rating: rating.toDouble(),
      reviewCount: reviewCount,
      brandName: brandName.trim(),
      sponsored: sponsored,
      partnerLabel: partnerLabel,
      inStock: inStock,
      deliveryDays: deliveryDays,
      relatedDiseaseIds: List<String>.unmodifiable(relatedDiseaseIds),
      relatedCropIds: List<String>.unmodifiable(relatedCropIds),
      iconKey: iconKey.trim(),
      isDemo: rawIsDemo,
    );
  }

  final String id;
  final LocalizedText names;
  final ProductCategory category;
  final String? activeIngredient;
  final double packSize;
  final String unit;
  final int pricePkr;
  final double rating;
  final int reviewCount;
  final String brandName;
  final bool sponsored;
  final LocalizedText? partnerLabel;
  final bool inStock;
  final int deliveryDays;
  final List<String> relatedDiseaseIds;
  final List<String> relatedCropIds;
  final String iconKey;
  final bool isDemo;
}
