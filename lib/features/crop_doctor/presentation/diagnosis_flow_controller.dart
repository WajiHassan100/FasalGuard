import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../../agent/domain/agent_events.dart';
import '../../agent/domain/agent_model.dart';
import '../domain/diagnosis_model.dart';
import '../domain/scan_record.dart';
import '../domain/treatment_plan_orchestrator.dart';
import 'crop_doctor_providers.dart';

/// Lifecycle phase of the active Crop Doctor diagnosis & planning workflow.
enum DiagnosisFlowPhase { idle, analyzingImage, planningTreatment, error }

@immutable
class DiagnosisFlowState {
  const DiagnosisFlowState({
    this.phase = DiagnosisFlowPhase.idle,
    this.activeScanId,
    this.cropId,
    this.pendingBytes,
    this.pendingMimeType,
    this.pendingFileExtension,
    this.latestScan,
    this.steps = const <PersistedPlanStep>[],
    this.lastError,
    this.reachedStepLimit = false,
    this.unverifiedFigures = false,
    this.weatherUnavailable = false,
  });

  final DiagnosisFlowPhase phase;
  final String? activeScanId;
  final String? cropId;
  final Uint8List? pendingBytes;
  final String? pendingMimeType;
  final String? pendingFileExtension;
  final ScanRecord? latestScan;
  final List<PersistedPlanStep> steps;
  final AgentError? lastError;
  final bool reachedStepLimit;
  final bool unverifiedFigures;
  final bool weatherUnavailable;

  bool get isRunning =>
      phase == DiagnosisFlowPhase.analyzingImage ||
      phase == DiagnosisFlowPhase.planningTreatment;

  DiagnosisFlowState copyWith({
    DiagnosisFlowPhase? phase,
    String? activeScanId,
    String? cropId,
    Uint8List? pendingBytes,
    bool clearPendingBytes = false,
    String? pendingMimeType,
    String? pendingFileExtension,
    ScanRecord? latestScan,
    bool clearLatestScan = false,
    List<PersistedPlanStep>? steps,
    AgentError? lastError,
    bool clearLastError = false,
    bool? reachedStepLimit,
    bool? unverifiedFigures,
    bool? weatherUnavailable,
  }) {
    return DiagnosisFlowState(
      phase: phase ?? this.phase,
      activeScanId: activeScanId ?? this.activeScanId,
      cropId: cropId ?? this.cropId,
      pendingBytes: clearPendingBytes ? null : (pendingBytes ?? this.pendingBytes),
      pendingMimeType: pendingMimeType ?? this.pendingMimeType,
      pendingFileExtension: pendingFileExtension ?? this.pendingFileExtension,
      latestScan: clearLatestScan ? null : (latestScan ?? this.latestScan),
      steps: steps ?? this.steps,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      reachedStepLimit: reachedStepLimit ?? this.reachedStepLimit,
      unverifiedFigures: unverifiedFigures ?? this.unverifiedFigures,
      weatherUnavailable: weatherUnavailable ?? this.weatherUnavailable,
    );
  }
}

/// Manages real-time diagnosis, quota accounting, treatment planning, retries,
/// cancellation, and manual farmer fallbacks.
class DiagnosisFlowController extends Notifier<DiagnosisFlowState> {
  int _runGeneration = 0;
  StreamSubscription<TreatmentPlanEvent>? _planSubscription;

  @override
  DiagnosisFlowState build() {
    final orchestrator = ref.read(treatmentPlanOrchestratorProvider);
    ref.onDispose(() {
      _planSubscription?.cancel();
      orchestrator.cancelActiveRun();
    });
    return const DiagnosisFlowState();
  }

  /// Creates an active draft scan ID immediately so the UI can navigate to the
  /// result screen and watch vision + tool execution live.
  String startScan({
    required Uint8List bytes,
    required String mimeType,
    required String fileExtension,
    required String cropId,
  }) {
    _cancelInternal();
    final now = ref.read(cropDoctorNowProvider)();
    final scanId = 'scan_${now.toUtc().microsecondsSinceEpoch}';
    final initialStep = PersistedPlanStep(
      id: 'diagnose_leaf_1',
      toolName: 'diagnose_leaf',
      status: AgentStepStatus.running,
      startedAt: now.toUtc(),
      params: <String, String>{'cropId': cropId},
    );

    state = DiagnosisFlowState(
      phase: DiagnosisFlowPhase.analyzingImage,
      activeScanId: scanId,
      cropId: cropId,
      pendingBytes: bytes,
      pendingMimeType: mimeType,
      pendingFileExtension: fileExtension,
      steps: <PersistedPlanStep>[initialStep],
    );

    final runGen = ++_runGeneration;
    unawaited(_executeVisionAndPlan(scanId: scanId, runGen: runGen));
    return scanId;
  }

  /// Retries either the failed vision diagnosis (reusing the same photo without
  /// re-counting quota until it succeeds) OR the post-diagnosis treatment plan.
  Future<void> retryScan(String scanId) async {
    if (state.isRunning) return;

    if (state.activeScanId == scanId &&
        state.pendingBytes != null &&
        state.cropId != null) {
      final now = ref.read(cropDoctorNowProvider)();
      state = state.copyWith(
        phase: DiagnosisFlowPhase.analyzingImage,
        clearLastError: true,
        weatherUnavailable: false,
        steps: <PersistedPlanStep>[
          PersistedPlanStep(
            id: 'diagnose_leaf_1',
            toolName: 'diagnose_leaf',
            status: AgentStepStatus.running,
            startedAt: now.toUtc(),
            params: <String, String>{'cropId': state.cropId!},
          ),
        ],
      );
      final runGen = ++_runGeneration;
      await _executeVisionAndPlan(scanId: scanId, runGen: runGen);
      return;
    }

    final existing = await ref.read(scanRepositoryProvider).getById(scanId);
    if (existing == null || existing.outcome != DiagnosisOutcome.diseased) {
      return;
    }

    _cancelInternal();
    final runGen = ++_runGeneration;
    state = DiagnosisFlowState(
      phase: DiagnosisFlowPhase.planningTreatment,
      activeScanId: existing.id,
      cropId: existing.cropId,
      latestScan: existing,
      steps: existing.steps,
    );
    await _runTreatmentPlan(scan: existing, runGen: runGen);
  }

  Future<void> cancelCurrentRun() async {
    _cancelInternal();
    final existing = state.latestScan;
    final failedSteps = state.steps
        .map(
          (step) => step.status == AgentStepStatus.running
              ? PersistedPlanStep(
                  id: step.id,
                  toolName: step.toolName,
                  status: AgentStepStatus.failed,
                  startedAt: step.startedAt,
                  finishedAt: ref.read(cropDoctorNowProvider)().toUtc(),
                  sideEffect: step.sideEffect,
                  params: step.params,
                  errorCode: 'cancelled',
                )
              : step,
        )
        .toList(growable: false);

    if (existing != null && existing.outcome == DiagnosisOutcome.diseased) {
      final updated = existing.copyWith(
        planStatus: PlanStatus.failed,
        steps: failedSteps,
      );
      await ref.read(scanRecordsProvider.notifier).saveRecord(updated);
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: DiagnosisFlowPhase.error,
        latestScan: updated,
        steps: failedSteps,
        lastError: const AgentError(type: AgentErrorType.cancelled),
      );
      return;
    }

    state = state.copyWith(
      phase: DiagnosisFlowPhase.error,
      steps: failedSteps,
      lastError: const AgentError(type: AgentErrorType.cancelled),
    );
  }

  Future<void> completeSprayManually(String scanId) async {
    final scan = await ref.read(scanRepositoryProvider).getById(scanId);
    if (scan == null) return;
    final updated = await ref
        .read(treatmentPlanOrchestratorProvider)
        .completeSprayManually(scan);
    if (!ref.mounted) return;
    await ref.read(scanRecordsProvider.notifier).saveRecord(updated);
    if (!ref.mounted) return;
    if (state.activeScanId == scanId || state.latestScan?.id == scanId) {
      state = state.copyWith(
        phase: DiagnosisFlowPhase.idle,
        latestScan: updated,
        steps: updated.steps,
        clearLastError: true,
        weatherUnavailable: false,
      );
    }
  }

  Future<void> addMedicineManually(String scanId) async {
    final scan = await ref.read(scanRepositoryProvider).getById(scanId);
    if (scan == null) return;
    final updated = await ref
        .read(treatmentPlanOrchestratorProvider)
        .addMedicineManually(scan);
    if (!ref.mounted) return;
    await ref.read(scanRecordsProvider.notifier).saveRecord(updated);
    if (!ref.mounted) return;
    if (state.activeScanId == scanId || state.latestScan?.id == scanId) {
      state = state.copyWith(
        phase: DiagnosisFlowPhase.idle,
        latestScan: updated,
        steps: updated.steps,
        clearLastError: true,
      );
    }
  }

  Future<void> _executeVisionAndPlan({
    required String scanId,
    required int runGen,
  }) async {
    final bytes = state.pendingBytes;
    final mimeType = state.pendingMimeType;
    final fileExt = state.pendingFileExtension ?? 'jpg';
    final cropId = state.cropId;
    if (bytes == null || mimeType == null || cropId == null) return;

    final started = ref.read(cropDoctorNowProvider)().toUtc();
    final DiagnosisResult diagnosis;
    try {
      diagnosis = await ref.read(diagnosisServiceProvider).diagnose(
            imageBytes: bytes,
            mimeType: mimeType,
            cropId: cropId,
          );
    } on AgentError catch (e) {
      if (!ref.mounted || runGen != _runGeneration) return;
      final failedAt = ref.read(cropDoctorNowProvider)().toUtc();
      state = state.copyWith(
        phase: DiagnosisFlowPhase.error,
        lastError: e,
        steps: <PersistedPlanStep>[
          PersistedPlanStep(
            id: 'diagnose_leaf_1',
            toolName: 'diagnose_leaf',
            status: AgentStepStatus.failed,
            startedAt: started,
            finishedAt: failedAt,
            elapsedMs: failedAt.difference(started).inMilliseconds,
            errorCode: e.type.name,
            params: <String, String>{'cropId': cropId},
          ),
        ],
      );
      return;
    } catch (e) {
      if (!ref.mounted || runGen != _runGeneration) return;
      final failedAt = ref.read(cropDoctorNowProvider)().toUtc();
      state = state.copyWith(
        phase: DiagnosisFlowPhase.error,
        lastError: AgentError(
          type: AgentErrorType.invalidResponse,
          technicalDetail: e.toString(),
        ),
        steps: <PersistedPlanStep>[
          PersistedPlanStep(
            id: 'diagnose_leaf_1',
            toolName: 'diagnose_leaf',
            status: AgentStepStatus.failed,
            startedAt: started,
            finishedAt: failedAt,
            elapsedMs: failedAt.difference(started).inMilliseconds,
            errorCode: 'diagnosisFailed',
            params: <String, String>{'cropId': cropId},
          ),
        ],
      );
      return;
    }

    if (!ref.mounted || runGen != _runGeneration) return;

    final finished = ref.read(cropDoctorNowProvider)().toUtc();
    final photoPath = await ref
        .read(scanRepositoryProvider)
        .savePhotoBytes(scanId, bytes, extension: fileExt);
    if (!ref.mounted || runGen != _runGeneration) return;

    // Count monthly free scan ONLY once diagnosis completes cleanly.
    await ref.read(scanQuotaProvider.notifier).recordSuccessfulScan();
    if (!ref.mounted || runGen != _runGeneration) return;

    final diagnoseStep = PersistedPlanStep(
      id: 'diagnose_leaf_1',
      toolName: 'diagnose_leaf',
      status: AgentStepStatus.done,
      startedAt: started,
      finishedAt: finished,
      elapsedMs: finished.difference(started).inMilliseconds,
      params: <String, String>{'cropId': cropId},
    );

    final initialRecord = ScanRecord(
      id: scanId,
      cropId: cropId,
      outcome: diagnosis.outcome,
      diseaseId: diagnosis.disease?.id,
      label: diagnosis.label,
      confidence: diagnosis.confidence,
      severity: diagnosis.severity,
      createdAt: finished,
      photoPath: photoPath,
      planStatus: diagnosis.outcome == DiagnosisOutcome.diseased
          ? PlanStatus.partial
          : PlanStatus.notNeeded,
      steps: <PersistedPlanStep>[diagnoseStep],
      reasonCodes: diagnosis.reasonCodes,
    );

    await ref.read(scanRecordsProvider.notifier).saveRecord(initialRecord);
    if (!ref.mounted || runGen != _runGeneration) return;

    if (diagnosis.outcome != DiagnosisOutcome.diseased) {
      state = state.copyWith(
        phase: DiagnosisFlowPhase.idle,
        clearPendingBytes: true,
        latestScan: initialRecord,
        steps: initialRecord.steps,
        clearLastError: true,
      );
      return;
    }

    state = state.copyWith(
      phase: DiagnosisFlowPhase.planningTreatment,
      clearPendingBytes: true,
      latestScan: initialRecord,
      steps: initialRecord.steps,
      clearLastError: true,
    );

    await _runTreatmentPlan(scan: initialRecord, runGen: runGen);
  }

  Future<void> _runTreatmentPlan({
    required ScanRecord scan,
    required int runGen,
  }) async {
    final localeCode = ref.read(localeControllerProvider).storageCode;
    final orchestrator = ref.read(treatmentPlanOrchestratorProvider);

    final completer = Completer<void>();
    await _planSubscription?.cancel();
    _planSubscription = orchestrator
        .runPlanForScan(scan: scan, localeCode: localeCode)
        .listen(
          (event) {
            if (!ref.mounted || runGen != _runGeneration) return;
            switch (event) {
              case PlanTimelineUpdated(:final scan, :final steps):
                state = state.copyWith(
                  phase: DiagnosisFlowPhase.planningTreatment,
                  latestScan: scan,
                  steps: steps,
                );
              case PlanCompleted(
                :final scan,
                :final reachedStepLimit,
                :final unverifiedFigures,
                :final weatherUnavailable,
              ):
                unawaited(ref.read(scanRecordsProvider.notifier).saveRecord(scan));
                state = state.copyWith(
                  phase: DiagnosisFlowPhase.idle,
                  latestScan: scan,
                  steps: scan.steps,
                  reachedStepLimit: reachedStepLimit,
                  unverifiedFigures: unverifiedFigures,
                  weatherUnavailable: weatherUnavailable,
                  clearLastError: true,
                );
              case PlanFailed(:final scan, :final error, :final steps):
                unawaited(ref.read(scanRecordsProvider.notifier).saveRecord(scan));
                state = state.copyWith(
                  phase: DiagnosisFlowPhase.error,
                  latestScan: scan,
                  steps: steps,
                  lastError: error,
                  weatherUnavailable: steps.any(
                    (s) =>
                        s.status == AgentStepStatus.failed &&
                        (s.errorCode == 'weatherUnavailable' ||
                            s.toolName == 'get_weather_forecast'),
                  ),
                );
            }
          },
          onError: (Object error) {
            if (!ref.mounted || runGen != _runGeneration) return;
            state = state.copyWith(
              phase: DiagnosisFlowPhase.error,
              lastError: error is AgentError
                  ? error
                  : AgentError(
                      type: AgentErrorType.invalidResponse,
                      technicalDetail: error.toString(),
                    ),
            );
            if (!completer.isCompleted) completer.complete();
          },
          onDone: () {
            if (!completer.isCompleted) completer.complete();
          },
        );

    await completer.future;
  }

  void _cancelInternal() {
    _runGeneration += 1;
    _planSubscription?.cancel();
    _planSubscription = null;
    ref.read(treatmentPlanOrchestratorProvider).cancelActiveRun();
  }
}

final diagnosisFlowControllerProvider =
    NotifierProvider<DiagnosisFlowController, DiagnosisFlowState>(
      DiagnosisFlowController.new,
    );
