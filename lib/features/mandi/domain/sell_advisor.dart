import 'package:flutter/foundation.dart';

import '../../weather/domain/karachi_time.dart';
import 'mandi_market.dart';
import 'mandi_rate.dart';
import 'price_trend.dart';
import 'sell_rules.dart';

/// Deterministic recommendation produced by [SellAdvisor].
enum SellDecisionType { sellNow, hold, noConclusion }

/// Structured machine-readable reason codes mapped to localized UI copy.
enum SellReason {
  insufficientData,
  staleData,
  invalidInput,
  targetReached,
  nearTargetAndFalling,
  belowTarget,
  trendRising,
  trendFlat,
  trendFalling,
  approachingTarget,
}

/// Higher-paying neighboring mandi market surfaced when uplift meets threshold.
@immutable
class BetterPriceNearby {
  const BetterPriceNearby({
    required this.marketRate,
    required this.priceDeltaPkr,
    required this.upliftPct,
  });

  final MandiMarketRate marketRate;
  final int priceDeltaPkr;
  final double upliftPct;
}

/// Complete, explainable sell-time recommendation.
@immutable
class SellDecision {
  const SellDecision({
    required this.type,
    required this.reasons,
    required this.gapAmount,
    required this.gapPercent,
    required this.trend,
    this.betterPriceNearby,
  });

  final SellDecisionType type;
  final List<SellReason> reasons;

  /// Positive when below target (`targetPrice - currentPrice`), `<= 0` when at/above.
  final int gapAmount;

  /// Percentage gap relative to `targetPrice` (`(target - current) / target * 100`).
  final double gapPercent;

  final PriceTrendResult trend;
  final BetterPriceNearby? betterPriceNearby;
}

/// Pure, rule-based Sell-Time Advisor (no AI, no network, no fabricated values).
abstract final class SellAdvisor {
  static DateTime _dayOnly(DateTime dt) => DateTime.utc(dt.year, dt.month, dt.day);

  static SellDecision evaluate({
    required int currentPrice,
    required int targetPrice,
    required List<MandiHistoryPoint> history,
    List<MandiMarketRate> nearestRates = const [],
    String? localCityId,
    DateTime? asOf,
    bool? isStale,
  }) {
    final sorted = List<MandiHistoryPoint>.of(history)
      ..sort((a, b) => a.date.compareTo(b.date));

    final referenceDay = asOf != null
        ? KarachiTime.karachiDay(asOf)
        : (sorted.isNotEmpty
            ? _dayOnly(sorted.last.date)
            : KarachiTime.karachiDay(DateTime.now()));

    final trend = PriceTrend.compute(sorted, asOf: asOf);
    final betterNearby = (localCityId != null && currentPrice > 0)
        ? findBetterPriceNearby(
            localPricePerMaund: currentPrice,
            marketRates: nearestRates,
            localCityId: localCityId,
          )
        : null;

    if (currentPrice <= 0 || targetPrice <= 0) {
      return SellDecision(
        type: SellDecisionType.noConclusion,
        reasons: const [SellReason.invalidInput],
        gapAmount: 0,
        gapPercent: 0.0,
        trend: trend,
        betterPriceNearby: betterNearby,
      );
    }

    final gapAmount = targetPrice - currentPrice;
    final gapPercent = (gapAmount / targetPrice) * 100.0;

    final latestAgeDays = sorted.isNotEmpty
        ? referenceDay.difference(_dayOnly(sorted.last.date)).inDays
        : 0;
    final effectiveIsStale =
        isStale ?? (sorted.isNotEmpty && latestAgeDays > SellRules.staleAfterDays);

    if (effectiveIsStale) {
      return SellDecision(
        type: SellDecisionType.noConclusion,
        reasons: const [SellReason.staleData],
        gapAmount: gapAmount,
        gapPercent: gapPercent,
        trend: trend,
        betterPriceNearby: betterNearby,
      );
    }

    final recentUniqueDays = <DateTime>{};
    for (final point in sorted) {
      final day = _dayOnly(point.date);
      final diff = referenceDay.difference(day).inDays;
      if (diff >= 0 && diff <= SellRules.recentWindowDays) {
        recentUniqueDays.add(day);
      }
    }

    if (recentUniqueDays.length < SellRules.minHistoryPoints) {
      return SellDecision(
        type: SellDecisionType.noConclusion,
        reasons: const [SellReason.insufficientData],
        gapAmount: gapAmount,
        gapPercent: gapPercent,
        trend: trend,
        betterPriceNearby: betterNearby,
      );
    }

    final trendReason = _trendReason(trend.direction);

    if (currentPrice >= targetPrice) {
      return SellDecision(
        type: SellDecisionType.sellNow,
        reasons: List<SellReason>.unmodifiable([
          SellReason.targetReached,
          trendReason,
        ]),
        gapAmount: gapAmount,
        gapPercent: gapPercent,
        trend: trend,
        betterPriceNearby: betterNearby,
      );
    }

    if (currentPrice >= targetPrice * SellRules.nearTargetRatio &&
        trend.direction == TrendDirection.falling) {
      return SellDecision(
        type: SellDecisionType.sellNow,
        reasons: const [
          SellReason.nearTargetAndFalling,
          SellReason.trendFalling,
        ],
        gapAmount: gapAmount,
        gapPercent: gapPercent,
        trend: trend,
        betterPriceNearby: betterNearby,
      );
    }

    final reasons = <SellReason>[
      SellReason.belowTarget,
      if (gapPercent <= SellRules.approachingGapPercent &&
          trend.direction == TrendDirection.rising)
        SellReason.approachingTarget,
      trendReason,
    ];

    return SellDecision(
      type: SellDecisionType.hold,
      reasons: List<SellReason>.unmodifiable(reasons),
      gapAmount: gapAmount,
      gapPercent: gapPercent,
      trend: trend,
      betterPriceNearby: betterNearby,
    );
  }

  static BetterPriceNearby? findBetterPriceNearby({
    required int localPricePerMaund,
    required List<MandiMarketRate> marketRates,
    required String localCityId,
  }) {
    if (localPricePerMaund <= 0 || marketRates.isEmpty) return null;

    MandiMarketRate? best;
    for (final entry in marketRates) {
      if (entry.market.cityId == localCityId) continue;
      if (entry.pricePerMaund <= localPricePerMaund) continue;
      if (best == null ||
          entry.pricePerMaund > best.pricePerMaund ||
          (entry.pricePerMaund == best.pricePerMaund &&
              entry.distanceKm < best.distanceKm)) {
        best = entry;
      }
    }

    if (best == null) return null;

    final delta = best.pricePerMaund - localPricePerMaund;
    final upliftPct = (delta / localPricePerMaund) * 100.0;
    if (upliftPct < SellRules.betterNearbyMinPct) return null;

    return BetterPriceNearby(
      marketRate: best,
      priceDeltaPkr: delta,
      upliftPct: upliftPct,
    );
  }

  static SellReason _trendReason(TrendDirection direction) {
    return switch (direction) {
      TrendDirection.rising => SellReason.trendRising,
      TrendDirection.flat => SellReason.trendFlat,
      TrendDirection.falling => SellReason.trendFalling,
    };
  }
}
