import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/demo_data_policy.dart';
import 'package:fasalguard/core/data/seed_validator.dart';
import 'package:fasalguard/features/crops/data/local_crop_repository.dart';
import 'package:fasalguard/features/diseases/data/local_disease_repository.dart';
import 'package:fasalguard/features/diseases/data/local_treatment_repository.dart';
import 'package:fasalguard/features/mandi/data/local_mandi_repository.dart';
import 'package:fasalguard/features/profile/domain/crop_type.dart';
import 'package:fasalguard/features/store/data/local_product_repository.dart';

class _MapAssetLoader implements AssetJsonLoader {
  _MapAssetLoader(this.files);

  final Map<String, Map<String, dynamic>> files;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    final value = files[assetPath];
    if (value == null) {
      throw DataUnavailable('Missing test asset: $assetPath');
    }
    return value;
  }
}

class _ThrowingJsonLoader implements AssetJsonLoader {
  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    throw DataUnavailable('Malformed JSON in $assetPath', entity: assetPath);
  }
}

Future<Map<String, Map<String, dynamic>>> _loadRealMaps() async {
  const loader = RootBundleJsonLoader();
  return {
    LocalCropRepository.assetPath:
        await loader.loadObject(LocalCropRepository.assetPath),
    LocalDiseaseRepository.assetPath:
        await loader.loadObject(LocalDiseaseRepository.assetPath),
    LocalTreatmentRepository.assetPath:
        await loader.loadObject(LocalTreatmentRepository.assetPath),
    LocalProductRepository.assetPath:
        await loader.loadObject(LocalProductRepository.assetPath),
    LocalMandiRepository.assetPath:
        await loader.loadObject(LocalMandiRepository.assetPath),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Bundled seed assets validation', () {
    test('all JSON assets parse and pass SeedValidator', () async {
      final bundle = await SeedValidator.loadAndValidate();

      expect(bundle.crops.length, CropType.values.length);
      expect(bundle.diseases.length, greaterThanOrEqualTo(10));
      expect(bundle.treatments.length, bundle.diseases.length);
      expect(bundle.products.length, greaterThanOrEqualTo(20));
      expect(bundle.mandiSeeds.length, bundle.crops.length);

      // Every crop has at least 2 diseases.
      for (final crop in bundle.crops) {
        final count =
            bundle.diseases.where((d) => d.cropId == crop.id).length;
        expect(count, greaterThanOrEqualTo(2), reason: 'Crop ${crop.id}');
        expect(crop.isDemo, isTrue);
        expect(crop.names.en, isNotEmpty);
        expect(crop.names.ur, isNotEmpty);
        expect(crop.names.urLatn, isNotEmpty);
      }

      // Treatment and disease chemical-control alignment.
      final productIds = bundle.products.map((p) => p.id).toSet();
      final treatmentByDisease = {
        for (final t in bundle.treatments) t.diseaseId: t,
      };
      for (final disease in bundle.diseases) {
        final treatment = treatmentByDisease[disease.id];
        expect(treatment, isNotNull);
        expect(treatment!.verified, isFalse);
        expect(
          treatment.sourceNote,
          DemoDataPolicy.defaultDosageSourceNote,
        );
        expect(disease.names.en, isNotEmpty);
        expect(disease.names.ur, isNotEmpty);
        expect(disease.names.urLatn, isNotEmpty);

        if (disease.hasChemicalControl) {
          expect(treatment.medicineProductIds, isNotEmpty);
          for (final pid in treatment.medicineProductIds) {
            expect(productIds.contains(pid), isTrue);
          }
          expect(treatment.dosagePerAcre, isNotNull);
        } else {
          expect(treatment.medicineProductIds, isEmpty);
          expect(treatment.dosagePerAcre, isNull);
          expect(treatment.culturalAdvice.en, isNotEmpty);
          expect(treatment.culturalAdvice.ur, isNotEmpty);
          expect(treatment.culturalAdvice.urLatn, isNotEmpty);
        }
      }

      // Every product has tri-lingual names and positive PKR price.
      for (final product in bundle.products) {
        expect(product.isDemo, isTrue);
        expect(product.pricePkr, greaterThan(0));
        expect(product.names.en, isNotEmpty);
        expect(product.names.ur, isNotEmpty);
        expect(product.names.urLatn, isNotEmpty);
      }
    });

    test('rejects malformed JSON', () async {
      await expectLater(
        SeedValidator.loadAndValidate(loader: _ThrowingJsonLoader()),
        throwsA(isA<DataUnavailable>()),
      );
    });

    test('rejects duplicate ids', () async {
      final maps = await _loadRealMaps();
      final cropsItems = List<Map<String, dynamic>>.from(
        maps[LocalCropRepository.assetPath]!['items'] as List,
      );
      cropsItems.add(Map<String, dynamic>.from(cropsItems.first));
      maps[LocalCropRepository.assetPath] = {
        ...maps[LocalCropRepository.assetPath]!,
        'items': cropsItems,
      };

      await expectLater(
        SeedValidator.loadAndValidate(loader: _MapAssetLoader(maps)),
        throwsA(isA<DataUnavailable>()),
      );
    });

    test('rejects missing cross-reference in treatment', () async {
      final maps = await _loadRealMaps();
      final treatItems = List<Map<String, dynamic>>.from(
        maps[LocalTreatmentRepository.assetPath]!['items'] as List,
      );
      treatItems[0] = {
        ...treatItems[0],
        'medicineProductIds': ['nonexistent_product_id'],
      };
      maps[LocalTreatmentRepository.assetPath] = {
        ...maps[LocalTreatmentRepository.assetPath]!,
        'items': treatItems,
      };

      await expectLater(
        SeedValidator.loadAndValidate(loader: _MapAssetLoader(maps)),
        throwsA(isA<DataUnavailable>()),
      );
    });

    test('rejects missing ur localization', () async {
      final maps = await _loadRealMaps();
      final prodItems = List<Map<String, dynamic>>.from(
        maps[LocalProductRepository.assetPath]!['items'] as List,
      );
      final first = Map<String, dynamic>.from(prodItems.first);
      final names = Map<String, dynamic>.from(first['names'] as Map);
      names.remove('ur');
      first['names'] = names;
      prodItems[0] = first;
      maps[LocalProductRepository.assetPath] = {
        ...maps[LocalProductRepository.assetPath]!,
        'items': prodItems,
      };

      await expectLater(
        SeedValidator.loadAndValidate(loader: _MapAssetLoader(maps)),
        throwsA(isA<DataUnavailable>()),
      );
    });

    test('rejects product price <= 0', () async {
      final maps = await _loadRealMaps();
      final prodItems = List<Map<String, dynamic>>.from(
        maps[LocalProductRepository.assetPath]!['items'] as List,
      );
      prodItems[0] = {...prodItems[0], 'pricePkr': 0};
      maps[LocalProductRepository.assetPath] = {
        ...maps[LocalProductRepository.assetPath]!,
        'items': prodItems,
      };

      await expectLater(
        SeedValidator.loadAndValidate(loader: _MapAssetLoader(maps)),
        throwsA(isA<DataUnavailable>()),
      );
    });

    test('rejects duplicate aiLabel within same crop', () async {
      final maps = await _loadRealMaps();
      final diseaseItems = List<Map<String, dynamic>>.from(
        maps[LocalDiseaseRepository.assetPath]!['items'] as List,
      );
      diseaseItems[1] = {
        ...diseaseItems[1],
        'aiLabel': diseaseItems[0]['aiLabel'],
      };
      maps[LocalDiseaseRepository.assetPath] = {
        ...maps[LocalDiseaseRepository.assetPath]!,
        'items': diseaseItems,
      };

      await expectLater(
        SeedValidator.loadAndValidate(loader: _MapAssetLoader(maps)),
        throwsA(isA<DataUnavailable>()),
      );
    });

    test('rejects treatment missing sourceNote or verified true', () async {
      final maps = await _loadRealMaps();
      final treatItems = List<Map<String, dynamic>>.from(
        maps[LocalTreatmentRepository.assetPath]!['items'] as List,
      );
      treatItems[0] = {...treatItems[0], 'verified': true};
      maps[LocalTreatmentRepository.assetPath] = {
        ...maps[LocalTreatmentRepository.assetPath]!,
        'items': treatItems,
      };

      await expectLater(
        SeedValidator.loadAndValidate(loader: _MapAssetLoader(maps)),
        throwsA(isA<DataUnavailable>()),
      );
    });
  });
}
