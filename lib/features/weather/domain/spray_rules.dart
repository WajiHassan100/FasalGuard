/// Tunable agronomic thresholds for rule-based spray suitability checks.
abstract final class SprayRules {
  static const int morningStartHour = 6;
  static const int morningEndHour = 10;

  static const int eveningStartHour = 16;
  static const int eveningEndHour = 19;

  /// Hours after spraying during which foliage must remain rain-free.
  static const int postSprayDryHours = 6;

  static const int goodMaxRainProb = 29;
  static const double goodMaxPrecipMm = 0.5;
  static const double goodMaxAvgWindKmh = 15.0;
  static const double goodMaxStartTempC = 35.0;

  static const int cautionMaxRainProb = 50;
  static const double cautionMaxWindKmh = 20.0;
  static const double cautionMaxTempC = 38.0;

  static const double avoidPrecipMm = 1.0;

  static const int rainAlertMinProb = 60;
  static const double rainAlertMinPrecipMm = 2.0;
}
