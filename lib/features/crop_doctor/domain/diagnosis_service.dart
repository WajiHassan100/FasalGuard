import 'package:flutter/foundation.dart';

import '../../diseases/domain/disease_repository.dart';
import 'diagnosis_model.dart';
import 'diagnosis_rules.dart';

/// Evaluates leaf photos using [DiagnosisModel] and enforces closed-set safety rules.
class DiagnosisService {
  const DiagnosisService({
    required this.model,
    required this.diseaseRepository,
  });

  final DiagnosisModel model;
  final DiseaseRepository diseaseRepository;

  /// Diagnoses [imageBytes] against the closed catalog labels for [cropId].
  Future<DiagnosisResult> diagnose({
    required Uint8List imageBytes,
    required String mimeType,
    required String cropId,
  }) async {
    final diseases = await diseaseRepository.getByCrop(cropId);
    final allowedDiseaseLabels = diseases
        .map((disease) => disease.aiLabel.trim().toLowerCase())
        .toList(growable: false);
    final closedLabels = DiagnosisRules.closedAllowedLabels(allowedDiseaseLabels);

    final raw = await model.classifyLeaf(
      imageBytes: imageBytes,
      mimeType: mimeType,
      cropId: cropId,
      allowedLabels: allowedDiseaseLabels,
      candidateDiseases: diseases,
    );

    final normalizedLabel = raw.label.trim().toLowerCase();
    final confidence = raw.confidence.clamp(0.0, 1.0);
    final isKnownClosedLabel = closedLabels.contains(normalizedLabel);

    final reasons = <DiagnosisUncertainReason>[
      if (!raw.isPlantLeaf) DiagnosisUncertainReason.notPlantLeaf,
      if (raw.photoQuality == DiagnosisPhotoQuality.poor)
        DiagnosisUncertainReason.poorPhotoQuality,
      if (!isKnownClosedLabel || normalizedLabel == DiagnosisRules.unknownLabel)
        DiagnosisUncertainReason.unknownLabel,
      if (confidence < DiagnosisRules.minConfidence)
        DiagnosisUncertainReason.lowConfidence,
    ];

    if (reasons.isNotEmpty) {
      return DiagnosisResult(
        outcome: DiagnosisOutcome.notSure,
        disease: null,
        label: DiagnosisRules.unknownLabel,
        confidence: confidence,
        severity: raw.severity,
        reasonCodes: List<DiagnosisUncertainReason>.unmodifiable(reasons),
      );
    }

    if (normalizedLabel == DiagnosisRules.healthyLabel) {
      return DiagnosisResult(
        outcome: DiagnosisOutcome.healthy,
        disease: null,
        label: DiagnosisRules.healthyLabel,
        confidence: confidence,
        severity: raw.severity,
        reasonCodes: const <DiagnosisUncertainReason>[],
      );
    }

    final matchedDisease = await diseaseRepository.getByAiLabel(normalizedLabel);
    if (matchedDisease == null || matchedDisease.cropId != cropId) {
      return DiagnosisResult(
        outcome: DiagnosisOutcome.notSure,
        disease: null,
        label: DiagnosisRules.unknownLabel,
        confidence: confidence,
        severity: raw.severity,
        reasonCodes: const <DiagnosisUncertainReason>[
          DiagnosisUncertainReason.unknownLabel,
        ],
      );
    }

    return DiagnosisResult(
      outcome: DiagnosisOutcome.diseased,
      disease: matchedDisease,
      label: matchedDisease.aiLabel,
      confidence: confidence,
      severity: raw.severity,
      reasonCodes: const <DiagnosisUncertainReason>[],
    );
  }
}
