import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/features/crops/data/local_crop_repository.dart';
import 'package:fasalguard/features/diseases/data/local_disease_repository.dart';
import 'package:fasalguard/features/diseases/data/local_treatment_repository.dart';
import 'package:fasalguard/features/store/data/local_product_repository.dart';
import 'package:fasalguard/features/store/domain/product.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProductRepository', () {
    final repo = LocalProductRepository(latencyOverride: Duration.zero);

    test('filters by category, cropId, sponsoredOnly, and query', () async {
      final fungicides = await repo.getAll(category: ProductCategory.fungicide);
      expect(fungicides, isNotEmpty);
      expect(
        fungicides.every((p) => p.category == ProductCategory.fungicide),
        isTrue,
      );

      final wheatProducts = await repo.getAll(cropId: 'wheat');
      expect(wheatProducts, isNotEmpty);
      expect(
        wheatProducts.every((p) => p.relatedCropIds.contains('wheat')),
        isTrue,
      );

      final sponsored = await repo.getAll(sponsoredOnly: true);
      expect(sponsored.length, greaterThanOrEqualTo(5));
      expect(sponsored.every((p) => p.sponsored && p.partnerLabel != null), isTrue);

      final queried = await repo.getAll(query: 'tricyclazole');
      expect(queried.length, 1);
      expect(queried.first.id, 'prod_tricyclazole_75wp');
    });

    test('getRecommendedForDisease returns linked products', () async {
      final rustProducts =
          await repo.getRecommendedForDisease('wheat_leaf_rust');
      expect(rustProducts, isNotEmpty);
      expect(
        rustProducts.every((p) => p.relatedDiseaseIds.contains('wheat_leaf_rust')),
        isTrue,
      );
    });

    test('throws DataUnavailable for unknown product id', () async {
      await expectLater(
        repo.getById('missing_product_id'),
        throwsA(isA<DataUnavailable>()),
      );
    });
  });

  group('Crop, Disease, and Treatment repositories', () {
    final cropRepo = LocalCropRepository(latencyOverride: Duration.zero);
    final diseaseRepo = LocalDiseaseRepository(latencyOverride: Duration.zero);
    final treatmentRepo =
        LocalTreatmentRepository(latencyOverride: Duration.zero);

    test('getByAiLabel returns null for healthy and unknown', () async {
      expect(await diseaseRepo.getByAiLabel('healthy'), isNull);
      expect(await diseaseRepo.getByAiLabel('unknown'), isNull);

      final found = await diseaseRepo.getByAiLabel('wheat_leaf_rust');
      expect(found?.id, 'wheat_leaf_rust');
    });

    test('throw DataUnavailable for unknown ids across repositories', () async {
      await expectLater(
        cropRepo.getById('no_such_crop'),
        throwsA(isA<DataUnavailable>()),
      );
      await expectLater(
        diseaseRepo.getById('no_such_disease'),
        throwsA(isA<DataUnavailable>()),
      );
      await expectLater(
        diseaseRepo.getByCrop('no_such_crop'),
        throwsA(isA<DataUnavailable>()),
      );
      await expectLater(
        diseaseRepo.getByAiLabel('invented_label'),
        throwsA(isA<DataUnavailable>()),
      );
      await expectLater(
        treatmentRepo.getForDisease('no_such_disease'),
        throwsA(isA<DataUnavailable>()),
      );
    });
  });
}
