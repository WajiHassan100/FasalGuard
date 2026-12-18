import 'package:flutter/foundation.dart';

import '../../agent/domain/agent_events.dart';
import 'diagnosis_model.dart';

/// Execution state of the autonomous treatment plan attached to a scan.
enum PlanStatus {
  complete('complete'),
  partial('partial'),
  notNeeded('not_needed'),
  failed('failed');

  const PlanStatus(this.id);
  final String id;

  static PlanStatus fromId(Object? raw) {
    final normalized = raw?.toString().trim().toLowerCase();
    for (final value in values) {
      if (value.id == normalized) return value;
    }
    return PlanStatus.failed;
  }
}

/// Side-effect step missing after an incomplete chemical treatment plan run.
enum PlanMissingStep {
  treatmentLookup('treatment_lookup'),
  spraySchedule('spray_schedule'),
  cartItem('cart_item');

  const PlanMissingStep(this.id);
  final String id;

  static PlanMissingStep? tryFromId(Object? raw) {
    final normalized = raw?.toString().trim().toLowerCase();
    for (final value in values) {
      if (value.id == normalized) return value;
    }
    return null;
  }
}

/// Compact persisted snapshot of one timeline step shown on the diagnosis result screen.
@immutable
class PersistedPlanStep {
  const PersistedPlanStep({
    required this.id,
    required this.toolName,
    required this.status,
    required this.startedAt,
    this.params = const <String, String>{},
    this.sideEffect = false,
    this.finishedAt,
    this.errorCode,
    this.elapsedMs,
    this.doneByUser = false,
  });

  factory PersistedPlanStep.fromAgentStep(
    AgentStep step, {
    bool doneByUser = false,
  }) {
    return PersistedPlanStep(
      id: step.id,
      toolName: step.toolName,
      status: step.status,
      startedAt: step.startedAt,
      params: Map<String, String>.unmodifiable(step.params),
      sideEffect: step.sideEffect,
      finishedAt: step.finishedAt,
      errorCode: step.errorCode,
      elapsedMs: step.elapsedMs,
      doneByUser: doneByUser,
    );
  }

  factory PersistedPlanStep.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status']?.toString();
    final status = switch (rawStatus) {
      'done' => AgentStepStatus.done,
      'failed' => AgentStepStatus.failed,
      _ => AgentStepStatus.running,
    };
    final rawParams = json['params'];
    final params = <String, String>{};
    if (rawParams is Map) {
      for (final entry in rawParams.entries) {
        params[entry.key.toString()] = entry.value.toString();
      }
    }
    return PersistedPlanStep(
      id: (json['id'] as String?) ?? '',
      toolName: (json['toolName'] as String?) ?? '',
      status: status,
      startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
      params: Map<String, String>.unmodifiable(params),
      sideEffect: json['sideEffect'] == true,
      finishedAt: json['finishedAt'] is String
          ? DateTime.parse(json['finishedAt'] as String).toUtc()
          : null,
      errorCode: json['errorCode'] as String?,
      elapsedMs: (json['elapsedMs'] as num?)?.toInt(),
      doneByUser: json['doneByUser'] == true,
    );
  }

  final String id;
  final String toolName;
  final AgentStepStatus status;
  final DateTime startedAt;
  final Map<String, String> params;
  final bool sideEffect;
  final DateTime? finishedAt;
  final String? errorCode;
  final int? elapsedMs;

  /// True when the farmer manually completed a missing step on the result screen.
  final bool doneByUser;

  AgentStep toAgentStep() {
    return AgentStep(
      id: id,
      toolName: toolName,
      params: params,
      status: status,
      sideEffect: sideEffect,
      startedAt: startedAt,
      finishedAt: finishedAt,
      errorCode: errorCode,
      elapsedMs: elapsedMs,
      doneByUser: doneByUser,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'toolName': toolName,
      'status': status.name,
      'startedAt': startedAt.toUtc().toIso8601String(),
      'params': params,
      'sideEffect': sideEffect,
      'finishedAt': finishedAt?.toUtc().toIso8601String(),
      'errorCode': errorCode,
      'elapsedMs': elapsedMs,
      'doneByUser': doneByUser,
    };
  }
}

/// Persisted leaf scan record stored locally with its resized image path and plan state.
@immutable
class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.cropId,
    required this.outcome,
    required this.label,
    required this.confidence,
    required this.severity,
    required this.createdAt,
    required this.photoPath,
    required this.planStatus,
    this.diseaseId,
    this.sprayTaskId,
    this.cartProductIds = const <String>[],
    this.agentSummaryText,
    this.steps = const <PersistedPlanStep>[],
    this.missingSteps = const <PlanMissingStep>[],
    this.reasonCodes = const <DiagnosisUncertainReason>[],
    this.unverifiedFigures = false,
  });

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    final outcomeRaw = json['outcome']?.toString();
    final outcome = DiagnosisOutcome.values.firstWhere(
      (e) => e.name == outcomeRaw,
      orElse: () => DiagnosisOutcome.notSure,
    );

    final rawCartIds = (json['cartProductIds'] as List<dynamic>?) ?? const [];
    final rawSteps = (json['steps'] as List<dynamic>?) ?? const [];
    final rawMissing = (json['missingSteps'] as List<dynamic>?) ?? const [];
    final rawReasons = (json['reasonCodes'] as List<dynamic>?) ?? const [];

    return ScanRecord(
      id: json['id'] as String,
      cropId: json['cropId'] as String,
      outcome: outcome,
      diseaseId: json['diseaseId'] as String?,
      label: (json['label'] as String?) ?? 'unknown',
      confidence: ((json['confidence'] as num?) ?? 0).toDouble().clamp(0.0, 1.0),
      severity:
          DiagnosisSeverity.tryParse(json['severity']) ?? DiagnosisSeverity.low,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      photoPath: (json['photoPath'] as String?) ?? '',
      planStatus: PlanStatus.fromId(json['planStatus']),
      sprayTaskId: json['sprayTaskId'] as String?,
      cartProductIds: List<String>.unmodifiable(
        rawCartIds.whereType<String>().where((e) => e.isNotEmpty),
      ),
      agentSummaryText: json['agentSummaryText'] as String?,
      steps: List<PersistedPlanStep>.unmodifiable(
        rawSteps
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => PersistedPlanStep.fromJson(Map<String, dynamic>.from(e))),
      ),
      missingSteps: List<PlanMissingStep>.unmodifiable(
        rawMissing.map(PlanMissingStep.tryFromId).whereType<PlanMissingStep>(),
      ),
      reasonCodes: List<DiagnosisUncertainReason>.unmodifiable(
        rawReasons
            .map(
              (r) => DiagnosisUncertainReason.values.cast<DiagnosisUncertainReason?>().firstWhere(
                    (e) => e?.name == r?.toString(),
                    orElse: () => null,
                  ),
            )
            .whereType<DiagnosisUncertainReason>(),
      ),
      unverifiedFigures: json['unverifiedFigures'] == true,
    );
  }

  final String id;
  final String cropId;
  final DiagnosisOutcome outcome;
  final String? diseaseId;
  final String label;
  final double confidence;
  final DiagnosisSeverity severity;
  final DateTime createdAt;
  final String photoPath;
  final PlanStatus planStatus;
  final String? sprayTaskId;
  final List<String> cartProductIds;
  final String? agentSummaryText;
  final List<PersistedPlanStep> steps;
  final List<PlanMissingStep> missingSteps;
  final List<DiagnosisUncertainReason> reasonCodes;
  final bool unverifiedFigures;

  ScanRecord copyWith({
    DiagnosisOutcome? outcome,
    String? diseaseId,
    bool clearDiseaseId = false,
    String? label,
    double? confidence,
    DiagnosisSeverity? severity,
    String? photoPath,
    PlanStatus? planStatus,
    String? sprayTaskId,
    bool clearSprayTaskId = false,
    List<String>? cartProductIds,
    String? agentSummaryText,
    bool clearAgentSummaryText = false,
    List<PersistedPlanStep>? steps,
    List<PlanMissingStep>? missingSteps,
    List<DiagnosisUncertainReason>? reasonCodes,
    bool? unverifiedFigures,
  }) {
    return ScanRecord(
      id: id,
      cropId: cropId,
      outcome: outcome ?? this.outcome,
      diseaseId: clearDiseaseId ? null : (diseaseId ?? this.diseaseId),
      label: label ?? this.label,
      confidence: confidence ?? this.confidence,
      severity: severity ?? this.severity,
      createdAt: createdAt,
      photoPath: photoPath ?? this.photoPath,
      planStatus: planStatus ?? this.planStatus,
      sprayTaskId: clearSprayTaskId ? null : (sprayTaskId ?? this.sprayTaskId),
      cartProductIds: cartProductIds ?? this.cartProductIds,
      agentSummaryText: clearAgentSummaryText
          ? null
          : (agentSummaryText ?? this.agentSummaryText),
      steps: steps ?? this.steps,
      missingSteps: missingSteps ?? this.missingSteps,
      reasonCodes: reasonCodes ?? this.reasonCodes,
      unverifiedFigures: unverifiedFigures ?? this.unverifiedFigures,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'cropId': cropId,
      'outcome': outcome.name,
      'diseaseId': diseaseId,
      'label': label,
      'confidence': confidence,
      'severity': severity.id,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'photoPath': photoPath,
      'planStatus': planStatus.id,
      'sprayTaskId': sprayTaskId,
      'cartProductIds': cartProductIds,
      'agentSummaryText': agentSummaryText,
      'steps': steps.map((e) => e.toJson()).toList(growable: false),
      'missingSteps': missingSteps.map((e) => e.id).toList(growable: false),
      'reasonCodes': reasonCodes.map((e) => e.name).toList(growable: false),
      'unverifiedFigures': unverifiedFigures,
    };
  }
}
