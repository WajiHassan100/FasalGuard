import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/data/localized_text.dart';

/// Numeric dosage per acre with its measurement unit.
@immutable
class Dosage {
  const Dosage({
    required this.amount,
    required this.unit,
  });

  factory Dosage.fromJson(
    dynamic raw, {
    required String treatmentId,
  }) {
    if (raw is! Map) {
      throw DataUnavailable(
        'Missing or invalid dosagePerAcre object',
        entity: 'treatment',
        id: treatmentId,
      );
    }
    final map = Map<String, dynamic>.from(raw);
    final amount = map['amount'];
    final unit = map['unit'];
    if (amount is! num || amount <= 0) {
      throw DataUnavailable(
        'Invalid dosage amount',
        entity: 'treatment',
        id: treatmentId,
      );
    }
    if (unit is! String || unit.trim().isEmpty) {
      throw DataUnavailable(
        'Invalid dosage unit',
        entity: 'treatment',
        id: treatmentId,
      );
    }
    return Dosage(amount: amount.toDouble(), unit: unit.trim());
  }

  final double amount;
  final String unit;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'amount': amount,
        'unit': unit,
      };
}

/// Curated or expert-verified treatment plan linked to a [Disease].
@immutable
class Treatment {
  const Treatment({
    required this.id,
    required this.diseaseId,
    required this.medicineProductIds,
    required this.activeIngredient,
    required this.dosagePerAcre,
    required this.waterPerAcreLitres,
    required this.applicationIntervalDays,
    required this.maxApplications,
    required this.preHarvestIntervalDays,
    required this.bestSprayConditions,
    required this.safetyNotes,
    required this.culturalAdvice,
    required this.verified,
    required this.sourceNote,
    required this.isDemo,
    this.verifiedBy,
    this.verifiedAt,
  });

  factory Treatment.fromJson(
    Map<String, dynamic> json, {
    bool requireDemoSeed = true,
  }) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const DataUnavailable('Missing treatment id', entity: 'treatment');
    }

    final diseaseId = json['diseaseId'];
    if (diseaseId is! String || diseaseId.trim().isEmpty) {
      throw DataUnavailable(
        'Missing diseaseId',
        entity: 'treatment',
        id: id,
      );
    }

    final rawProducts = json['medicineProductIds'];
    if (rawProducts is! List) {
      throw DataUnavailable(
        'Missing medicineProductIds list',
        entity: 'treatment',
        id: id,
      );
    }
    final productIds = rawProducts
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    if (productIds.length != rawProducts.length) {
      throw DataUnavailable(
        'Invalid medicineProductIds entry',
        entity: 'treatment',
        id: id,
      );
    }

    final rawActiveIngredient = json['activeIngredient'];
    if (rawActiveIngredient != null &&
        (rawActiveIngredient is! String || rawActiveIngredient.trim().isEmpty)) {
      throw DataUnavailable(
        'Invalid activeIngredient',
        entity: 'treatment',
        id: id,
      );
    }

    final rawDosage = json['dosagePerAcre'];
    final Dosage? dosage = rawDosage == null
        ? null
        : Dosage.fromJson(rawDosage, treatmentId: id);

    final rawWater = json['waterPerAcreLitres'];
    final rawInterval = json['applicationIntervalDays'];
    final maxApplications = json['maxApplications'];
    final preHarvestIntervalDays = json['preHarvestIntervalDays'];

    if (maxApplications is! int || maxApplications < 0) {
      throw DataUnavailable(
        'Invalid maxApplications',
        entity: 'treatment',
        id: id,
      );
    }
    if (preHarvestIntervalDays is! int || preHarvestIntervalDays < 0) {
      throw DataUnavailable(
        'Invalid preHarvestIntervalDays',
        entity: 'treatment',
        id: id,
      );
    }

    final verified = json['verified'];
    if (verified is! bool || (requireDemoSeed && verified != false)) {
      throw DataUnavailable(
        'Treatment verified flag must be false for demo data',
        entity: 'treatment',
        id: id,
      );
    }

    final rawVerifiedBy = json['verifiedBy'];
    final verifiedBy =
        rawVerifiedBy is String && rawVerifiedBy.trim().isNotEmpty
            ? rawVerifiedBy.trim()
            : null;
    final rawVerifiedAt = json['verifiedAt'];
    final DateTime? verifiedAt;
    if (rawVerifiedAt is DateTime) {
      verifiedAt = rawVerifiedAt.toUtc();
    } else if (rawVerifiedAt is String && rawVerifiedAt.trim().isNotEmpty) {
      verifiedAt = DateTime.tryParse(rawVerifiedAt.trim())?.toUtc();
    } else {
      verifiedAt = null;
    }

    final sourceNote = json['sourceNote'];
    if (sourceNote is! String || sourceNote.trim().isEmpty) {
      throw DataUnavailable(
        'Treatment missing required sourceNote',
        entity: 'treatment',
        id: id,
      );
    }
    if (requireDemoSeed &&
        sourceNote.trim() != DemoDataPolicy.defaultDosageSourceNote) {
      throw DataUnavailable(
        'Treatment sourceNote does not match policy warning',
        entity: 'treatment',
        id: id,
      );
    }

    final rawIsDemo = json['isDemo'];
    if (rawIsDemo is! bool || (requireDemoSeed && rawIsDemo != true)) {
      throw DataUnavailable(
        'Invalid or missing treatment isDemo flag',
        entity: 'treatment',
        id: id,
      );
    }

    return Treatment(
      id: id.trim(),
      diseaseId: diseaseId.trim(),
      medicineProductIds: List<String>.unmodifiable(productIds),
      activeIngredient: (rawActiveIngredient as String?)?.trim(),
      dosagePerAcre: dosage,
      waterPerAcreLitres: (rawWater as num?)?.toInt(),
      applicationIntervalDays: (rawInterval as num?)?.toInt(),
      maxApplications: maxApplications,
      preHarvestIntervalDays: preHarvestIntervalDays,
      bestSprayConditions: LocalizedText.fromJson(
        json['bestSprayConditions'],
        entity: 'treatment',
        id: id,
        fieldName: 'bestSprayConditions',
      ),
      safetyNotes: LocalizedText.fromJson(
        json['safetyNotes'],
        entity: 'treatment',
        id: id,
        fieldName: 'safetyNotes',
      ),
      culturalAdvice: LocalizedText.fromJson(
        json['culturalAdvice'],
        entity: 'treatment',
        id: id,
        fieldName: 'culturalAdvice',
      ),
      verified: verified,
      sourceNote: sourceNote.trim(),
      isDemo: rawIsDemo,
      verifiedBy: verified ? verifiedBy : null,
      verifiedAt: verified ? verifiedAt : null,
    );
  }

  final String id;
  final String diseaseId;
  final List<String> medicineProductIds;
  final String? activeIngredient;
  final Dosage? dosagePerAcre;
  final int? waterPerAcreLitres;
  final int? applicationIntervalDays;
  final int maxApplications;
  final int preHarvestIntervalDays;
  final LocalizedText bestSprayConditions;
  final LocalizedText safetyNotes;
  final LocalizedText culturalAdvice;
  final bool verified;
  final String sourceNote;
  final bool isDemo;
  final String? verifiedBy;
  final DateTime? verifiedAt;

  bool get hasChemicalMedicine =>
      medicineProductIds.isNotEmpty && dosagePerAcre != null;

  Treatment copyWith({
    bool? verified,
    String? sourceNote,
    bool? isDemo,
    String? verifiedBy,
    DateTime? verifiedAt,
    bool clearVerificationMetadata = false,
  }) {
    return Treatment(
      id: id,
      diseaseId: diseaseId,
      medicineProductIds: medicineProductIds,
      activeIngredient: activeIngredient,
      dosagePerAcre: dosagePerAcre,
      waterPerAcreLitres: waterPerAcreLitres,
      applicationIntervalDays: applicationIntervalDays,
      maxApplications: maxApplications,
      preHarvestIntervalDays: preHarvestIntervalDays,
      bestSprayConditions: bestSprayConditions,
      safetyNotes: safetyNotes,
      culturalAdvice: culturalAdvice,
      verified: verified ?? this.verified,
      sourceNote: sourceNote ?? this.sourceNote,
      isDemo: isDemo ?? this.isDemo,
      verifiedBy: clearVerificationMetadata
          ? null
          : (verifiedBy ?? this.verifiedBy),
      verifiedAt: clearVerificationMetadata
          ? null
          : (verifiedAt ?? this.verifiedAt),
    );
  }
}
