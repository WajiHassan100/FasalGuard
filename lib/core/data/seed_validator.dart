import '../../features/crops/data/local_crop_repository.dart';
import '../../features/crops/domain/crop.dart';
import '../../features/diseases/data/local_disease_repository.dart';
import '../../features/diseases/data/local_treatment_repository.dart';
import '../../features/diseases/domain/disease.dart';
import '../../features/diseases/domain/treatment.dart';
import '../../features/mandi/data/local_mandi_repository.dart';
import '../../features/mandi/domain/mandi_market.dart';
import '../../features/mandi/domain/mandi_rate.dart';
import '../../features/profile/domain/pakistan_cities.dart';
import '../../features/store/data/local_product_repository.dart';
import '../../features/store/domain/product.dart';
import 'asset_json_loader.dart';
import 'data_unavailable.dart';
import 'demo_data_policy.dart';

/// Validated in-memory snapshot of all bundled seed datasets.
class SeedBundle {
  const SeedBundle({
    required this.crops,
    required this.diseases,
    required this.treatments,
    required this.products,
    required this.mandiSeeds,
    this.mandiMarkets = const [],
  });

  final List<Crop> crops;
  final List<Disease> diseases;
  final List<Treatment> treatments;
  final List<Product> products;
  final List<MandiSeedItem> mandiSeeds;
  final List<MandiMarket> mandiMarkets;

  int get cityCount => PakistanCities.all.length;
}

/// Validates schema, required localizations, and cross-references across all seed assets.
abstract final class SeedValidator {
  /// Loads all six bundled seed files through [loader] and validates every invariant.
  static Future<SeedBundle> loadAndValidate({
    AssetJsonLoader loader = const RootBundleJsonLoader(),
  }) async {
    final cropsRoot = await loader.loadObject(LocalCropRepository.assetPath);
    final diseasesRoot = await loader.loadObject(
      LocalDiseaseRepository.assetPath,
    );
    final treatmentsRoot = await loader.loadObject(
      LocalTreatmentRepository.assetPath,
    );
    final productsRoot = await loader.loadObject(
      LocalProductRepository.assetPath,
    );
    final mandiRoot = await loader.loadObject(LocalMandiRepository.assetPath);
    final mandiMarketsRoot = await loader.loadObject(
      LocalMandiRepository.marketsAssetPath,
    );

    return validateRawRoots(
      cropsRoot: cropsRoot,
      diseasesRoot: diseasesRoot,
      treatmentsRoot: treatmentsRoot,
      productsRoot: productsRoot,
      mandiRoot: mandiRoot,
      mandiMarketsRoot: mandiMarketsRoot,
    );
  }

  /// Validates already-decoded JSON objects for bundled seed files.
  static SeedBundle validateRawRoots({
    required Map<String, dynamic> cropsRoot,
    required Map<String, dynamic> diseasesRoot,
    required Map<String, dynamic> treatmentsRoot,
    required Map<String, dynamic> productsRoot,
    required Map<String, dynamic> mandiRoot,
    Map<String, dynamic>? mandiMarketsRoot,
  }) {
    for (final city in PakistanCities.all) {
      if (city.id.contains('_')) {
        throw DataUnavailable(
          'City id must not contain underscores: ${city.id}',
          entity: 'city',
          id: city.id,
        );
      }
    }

    final crops = _parseCrops(cropsRoot);
    final cropIds = crops.map((c) => c.id).toSet();

    final diseases = _parseDiseases(diseasesRoot, cropIds);
    final diseaseById = {for (final d in diseases) d.id: d};

    final products = _parseProducts(productsRoot, cropIds, diseaseById.keys.toSet());
    final productIds = products.map((p) => p.id).toSet();

    final treatments = _parseTreatments(
      treatmentsRoot,
      diseaseById: diseaseById,
      productIds: productIds,
    );

    final treatedDiseaseIds = treatments.map((t) => t.diseaseId).toSet();
    for (final disease in diseases) {
      if (!treatedDiseaseIds.contains(disease.id)) {
        throw DataUnavailable(
          'Missing treatment for disease: ${disease.id}',
          entity: 'treatment',
          id: disease.id,
        );
      }
    }

    final mandiSeeds = _parseMandiSeeds(mandiRoot, cropIds);
    final mandiMarkets = mandiMarketsRoot != null
        ? _parseMandiMarkets(mandiMarketsRoot)
        : const <MandiMarket>[];

    return SeedBundle(
      crops: List<Crop>.unmodifiable(crops),
      diseases: List<Disease>.unmodifiable(diseases),
      treatments: List<Treatment>.unmodifiable(treatments),
      products: List<Product>.unmodifiable(products),
      mandiSeeds: List<MandiSeedItem>.unmodifiable(mandiSeeds),
      mandiMarkets: List<MandiMarket>.unmodifiable(mandiMarkets),
    );
  }

  static List<Crop> _parseCrops(Map<String, dynamic> root) {
    final raw = DemoDataPolicy.extractItems(
      root,
      assetName: LocalCropRepository.assetPath,
    );
    final seenIds = <String>{};
    final items = <Crop>[];
    for (final json in raw) {
      final crop = Crop.fromJson(json);
      if (crop.id.contains('_')) {
        throw DataUnavailable(
          'Crop id must not contain underscores: ${crop.id}',
          entity: 'crop',
          id: crop.id,
        );
      }
      if (!seenIds.add(crop.id)) {
        throw DataUnavailable(
          'Duplicate crop id: ${crop.id}',
          entity: 'crop',
          id: crop.id,
        );
      }
      items.add(crop);
    }
    return items;
  }

  static List<Disease> _parseDiseases(
    Map<String, dynamic> root,
    Set<String> cropIds,
  ) {
    final raw = DemoDataPolicy.extractItems(
      root,
      assetName: LocalDiseaseRepository.assetPath,
    );
    final seenIds = <String>{};
    final labelsByCrop = <String, Set<String>>{};
    final items = <Disease>[];

    for (final json in raw) {
      final disease = Disease.fromJson(json);
      if (!seenIds.add(disease.id)) {
        throw DataUnavailable(
          'Duplicate disease id: ${disease.id}',
          entity: 'disease',
          id: disease.id,
        );
      }
      if (!cropIds.contains(disease.cropId)) {
        throw DataUnavailable(
          'Disease ${disease.id} references unknown cropId: ${disease.cropId}',
          entity: 'disease',
          id: disease.id,
        );
      }
      final cropLabels = labelsByCrop.putIfAbsent(disease.cropId, () => {});
      if (!cropLabels.add(disease.aiLabel)) {
        throw DataUnavailable(
          'Duplicate aiLabel "${disease.aiLabel}" within crop ${disease.cropId}',
          entity: 'disease',
          id: disease.id,
        );
      }
      items.add(disease);
    }
    return items;
  }

  static List<Product> _parseProducts(
    Map<String, dynamic> root,
    Set<String> cropIds,
    Set<String> diseaseIds,
  ) {
    final raw = DemoDataPolicy.extractItems(
      root,
      assetName: LocalProductRepository.assetPath,
    );
    final seenIds = <String>{};
    final items = <Product>[];

    for (final json in raw) {
      final product = Product.fromJson(json);
      if (!seenIds.add(product.id)) {
        throw DataUnavailable(
          'Duplicate product id: ${product.id}',
          entity: 'product',
          id: product.id,
        );
      }
      for (final cropId in product.relatedCropIds) {
        if (!cropIds.contains(cropId)) {
          throw DataUnavailable(
            'Product ${product.id} references unknown cropId: $cropId',
            entity: 'product',
            id: product.id,
          );
        }
      }
      for (final diseaseId in product.relatedDiseaseIds) {
        if (!diseaseIds.contains(diseaseId)) {
          throw DataUnavailable(
            'Product ${product.id} references unknown diseaseId: $diseaseId',
            entity: 'product',
            id: product.id,
          );
        }
      }
      items.add(product);
    }
    return items;
  }

  static List<Treatment> _parseTreatments(
    Map<String, dynamic> root, {
    required Map<String, Disease> diseaseById,
    required Set<String> productIds,
  }) {
    final raw = DemoDataPolicy.extractItems(
      root,
      assetName: LocalTreatmentRepository.assetPath,
    );
    final seenIds = <String>{};
    final seenDiseases = <String>{};
    final items = <Treatment>[];

    for (final json in raw) {
      final treatment = Treatment.fromJson(json);
      if (!seenIds.add(treatment.id)) {
        throw DataUnavailable(
          'Duplicate treatment id: ${treatment.id}',
          entity: 'treatment',
          id: treatment.id,
        );
      }
      if (!seenDiseases.add(treatment.diseaseId)) {
        throw DataUnavailable(
          'Duplicate treatment for diseaseId: ${treatment.diseaseId}',
          entity: 'treatment',
          id: treatment.id,
        );
      }

      final disease = diseaseById[treatment.diseaseId];
      if (disease == null) {
        throw DataUnavailable(
          'Treatment ${treatment.id} references unknown diseaseId: ${treatment.diseaseId}',
          entity: 'treatment',
          id: treatment.id,
        );
      }

      for (final productId in treatment.medicineProductIds) {
        if (!productIds.contains(productId)) {
          throw DataUnavailable(
            'Treatment ${treatment.id} references unknown productId: $productId',
            entity: 'treatment',
            id: treatment.id,
          );
        }
      }

      if (disease.hasChemicalControl && !treatment.hasChemicalMedicine) {
        throw DataUnavailable(
          'Chemical-control disease ${disease.id} must specify medicine and dosage',
          entity: 'treatment',
          id: treatment.id,
        );
      }
      if (!disease.hasChemicalControl && treatment.medicineProductIds.isNotEmpty) {
        throw DataUnavailable(
          'Non-chemical disease ${disease.id} must not prescribe chemical medicines',
          entity: 'treatment',
          id: treatment.id,
        );
      }
      items.add(treatment);
    }
    return items;
  }

  static List<MandiSeedItem> _parseMandiSeeds(
    Map<String, dynamic> root,
    Set<String> cropIds,
  ) {
    final raw = DemoDataPolicy.extractItems(
      root,
      assetName: LocalMandiRepository.assetPath,
    );
    final seenCrops = <String>{};
    final items = <MandiSeedItem>[];

    for (final json in raw) {
      final seed = MandiSeedItem.fromJson(json);
      if (!seenCrops.add(seed.cropId)) {
        throw DataUnavailable(
          'Duplicate mandi_seed entry for crop: ${seed.cropId}',
          entity: 'mandi_seed',
          id: seed.cropId,
        );
      }
      if (!cropIds.contains(seed.cropId)) {
        throw DataUnavailable(
          'Mandi seed references unknown cropId: ${seed.cropId}',
          entity: 'mandi_seed',
          id: seed.cropId,
        );
      }
      items.add(seed);
    }
    return items;
  }

  static List<MandiMarket> _parseMandiMarkets(Map<String, dynamic> root) {
    final raw = DemoDataPolicy.extractItems(
      root,
      assetName: LocalMandiRepository.marketsAssetPath,
    );
    final seenIds = <String>{};
    final seenCities = <String>{};
    final items = <MandiMarket>[];

    for (final json in raw) {
      final market = MandiMarket.fromJson(json);
      if (!seenIds.add(market.id)) {
        throw DataUnavailable(
          'Duplicate mandi market id: ${market.id}',
          entity: 'mandi_market',
          id: market.id,
        );
      }
      if (PakistanCities.findById(market.cityId) == null) {
        throw DataUnavailable(
          'Mandi market ${market.id} references unknown cityId: ${market.cityId}',
          entity: 'mandi_market',
          id: market.id,
        );
      }
      if (!seenCities.add(market.cityId)) {
        throw DataUnavailable(
          'Duplicate mandi market for city: ${market.cityId}',
          entity: 'mandi_market',
          id: market.id,
        );
      }
      items.add(market);
    }

    for (final city in PakistanCities.all) {
      if (!seenCities.contains(city.id)) {
        throw DataUnavailable(
          'Missing mandi market for city: ${city.id}',
          entity: 'mandi_market',
          id: city.id,
        );
      }
    }
    return items;
  }
}
