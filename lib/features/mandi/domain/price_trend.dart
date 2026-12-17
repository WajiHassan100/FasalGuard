import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'mandi_rate.dart';
import 'sell_rules.dart';

/// Direction of recent mandi price movement over the trend window.
enum TrendDirection { rising, flat, falling }

/// Output of pure linear-regression trend analysis.
@immutable
class PriceTrendResult {
  const PriceTrendResult({
    required this.direction,
    required this.slopePctPerDay,
    required this.pointsUsed,
  });

  final TrendDirection direction;
  final double slopePctPerDay;
  final int pointsUsed;
}

/// Pure rule-based price trend calculator using ordinary least-squares slope.
abstract final class PriceTrend {
  static PriceTrendResult compute(List<MandiHistoryPoint> history) {
    if (history.length < 2) {
      return PriceTrendResult(
        direction: TrendDirection.flat,
        slopePctPerDay: 0.0,
        pointsUsed: history.length,
      );
    }

    final windowSize = math.min(history.length, SellRules.trendWindowDays);
    final window = history.sublist(history.length - windowSize);

    var sumX = 0.0;
    var sumY = 0.0;
    for (var i = 0; i < window.length; i++) {
      sumX += i;
      sumY += window[i].pricePerMaund;
    }

    final n = window.length.toDouble();
    final xMean = sumX / n;
    final yMean = sumY / n;

    if (yMean <= 0) {
      return PriceTrendResult(
        direction: TrendDirection.flat,
        slopePctPerDay: 0.0,
        pointsUsed: window.length,
      );
    }

    var numerator = 0.0;
    var denominator = 0.0;
    for (var i = 0; i < window.length; i++) {
      final dx = i - xMean;
      final dy = window[i].pricePerMaund - yMean;
      numerator += dx * dy;
      denominator += dx * dx;
    }

    final slopePkrPerDay = denominator == 0.0 ? 0.0 : numerator / denominator;
    final slopePctPerDay = (slopePkrPerDay / yMean) * 100.0;

    final TrendDirection direction;
    if (slopePctPerDay > SellRules.flatSlopeThresholdPctPerDay) {
      direction = TrendDirection.rising;
    } else if (slopePctPerDay < -SellRules.flatSlopeThresholdPctPerDay) {
      direction = TrendDirection.falling;
    } else {
      direction = TrendDirection.flat;
    }

    return PriceTrendResult(
      direction: direction,
      slopePctPerDay: slopePctPerDay,
      pointsUsed: window.length,
    );
  }
}
