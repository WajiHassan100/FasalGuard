import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/seed_validator.dart';
import 'package:fasalguard/features/mandi/data/local_mandi_repository.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/mandi_price_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MandiPriceGenerator & LocalMandiRepository', () {
    test('is deterministic for same inputs and varies across days', () async {
      final bundle = await SeedValidator.loadAndValidate();
      final wheatSeed =
          bundle.mandiSeeds.firstWhere((s) => s.cropId == 'wheat');

      final day1 = DateTime.utc(2026, 12, 16);
      final day2 = DateTime.utc(2026, 12, 17);
      final day5 = DateTime.utc(2026, 12, 21);

      final p1a = MandiPriceGenerator.generatePrice(
        seed: wheatSeed,
        cityId: 'multan',
        date: day1,
      );
      final p1b = MandiPriceGenerator.generatePrice(
        seed: wheatSeed,
        cityId: 'multan',
        date: DateTime(2026, 12, 16, 18, 45),
      );
      final p2 = MandiPriceGenerator.generatePrice(
        seed: wheatSeed,
        cityId: 'multan',
        date: day2,
      );
      final p5 = MandiPriceGenerator.generatePrice(
        seed: wheatSeed,
        cityId: 'multan',
        date: day5,
      );

      expect(p1a, p1b);
      expect({p1a, p2, p5}.length, greaterThan(1));
    });

    test('30-day history has exact length and prices stay within +-25% of base',
        () async {
      final bundle = await SeedValidator.loadAndValidate();
      final repo = LocalMandiRepository(latencyOverride: Duration.zero);
      final asOf = DateTime.utc(2026, 12, 16);

      for (final seed in bundle.mandiSeeds) {
        final history = await repo.getHistory(
          seed.cropId,
          'lahore',
          days: 30,
          asOf: asOf,
        );
        expect(history.points.length, 30);
        expect(history.isDemo, isTrue);

        final minAllowed = (seed.basePricePkr * 0.75).floor();
        final maxAllowed = (seed.basePricePkr * 1.25).ceil();
        for (final point in history.points) {
          expect(point.pricePerMaund, inInclusiveRange(minAllowed, maxAllowed));
          expect(point.isDemo, isTrue);
        }

        // Verify changePct is consistent with today and yesterday prices.
        final todayRate = await repo.getCurrentPrice(
          seed.cropId,
          'lahore',
          asOf: asOf,
        );
        final yesterdayRate = await repo.getCurrentPrice(
          seed.cropId,
          'lahore',
          asOf: asOf.subtract(const Duration(days: 1)),
        );
        final expectedChangePct =
            ((todayRate.pricePerMaund - yesterdayRate.pricePerMaund) /
                    yesterdayRate.pricePerMaund) *
                100.0;
        expect(todayRate.changePct, closeTo(expectedChangePct, 1e-6));
      }
    });

    test('DemoEventController price spike is applied and then cleared',
        () async {
      final container = ProviderContainer(
        overrides: [
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
        ],
      );
      addTearDown(container.dispose);

      final repo = container.read(mandiRepositoryProvider);
      final asOf = DateTime.utc(2026, 12, 16);

      final baseline = await repo.getCurrentPrice('wheat', 'multan', asOf: asOf);
      expect(baseline.isSimulatedSpike, isFalse);
      expect(baseline.isDemo, isTrue);

      container.read(demoEventControllerProvider.notifier).triggerPriceSpike(
            cropId: 'wheat',
            cityId: 'multan',
            pricePerMaund: 4350,
          );

      final spiked = await repo.getCurrentPrice('wheat', 'multan', asOf: asOf);
      expect(spiked.pricePerMaund, 4350);
      expect(spiked.isSimulatedSpike, isTrue);
      expect(spiked.isDemo, isTrue);

      final spikedHistory =
          await repo.getHistory('wheat', 'multan', days: 30, asOf: asOf);
      expect(spikedHistory.points.last.pricePerMaund, 4350);
      expect(spikedHistory.points.last.isSimulatedSpike, isTrue);

      container.read(demoEventControllerProvider.notifier).clearPriceSpike(
            cropId: 'wheat',
            cityId: 'multan',
          );

      final restored = await repo.getCurrentPrice('wheat', 'multan', asOf: asOf);
      expect(restored.pricePerMaund, baseline.pricePerMaund);
      expect(restored.isSimulatedSpike, isFalse);
    });

    test('throws DataUnavailable for unknown crop or city', () async {
      final repo = LocalMandiRepository(latencyOverride: Duration.zero);

      await expectLater(
        repo.getCurrentPrice('unknown_crop', 'multan'),
        throwsA(isA<DataUnavailable>()),
      );
      await expectLater(
        repo.getCurrentPrice('wheat', 'unknown_city'),
        throwsA(isA<DataUnavailable>()),
      );
    });
  });
}
