import 'package:flutter/foundation.dart';

import '../../diseases/domain/treatment.dart';
import 'spray_task.dart';

/// Calculated total medicine and water quantities for a specific farm size.
@immutable
class DosagePlanResult {
  const DosagePlanResult({
    required this.hasChemicalDosage,
    required this.acres,
    this.totalMedicineAmount,
    this.medicineUnit,
    this.totalWaterLitres,
  });

  final bool hasChemicalDosage;
  final double acres;
  final double? totalMedicineAmount;
  final String? medicineUnit;
  final double? totalWaterLitres;
}

/// Pure calculator scaling per-acre seed treatment dosages to the farmer's acreage.
///
/// Treatments without chemicals return [DosagePlanResult.hasChemicalDosage] == `false`
/// so non-chemical diseases become management reminders without invented dosages.
abstract final class DosagePlanner {
  DosagePlanner._();

  static double _roundOneDecimal(double value) => (value * 10).round() / 10.0;

  static DosagePlanResult compute({
    required double? dosagePerAcreAmount,
    required String? unit,
    required int? waterPerAcreLitres,
    required double acres,
  }) {
    if (acres <= 0 ||
        dosagePerAcreAmount == null ||
        dosagePerAcreAmount <= 0 ||
        unit == null ||
        unit.trim().isEmpty) {
      return DosagePlanResult(
        hasChemicalDosage: false,
        acres: acres > 0 ? acres : 0,
      );
    }

    final totalMedicine = _roundOneDecimal(dosagePerAcreAmount * acres);
    final double? totalWater =
        (waterPerAcreLitres != null && waterPerAcreLitres > 0)
        ? _roundOneDecimal(waterPerAcreLitres * acres)
        : null;

    return DosagePlanResult(
      hasChemicalDosage: true,
      acres: acres,
      totalMedicineAmount: totalMedicine,
      medicineUnit: unit.trim(),
      totalWaterLitres: totalWater,
    );
  }

  static DosagePlanResult fromTreatment(
    Treatment? treatment, {
    required double acres,
  }) {
    if (treatment == null || !treatment.hasChemicalMedicine) {
      return DosagePlanResult(
        hasChemicalDosage: false,
        acres: acres > 0 ? acres : 0,
      );
    }
    return compute(
      dosagePerAcreAmount: treatment.dosagePerAcre?.amount,
      unit: treatment.dosagePerAcre?.unit,
      waterPerAcreLitres: treatment.waterPerAcreLitres,
      acres: acres,
    );
  }

  static DosagePlanResult fromTask(SprayTask task) {
    final dosage = task.dosage;
    if (dosage == null) {
      return DosagePlanResult(hasChemicalDosage: false, acres: task.acres);
    }
    return compute(
      dosagePerAcreAmount: dosage.amountPerAcre,
      unit: dosage.unit,
      waterPerAcreLitres: dosage.waterPerAcreLitres,
      acres: task.acres,
    );
  }

  /// Formats a numeric dosage or acreage neatly without trailing `.0`.
  static String formatAmount(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.05) {
      return rounded.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }
}
