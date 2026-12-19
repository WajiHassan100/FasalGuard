import '../../crop_doctor/domain/diagnosis_rules.dart';

/// Centralized pricing and quota comparison constants for Free vs Pro.
abstract final class PlanPricing {
  static const int freeMonthlyScanLimit = DiagnosisRules.freeMonthlyScanLimit;
  static const int plannedProMonthlyPkr = 299;
}
