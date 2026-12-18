import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/diagnosis_model.dart';
import '../domain/scan_record.dart';

/// Defensive Firestore mapper for Crop Doctor [ScanRecord] metadata.
///
/// Photos stay on the device (`photoPath` is never written to or read from Firestore).
abstract final class ScanFirestoreMapper {
  ScanFirestoreMapper._();

  static Map<String, dynamic> toFirestore(ScanRecord scan) {
    final boundedSummary = scan.agentSummaryText == null
        ? null
        : FirestoreSyncHelper.boundedString(scan.agentSummaryText!, 2000);

    return <String, dynamic>{
      'id': scan.id,
      'cropId': scan.cropId,
      'outcome': scan.outcome.name,
      if (scan.diseaseId != null) 'diseaseId': scan.diseaseId,
      'label': scan.label,
      'confidence': scan.confidence.clamp(0.0, 1.0),
      'severity': scan.severity.id,
      'createdAt': Timestamp.fromDate(scan.createdAt.toUtc()),
      'planStatus': scan.planStatus.id,
      if (scan.sprayTaskId != null) 'sprayTaskId': scan.sprayTaskId,
      'cartProductIds': scan.cartProductIds.take(10).toList(growable: false),
      if (boundedSummary != null && boundedSummary.isNotEmpty)
        'summary': boundedSummary,
      'steps': scan.steps
          .take(20)
          .map(_stepToFirestore)
          .toList(growable: false),
      'missingSteps':
          scan.missingSteps.map((e) => e.id).toList(growable: false),
      'reasonCodes':
          scan.reasonCodes.map((e) => e.name).toList(growable: false),
      'unverifiedFigures': scan.unverifiedFigures,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static Map<String, dynamic> _stepToFirestore(PersistedPlanStep step) {
    return <String, dynamic>{
      'id': step.id,
      'toolName': step.toolName,
      'status': step.status.name,
      'startedAt': Timestamp.fromDate(step.startedAt.toUtc()),
      'params': step.params,
      'sideEffect': step.sideEffect,
      if (step.finishedAt != null)
        'finishedAt': Timestamp.fromDate(step.finishedAt!.toUtc()),
      if (step.errorCode != null) 'errorCode': step.errorCode,
      if (step.elapsedMs != null) 'elapsedMs': step.elapsedMs,
      'doneByUser': step.doneByUser,
    };
  }

  static ScanRecord? fromFirestore(
    Map<String, dynamic> raw, {
    String? documentId,
    String localPhotoPath = '',
  }) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final id = (raw['id'] as String?) ?? documentId;
      final cropId = raw['cropId'];
      final outcomeRaw = raw['outcome'];
      final createdAt = FirestoreSyncHelper.parseDateTime(raw['createdAt']);
      final confidence = raw['confidence'];

      if (id == null ||
          id.trim().isEmpty ||
          cropId is! String ||
          cropId.trim().isEmpty ||
          outcomeRaw is! String ||
          !DiagnosisOutcome.values.any((e) => e.name == outcomeRaw) ||
          createdAt == null ||
          confidence is! num ||
          confidence < 0 ||
          confidence > 1) {
        return null;
      }

      final normalizedSteps = <Map<String, dynamic>>[];
      final rawSteps = raw['steps'];
      if (rawSteps is List) {
        for (final entry in rawSteps) {
          if (entry is Map) {
            final stepMap = Map<String, dynamic>.from(entry);
            final startedAt =
                FirestoreSyncHelper.parseDateTime(stepMap['startedAt']);
            final finishedAt =
                FirestoreSyncHelper.parseDateTime(stepMap['finishedAt']);
            if (startedAt == null) continue;
            normalizedSteps.add(<String, dynamic>{
              ...stepMap,
              'startedAt': startedAt.toUtc().toIso8601String(),
              if (finishedAt != null)
                'finishedAt': finishedAt.toUtc().toIso8601String(),
            });
          }
        }
      }

      final normalized = <String, dynamic>{
        ...raw,
        'id': id.trim(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'photoPath': localPhotoPath,
        'agentSummaryText': raw['summary'] ?? raw['agentSummaryText'],
        'steps': normalizedSteps,
      };
      return ScanRecord.fromJson(normalized);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt ScanRecord: $e');
      }
      return null;
    }
  }
}
