/// Rule constants controlling trend classification, sell advice, and price alerts.
///
/// All sell-advisor decisions and alert bounds are strictly deterministic and
/// rule-based (never AI-invented).
abstract final class SellRules {
  SellRules._();

  static const int trendWindowDays = 7;
  static const int recentWindowDays = 14;
  static const int minHistoryPoints = 5;
  static const int staleAfterDays = 3;

  /// If price is at least 97% of target and falling, advise selling now.
  static const double nearTargetRatio = 0.97;

  /// Gap <= 5% while rising highlights that the target is approaching.
  static const double approachingGapPercent = 5.0;

  /// Nearby market must beat local price by at least 2% to be highlighted.
  static const double betterNearbyMinPct = 2.0;

  /// Linear regression slope (%/day) within +-0.20%/day is treated as flat.
  static const double flatSlopeThresholdPctPerDay = 0.20;

  /// Target stepper increment in PKR per maund.
  static const int targetStepPkr = 50;

  /// UI slider bounds relative to current price.
  static const double targetSliderMinRatio = 0.70;
  static const double targetSliderMaxRatio = 1.30;

  /// Validation bounds for creating price alerts relative to current price.
  static const double alertMinRatio = 0.50;
  static const double alertMaxRatio = 2.00;
  static const int maxActiveAlerts = 10;

  /// Default number of nearby mandis fetched for comparison lists.
  static const int defaultNearestMarketsLimit = 4;
}
