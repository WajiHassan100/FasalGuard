import 'dart:math' as math;

import '../../../core/data/data_unavailable.dart';
import 'mandi_rate.dart';

/// Pure deterministic demo mandi price generator seeded by `(cropId, cityId, date)`.
abstract final class MandiPriceGenerator {
  static DateTime normalizeUtcDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  /// Stable 32-bit FNV-1a hash so output is deterministic across runs/platforms.
  static int _fnv1a32(String input) {
    var hash = 0x811c9dc5;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  /// Computes a deterministic daily price in PKR per maund within `+-25%` of base.
  static int generatePrice({
    required MandiSeedItem seed,
    required String cityId,
    required DateTime date,
  }) {
    final cityMultiplier = seed.cityMultipliers[cityId];
    if (cityMultiplier == null) {
      throw DataUnavailable(
        'Missing mandi multiplier for city $cityId',
        entity: 'mandi_seed',
        id: seed.cropId,
      );
    }

    final utcDay = normalizeUtcDay(date);
    final dayIndex = utcDay.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

    final pairHash = _fnv1a32('${seed.cropId}_$cityId');
    final phaseA = (pairHash % 628) / 100.0;
    final phaseB = ((pairHash ~/ 7) % 628) / 100.0;
    final phaseC = ((pairHash ~/ 13) % 628) / 100.0;

    final dailyWave =
        math.sin((dayIndex * 0.37) + phaseA) * 0.6 +
        math.sin((dayIndex * 0.13) + phaseB) * 0.4;
    final cycleTrend = math.sin((dayIndex * 0.05) + phaseC) * seed.trendBias;

    final driftMultiplier =
        (1.0 + (dailyWave * seed.volatility) + cycleTrend).clamp(0.80, 1.20);

    final rawPrice = seed.basePricePkr * cityMultiplier * driftMultiplier;
    final clamped = rawPrice.clamp(
      seed.basePricePkr * 0.75,
      seed.basePricePkr * 1.25,
    );

    final step = seed.basePricePkr >= 1000 ? 5 : 1;
    final rounded = ((clamped / step).round() * step).toInt();
    return rounded.clamp(
      (seed.basePricePkr * 0.75).ceil(),
      (seed.basePricePkr * 1.25).floor(),
    );
  }

  /// Generates a [MandiRate] with `changePct` computed strictly vs yesterday.
  static MandiRate generateRate({
    required MandiSeedItem seed,
    required String cityId,
    required DateTime date,
    int? simulatedSpikePrice,
  }) {
    final today = normalizeUtcDay(date);
    final yesterday = today.subtract(const Duration(days: 1));

    final baselinePrice = generatePrice(
      seed: seed,
      cityId: cityId,
      date: today,
    );
    final yesterdayPrice = generatePrice(
      seed: seed,
      cityId: cityId,
      date: yesterday,
    );

    final effectivePrice = simulatedSpikePrice ?? baselinePrice;
    final changePct = yesterdayPrice == 0
        ? 0.0
        : ((effectivePrice - yesterdayPrice) / yesterdayPrice) * 100.0;

    return MandiRate(
      cropId: seed.cropId,
      cityId: cityId,
      pricePerMaund: effectivePrice,
      asOf: today,
      changePct: changePct,
      isDemo: true,
      isSimulatedSpike: simulatedSpikePrice != null,
    );
  }
}
