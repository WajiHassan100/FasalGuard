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

/// Pure rule-based price trend calculator using ordinary least-squares slope
/// over actual calendar-day offsets (tolerant of missing entry days).
abstract final class PriceTrend {
  static DateTime _dayOnly(DateTime dt) => DateTime.utc(dt.year, dt.month, dt.day);

  static PriceTrendResult compute(
    List<MandiHistoryPoint> history, {
    DateTime? asOf,
  }) {
    final sorted = List<MandiHistoryPoint>.of(history)
      ..sort((a, b) => a.date.compareTo(b.date));

    if (asOf != null) {
      final cutoff = _dayOnly(asOf);
      sorted.removeWhere((p) => _dayOnly(p.date).isAfter(cutoff));
    }

    if (sorted.length < 2) {
      return PriceTrendResult(
        direction: TrendDirection.flat,
        slopePctPerDay: 0.0,
        pointsUsed: sorted.length,
      );
    }

    final windowSize = math.min(sorted.length, SellRules.trendWindowDays);
    final window = sorted.sublist(sorted.length - windowSize);
    final baseDay = _dayOnly(window.first.date);

    var sumX = 0.0;
    var sumY = 0.0;
    for (final point in window) {
      sumX += _dayOnly(point.date).difference(baseDay).inDays.toDouble();
      sumY += point.pricePerMaund;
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
    for (final point in window) {
      final dx =
          _dayOnly(point.date).difference(baseDay).inDays.toDouble() - xMean;
      final dy = point.pricePerMaund - yMean;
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
