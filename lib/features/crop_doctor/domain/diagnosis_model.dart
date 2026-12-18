import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../diseases/domain/disease.dart';
import 'diagnosis_rules.dart';

/// Final rule-evaluated outcome for a Crop Doctor scan.
enum DiagnosisOutcome { diseased, healthy, notSure }

/// Self-reported disease severity tier from the vision model or persisted record.
enum DiagnosisSeverity {
  low('low'),
  medium('medium'),
  high('high');

  const DiagnosisSeverity(this.id);
  final String id;

  static DiagnosisSeverity? tryParse(Object? raw) {
    if (raw is! String) return null;
    final normalized = raw.trim().toLowerCase();
    for (final value in values) {
      if (value.id == normalized) return value;
    }
    return null;
  }
}

/// Self-reported photo quality rating from the vision model.
enum DiagnosisPhotoQuality {
  good('good'),
  poor('poor');

  const DiagnosisPhotoQuality(this.id);
  final String id;

  static DiagnosisPhotoQuality? tryParse(Object? raw) {
    if (raw is! String) return null;
    final normalized = raw.trim().toLowerCase();
    for (final value in values) {
      if (value.id == normalized) return value;
    }
    return null;
  }
}

/// Why a scan resolved to [DiagnosisOutcome.notSure].
enum DiagnosisUncertainReason {
  unknownLabel,
  lowConfidence,
  notPlantLeaf,
  poorPhotoQuality,
}

/// Structured output returned by a [DiagnosisModel] before business-rule gating.
@immutable
class RawDiagnosisOutput {
  const RawDiagnosisOutput({
    required this.label,
    required this.confidence,
    required this.severity,
    required this.photoQuality,
    required this.isPlantLeaf,
    this.wasMalformed = false,
  });

  /// Safe fallback when structured output parsing fails: Rule 1 forces unknown.
  const RawDiagnosisOutput.unparseable()
    : label = DiagnosisRules.unknownLabel,
      confidence = 0.0,
      severity = DiagnosisSeverity.low,
      photoQuality = DiagnosisPhotoQuality.poor,
      isPlantLeaf = true,
      wasMalformed = true;

  final String label;
  final double confidence;
  final DiagnosisSeverity severity;
  final DiagnosisPhotoQuality photoQuality;
  final bool isPlantLeaf;
  final bool wasMalformed;

  /// Parses model JSON text defensively. Never throws on malformed model output;
  /// invalid payloads fall back to [RawDiagnosisOutput.unparseable].
  static RawDiagnosisOutput parseModelJson(String? rawText) {
    if (rawText == null || rawText.trim().isEmpty) {
      return const RawDiagnosisOutput.unparseable();
    }

    var cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      final firstNewline = cleaned.indexOf('\n');
      final lastFence = cleaned.lastIndexOf('```');
      if (firstNewline != -1 && lastFence > firstNewline) {
        cleaned = cleaned.substring(firstNewline + 1, lastFence).trim();
      }
    }

    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        return const RawDiagnosisOutput.unparseable();
      }
      final rawLabel = decoded['label'];
      final rawConfidence = decoded['confidence'];
      final rawSeverity = DiagnosisSeverity.tryParse(decoded['severity']);
      final rawQuality = DiagnosisPhotoQuality.tryParse(decoded['photoQuality']);
      final rawIsLeaf = decoded['isPlantLeaf'];

      if (rawLabel is! String ||
          rawLabel.trim().isEmpty ||
          rawConfidence is! num ||
          rawSeverity == null ||
          rawQuality == null ||
          rawIsLeaf is! bool) {
        return const RawDiagnosisOutput.unparseable();
      }

      final clampedConfidence = rawConfidence.isNaN || rawConfidence.isInfinite
          ? 0.0
          : rawConfidence.toDouble().clamp(0.0, 1.0);

      return RawDiagnosisOutput(
        label: rawLabel.trim().toLowerCase(),
        confidence: clampedConfidence,
        severity: rawSeverity,
        photoQuality: rawQuality,
        isPlantLeaf: rawIsLeaf,
      );
    } on FormatException {
      return const RawDiagnosisOutput.unparseable();
    }
  }
}

/// Verified Crop Doctor diagnosis aligned with FasalGuard's curated disease catalog.
@immutable
class DiagnosisResult {
  const DiagnosisResult({
    required this.outcome,
    required this.disease,
    required this.label,
    required this.confidence,
    required this.severity,
    required this.reasonCodes,
  });

  final DiagnosisOutcome outcome;

  /// Non-null strictly when [outcome] is [DiagnosisOutcome.diseased].
  final Disease? disease;

  /// Closed-set canonical label (`disease.aiLabel`, `'healthy'`, or `'unknown'`).
  final String label;

  /// Self-reported model confidence in `0.0..1.0` (must be displayed as approximate).
  final double confidence;

  final DiagnosisSeverity severity;

  /// Non-empty when [outcome] is [DiagnosisOutcome.notSure].
  final List<DiagnosisUncertainReason> reasonCodes;
}

/// Abstract multimodal classifier for closed-label crop leaf analysis.
abstract interface class DiagnosisModel {
  Future<RawDiagnosisOutput> classifyLeaf({
    required Uint8List imageBytes,
    required String mimeType,
    required String cropId,
    required List<String> allowedLabels,
    required List<Disease> candidateDiseases,
  });
}
