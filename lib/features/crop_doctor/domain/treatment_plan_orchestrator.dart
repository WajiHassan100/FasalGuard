import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../agent/domain/agent_events.dart';
import '../../agent/domain/agent_model.dart';
import '../../agent/domain/agent_runner.dart';
import '../../agent/domain/agent_tool.dart';
import '../../agent/domain/agent_tool_registry.dart';
import '../../cart/domain/cart_action_result.dart';
import '../../cart/domain/cart_item.dart';
import '../../diseases/domain/disease.dart';
import '../../diseases/domain/disease_repository.dart';
import '../../diseases/domain/treatment.dart';
import '../../diseases/domain/treatment_repository.dart';
import '../../profile/domain/farm_profile.dart';
import '../../scheduler/domain/spray_scheduler_service.dart';
import '../../scheduler/domain/spray_task.dart';
import '../../store/domain/product.dart';
import '../../store/domain/product_repository.dart';
import '../../weather/domain/karachi_time.dart';
import 'plan_verifier.dart';
import 'scan_record.dart';

/// Streamed lifecycle events produced while planning a confirmed Crop Doctor diagnosis.
@immutable
sealed class TreatmentPlanEvent {
  const TreatmentPlanEvent();
}

final class PlanTimelineUpdated extends TreatmentPlanEvent {
  const PlanTimelineUpdated({
    required this.scan,
    required this.steps,
  });

  final ScanRecord scan;
  final List<PersistedPlanStep> steps;
}

final class PlanCompleted extends TreatmentPlanEvent {
  const PlanCompleted({
    required this.scan,
    required this.verification,
    required this.reachedStepLimit,
    required this.unverifiedFigures,
    required this.weatherUnavailable,
  });

  final ScanRecord scan;
  final PlanVerificationResult verification;
  final bool reachedStepLimit;
  final bool unverifiedFigures;
  final bool weatherUnavailable;
}

final class PlanFailed extends TreatmentPlanEvent {
  const PlanFailed({
    required this.scan,
    required this.error,
    required this.steps,
  });

  final ScanRecord scan;
  final AgentError error;
  final List<PersistedPlanStep> steps;
}

/// Coordinates post-diagnosis agent execution, real-state verification,
/// one-shot corrective retries, and farmer fallback completions.
class TreatmentPlanOrchestrator {
  TreatmentPlanOrchestrator({
    required this.model,
    required this.baseRegistry,
    required this.diseaseRepository,
    required this.treatmentRepository,
    required this.productRepository,
    required this.spraySchedulerService,
    required this.addProductManuallyToCart,
    required this.readSprayTasks,
    required this.readCartItems,
    required this.readFarmProfile,
    required this.scanRepositorySave,
    this.verifier = const PlanVerifier(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AgentModel model;
  final AgentToolRegistry baseRegistry;
  final DiseaseRepository diseaseRepository;
  final TreatmentRepository treatmentRepository;
  final ProductRepository productRepository;
  final SpraySchedulerService spraySchedulerService;
  final Future<CartActionResult> Function(
    String productId,
    int quantity,
    String? diseaseId,
  ) addProductManuallyToCart;
  final List<SprayTask> Function() readSprayTasks;
  final List<CartItem> Function() readCartItems;
  final FarmProfile? Function() readFarmProfile;
  final Future<void> Function(ScanRecord scan) scanRepositorySave;
  final PlanVerifier verifier;
  final DateTime Function() _now;

  AgentRunner? _activeRunner;
  bool _cancelled = false;

  void cancelActiveRun() {
    _cancelled = true;
    _activeRunner?.cancel();
  }

  /// Runs or resumes the autonomous treatment plan for a diagnosed [scan].
  ///
  /// Re-runs are idempotent: existing non-cancelled spray tasks for [scan] are
  /// preserved without duplicate scheduling, and `add_to_cart` avoids
  /// incrementing quantities already queued by the agent for the same disease.
  Stream<TreatmentPlanEvent> runPlanForScan({
    required ScanRecord scan,
    required String localeCode,
  }) async* {
    _cancelled = false;
    final diseaseId = scan.diseaseId;
    if (diseaseId == null || diseaseId.isEmpty) {
      return;
    }

    final Disease disease;
    try {
      disease = await diseaseRepository.getById(diseaseId);
    } on DataUnavailable {
      yield PlanFailed(
        scan: scan.copyWith(planStatus: PlanStatus.failed),
        error: const AgentError(
          type: AgentErrorType.invalidResponse,
          technicalDetail: 'Disease not found for treatment planning.',
        ),
        steps: scan.steps,
      );
      return;
    }

    Treatment? treatment;
    try {
      treatment = await treatmentRepository.getForDisease(disease.id);
    } on DataUnavailable {
      treatment = null;
    }

    final diagnosisStep = _ensureDiagnosisStep(scan);
    final persistedSteps = <PersistedPlanStep>[diagnosisStep];
    var workingScan = scan.copyWith(steps: persistedSteps);
    yield PlanTimelineUpdated(scan: workingScan, steps: persistedSteps);

    final initialTaskIds = readSprayTasks().map((task) => task.id).toSet();
    final runStart = _now();
    SprayTask? findLinkedOrRunTask() {
      final tasks = readSprayTasks();
      if (workingScan.sprayTaskId != null &&
          workingScan.sprayTaskId!.isNotEmpty) {
        for (final task in tasks) {
          if (task.id == workingScan.sprayTaskId &&
              task.status != SprayTaskStatus.cancelled) {
            return task;
          }
        }
      }
      for (final task in tasks) {
        if (!initialTaskIds.contains(task.id) &&
            task.diseaseId == disease.id &&
            task.status != SprayTaskStatus.cancelled &&
            !task.createdAt.isBefore(runStart.subtract(const Duration(seconds: 5)))) {
          return task;
        }
      }
      return null;
    }

    final scopedRegistry = _buildScopedRegistry(
      hasChemicalControl: disease.hasChemicalControl,
      existingTaskLookup: findLinkedOrRunTask,
    );

    final profile = readFarmProfile();
    final round1Prompt = _buildRoundOnePrompt(
      disease: disease,
      cropId: scan.cropId,
      acres: profile?.landAcres ?? 1.0,
      cityId: profile?.cityId,
      existingTask: findLinkedOrRunTask(),
    );
    final systemHints = _buildSystemHints(
      disease: disease,
      cropId: scan.cropId,
      scanId: scan.id,
      acres: profile?.landAcres ?? 1.0,
      existingTask: findLinkedOrRunTask(),
    );

    final round1Steps = <AgentStep>[];
    String? assistantText;
    var unverifiedFigures = false;
    var reachedStepLimit = false;
    var updatedHistory = const <AgentMessage>[];
    AgentError? terminalError;

    final runner = AgentRunner(
      model: model,
      registry: scopedRegistry,
      now: _now,
    );
    _activeRunner = runner;

    await for (final event in runner.run(
      AgentRequest(
        userText: round1Prompt,
        locale: localeCode,
        systemContextHints: systemHints,
      ),
    )) {
      if (_cancelled) break;
      switch (event) {
        case AgentStarted():
          break;
        case StepStarted(:final step):
          _upsertAgentStep(round1Steps, step);
          final merged = _mergeSteps(diagnosisStep, round1Steps);
          yield PlanTimelineUpdated(
            scan: workingScan.copyWith(steps: merged),
            steps: merged,
          );
        case StepFinished(:final step):
          _upsertAgentStep(round1Steps, step);
          final merged = _mergeSteps(diagnosisStep, round1Steps);
          yield PlanTimelineUpdated(
            scan: workingScan.copyWith(steps: merged),
            steps: merged,
          );
        case AssistantMessage():
          assistantText = event.text;
          updatedHistory = event.updatedHistory;
          unverifiedFigures = event.unverifiedFigures;
          reachedStepLimit = event.reachedStepLimit;
        case AgentFailed(:final error):
          terminalError = error;
        case AgentFinished():
          break;
      }
    }

    if (_cancelled) {
      terminalError = const AgentError(type: AgentErrorType.cancelled);
    }

    final postRound1LinkedTask = findLinkedOrRunTask();
    if (postRound1LinkedTask != null) {
      workingScan = workingScan.copyWith(sprayTaskId: postRound1LinkedTask.id);
    }

    if (terminalError != null) {
      final merged = _mergeSteps(diagnosisStep, round1Steps);
      final verification = verifier.verify(
        disease: disease,
        treatment: treatment,
        tasks: readSprayTasks(),
        cartItems: readCartItems(),
        now: _now(),
        linkedSprayTaskId: workingScan.sprayTaskId,
        linkedCartProductIds: workingScan.cartProductIds,
      );
      final failedScan = workingScan.copyWith(
        planStatus: _statusOnFailure(verification),
        sprayTaskId: verification.sprayTask?.id ?? workingScan.sprayTaskId,
        cartProductIds: verification.cartProductIds.isNotEmpty
            ? verification.cartProductIds
            : workingScan.cartProductIds,
        steps: merged,
        missingSteps: verification.missingSteps,
      );
      await scanRepositorySave(failedScan);
      yield PlanFailed(scan: failedScan, error: terminalError, steps: merged);
      return;
    }

    var verification = verifier.verify(
      disease: disease,
      treatment: treatment,
      tasks: readSprayTasks(),
      cartItems: readCartItems(),
      now: _now(),
      linkedSprayTaskId: workingScan.sprayTaskId,
      linkedCartProductIds: workingScan.cartProductIds,
    );

    final allAgentSteps = List<AgentStep>.of(round1Steps);
    final weatherFailedInRound1 = _didWeatherFail(allAgentSteps);

    if (disease.hasChemicalControl &&
        verification.missingSteps.isNotEmpty &&
        !weatherFailedInRound1 &&
        !_cancelled) {
      final correctivePrompt = _buildCorrectivePrompt(
        disease: disease,
        cropId: scan.cropId,
        treatment: treatment,
        missingSteps: verification.missingSteps,
      );

      final round2Steps = <AgentStep>[];
      final round2Runner = AgentRunner(
        model: model,
        registry: _buildScopedRegistry(
          hasChemicalControl: disease.hasChemicalControl,
          existingTaskLookup: findLinkedOrRunTask,
        ),
        now: _now,
      );
      _activeRunner = round2Runner;

      AgentError? correctiveError;
      await for (final event in round2Runner.run(
        AgentRequest(
          userText: correctivePrompt,
          locale: localeCode,
          history: updatedHistory,
          systemContextHints: systemHints,
        ),
      )) {
        if (_cancelled) break;
        switch (event) {
          case AgentStarted():
            break;
          case StepStarted(:final step):
            _upsertAgentStep(round2Steps, step);
            final merged = _mergeSteps(
              diagnosisStep,
              <AgentStep>[...allAgentSteps, ...round2Steps],
            );
            yield PlanTimelineUpdated(
              scan: workingScan.copyWith(steps: merged),
              steps: merged,
            );
          case StepFinished(:final step):
            _upsertAgentStep(round2Steps, step);
            final merged = _mergeSteps(
              diagnosisStep,
              <AgentStep>[...allAgentSteps, ...round2Steps],
            );
            yield PlanTimelineUpdated(
              scan: workingScan.copyWith(steps: merged),
              steps: merged,
            );
          case AssistantMessage():
            if (event.text.trim().isNotEmpty) {
              assistantText = event.text;
            }
            unverifiedFigures = unverifiedFigures || event.unverifiedFigures;
            reachedStepLimit = reachedStepLimit || event.reachedStepLimit;
          case AgentFailed(:final error):
            correctiveError = error;
          case AgentFinished():
            break;
        }
      }

      allAgentSteps.addAll(round2Steps);
      final linkedAfterRound2 = findLinkedOrRunTask();
      verification = verifier.verify(
        disease: disease,
        treatment: treatment,
        tasks: readSprayTasks(),
        cartItems: readCartItems(),
        now: _now(),
        linkedSprayTaskId: linkedAfterRound2?.id ?? workingScan.sprayTaskId,
        linkedCartProductIds: workingScan.cartProductIds,
      );

      if (correctiveError != null && verification.missingSteps.isNotEmpty) {
        final merged = _mergeSteps(diagnosisStep, allAgentSteps);
        final partialScan = workingScan.copyWith(
          planStatus: PlanStatus.partial,
          sprayTaskId: verification.sprayTask?.id ?? workingScan.sprayTaskId,
          cartProductIds: verification.cartProductIds,
          agentSummaryText: assistantText,
          steps: merged,
          missingSteps: verification.missingSteps,
          unverifiedFigures: unverifiedFigures,
        );
        await scanRepositorySave(partialScan);
        yield PlanFailed(
          scan: partialScan,
          error: correctiveError,
          steps: merged,
        );
        return;
      }
    }

    _activeRunner = null;
    final finalSteps = _mergeSteps(diagnosisStep, allAgentSteps);
    final linkedFinalTask = findLinkedOrRunTask() ?? verification.sprayTask;
    final completedScan = workingScan.copyWith(
      planStatus: verification.planStatus,
      sprayTaskId: linkedFinalTask?.id,
      clearSprayTaskId: linkedFinalTask == null,
      cartProductIds: verification.cartProductIds,
      agentSummaryText: assistantText,
      steps: finalSteps,
      missingSteps: verification.missingSteps,
      unverifiedFigures: unverifiedFigures,
    );
    await scanRepositorySave(completedScan);

    yield PlanCompleted(
      scan: completedScan,
      verification: verification,
      reachedStepLimit: reachedStepLimit,
      unverifiedFigures: unverifiedFigures,
      weatherUnavailable: _didWeatherFail(allAgentSteps),
    );
  }

  /// Farmer-triggered fallback when agent skipped or failed spray scheduling.
  Future<ScanRecord> completeSprayManually(ScanRecord scan) async {
    final diseaseId = scan.diseaseId;
    if (diseaseId == null || diseaseId.isEmpty) return scan;

    final disease = await diseaseRepository.getById(diseaseId);
    Treatment? treatment;
    try {
      treatment = await treatmentRepository.getForDisease(diseaseId);
    } on DataUnavailable {
      treatment = null;
    }

    String? productId;
    if (treatment != null && treatment.medicineProductIds.isNotEmpty) {
      productId = treatment.medicineProductIds.first;
    }

    final started = _now();
    final scheduled = await spraySchedulerService.scheduleSpray(
      cropId: scan.cropId,
      diseaseId: disease.id,
      productId: productId,
      treatment: treatment,
      createdBy: SprayTaskSource.user,
    );
    final finished = _now();

    final manualStep = PersistedPlanStep(
      id: 'manual_spray_${finished.microsecondsSinceEpoch}',
      toolName: 'schedule_spray',
      status: AgentStepStatus.done,
      sideEffect: true,
      startedAt: started,
      finishedAt: finished,
      elapsedMs: finished.difference(started).inMilliseconds,
      params: <String, String>{'cropId': scan.cropId},
      doneByUser: true,
    );

    final updatedSteps = List<PersistedPlanStep>.unmodifiable(<PersistedPlanStep>[
      ...scan.steps,
      manualStep,
    ]);
    final verification = verifier.verify(
      disease: disease,
      treatment: treatment,
      tasks: readSprayTasks(),
      cartItems: readCartItems(),
      now: _now(),
      linkedSprayTaskId: scheduled.task.id,
      linkedCartProductIds: scan.cartProductIds,
    );

    final updatedScan = scan.copyWith(
      planStatus: verification.planStatus,
      sprayTaskId: scheduled.task.id,
      cartProductIds: verification.cartProductIds.isNotEmpty
          ? verification.cartProductIds
          : scan.cartProductIds,
      steps: updatedSteps,
      missingSteps: verification.missingSteps,
    );
    await scanRepositorySave(updatedScan);
    return updatedScan;
  }

  /// Farmer-triggered fallback when agent skipped or failed adding medicine to cart.
  Future<ScanRecord> addMedicineManually(ScanRecord scan) async {
    final diseaseId = scan.diseaseId;
    if (diseaseId == null || diseaseId.isEmpty) return scan;

    final disease = await diseaseRepository.getById(diseaseId);
    final treatment = await treatmentRepository.getForDisease(diseaseId);

    Product? selectedProduct;
    for (final id in treatment.medicineProductIds) {
      try {
        final candidate = await productRepository.getById(id);
        if (candidate.inStock) {
          selectedProduct = candidate;
          break;
        }
      } on DataUnavailable {
        continue;
      }
    }
    if (selectedProduct == null) {
      throw DataUnavailable(
        'No in-stock medicine available for $diseaseId',
        entity: 'product',
        id: diseaseId,
      );
    }

    final started = _now();
    await addProductManuallyToCart(selectedProduct.id, 1, disease.id);
    final finished = _now();

    final manualStep = PersistedPlanStep(
      id: 'manual_cart_${finished.microsecondsSinceEpoch}',
      toolName: 'add_to_cart',
      status: AgentStepStatus.done,
      sideEffect: true,
      startedAt: started,
      finishedAt: finished,
      elapsedMs: finished.difference(started).inMilliseconds,
      params: <String, String>{'productId': selectedProduct.id},
      doneByUser: true,
    );

    final mergedCartIds = <String>{
      ...scan.cartProductIds,
      selectedProduct.id,
    }.toList(growable: false);

    final updatedSteps = List<PersistedPlanStep>.unmodifiable(<PersistedPlanStep>[
      ...scan.steps,
      manualStep,
    ]);
    final verification = verifier.verify(
      disease: disease,
      treatment: treatment,
      tasks: readSprayTasks(),
      cartItems: readCartItems(),
      now: _now(),
      linkedSprayTaskId: scan.sprayTaskId,
      linkedCartProductIds: mergedCartIds,
    );

    final updatedScan = scan.copyWith(
      planStatus: verification.planStatus,
      sprayTaskId: verification.sprayTask?.id ?? scan.sprayTaskId,
      cartProductIds: verification.cartProductIds,
      steps: updatedSteps,
      missingSteps: verification.missingSteps,
    );
    await scanRepositorySave(updatedScan);
    return updatedScan;
  }

  PersistedPlanStep _ensureDiagnosisStep(ScanRecord scan) {
    for (final step in scan.steps) {
      if (step.toolName == 'diagnose_leaf' &&
          step.status == AgentStepStatus.done) {
        return step;
      }
    }
    final ts = scan.createdAt;
    return PersistedPlanStep(
      id: 'diagnose_leaf_1',
      toolName: 'diagnose_leaf',
      status: AgentStepStatus.done,
      startedAt: ts,
      finishedAt: ts,
      elapsedMs: 0,
      params: <String, String>{'cropId': scan.cropId},
    );
  }

  AgentToolRegistry _buildScopedRegistry({
    required bool hasChemicalControl,
    required SprayTask? Function() existingTaskLookup,
  }) {
    final tools = <AgentTool>[];
    for (final tool in baseRegistry.tools) {
      if (!hasChemicalControl &&
          (tool.name == 'schedule_spray' || tool.name == 'add_to_cart')) {
        continue;
      }
      if (tool.name == 'schedule_spray') {
        tools.add(
          _IdempotentScheduleSprayProxyTool(
            delegate: tool,
            existingTaskLookup: existingTaskLookup,
          ),
        );
      } else {
        tools.add(tool);
      }
    }
    return AgentToolRegistry(tools: tools);
  }

  void _upsertAgentStep(List<AgentStep> steps, AgentStep incoming) {
    final idx = steps.indexWhere((s) => s.id == incoming.id);
    if (idx == -1) {
      steps.add(incoming);
    } else {
      steps[idx] = incoming;
    }
  }

  List<PersistedPlanStep> _mergeSteps(
    PersistedPlanStep diagnosisStep,
    List<AgentStep> agentSteps,
  ) {
    return List<PersistedPlanStep>.unmodifiable(<PersistedPlanStep>[
      diagnosisStep,
      for (final step in agentSteps) PersistedPlanStep.fromAgentStep(step),
    ]);
  }

  bool _didWeatherFail(List<AgentStep> steps) {
    return steps.any(
      (step) =>
          step.status == AgentStepStatus.failed &&
          (step.errorCode == 'weatherUnavailable' ||
              step.toolName == 'get_weather_forecast' ||
              (step.toolName == 'schedule_spray' &&
                  step.errorCode == 'weatherUnavailable')),
    );
  }

  PlanStatus _statusOnFailure(PlanVerificationResult verification) {
    if (verification.planStatus == PlanStatus.complete) {
      return PlanStatus.complete;
    }
    if (verification.sprayTask != null ||
        verification.cartProductIds.isNotEmpty) {
      return PlanStatus.partial;
    }
    return PlanStatus.failed;
  }

  String _buildSystemHints({
    required Disease disease,
    required String cropId,
    required String scanId,
    required double acres,
    required SprayTask? existingTask,
  }) {
    final lines = <String>[
      'Confirmed Crop Doctor leaf diagnosis (do NOT re-diagnose or change diseaseId):',
      '- scanId: $scanId',
      '- cropId: $cropId',
      '- diseaseId: ${disease.id}',
      '- hasChemicalControl: ${disease.hasChemicalControl}',
      '- farmAcres: $acres',
    ];
    if (existingTask != null) {
      final dateStr = _isoDate(existingTask.scheduledDate);
      lines.add(
        '- existingActiveSprayTaskId: ${existingTask.id} on $dateStr (${existingTask.window.name}) — do NOT duplicate scheduling.',
      );
    }
    return lines.join('\n');
  }

  String _buildRoundOnePrompt({
    required Disease disease,
    required String cropId,
    required double acres,
    required String? cityId,
    required SprayTask? existingTask,
  }) {
    if (!disease.hasChemicalControl) {
      return 'Diagnosed confirmed non-chemical disease "${disease.id}" on crop "$cropId". '
          'Call get_treatment with diseaseId="${disease.id}". '
          'Do NOT recommend or mention scheduling a chemical spray or adding chemical medicine to cart. '
          'Give clear cultural and field-management advice grounded strictly in the treatment data.';
    }

    final scheduleNote = existingTask == null
        ? 'Then check weather / call schedule_spray with cropId="$cropId", diseaseId="${disease.id}", and reason to book the safest spray window.'
        : 'A spray task (${existingTask.id}) is already scheduled on ${_isoDate(existingTask.scheduledDate)}; skip creating another spray task unless verifying weather.';

    return 'Diagnosed confirmed disease "${disease.id}" on crop "$cropId" '
        '($acres acres${cityId != null ? ', city $cityId' : ''}). '
        'Follow these exact steps:\n'
        '1. Call get_treatment(diseaseId="${disease.id}").\n'
        '2. $scheduleNote\n'
        '3. Call list_products(diseaseId="${disease.id}") and add_to_cart(productId=<first suitable in-stock catalog product from treatment>, quantity=1, diseaseId="${disease.id}", reason="Recommended treatment for ${disease.id}") without preferring sponsored items.\n'
        '4. Give a brief, clear summary mentioning demo dosage needs confirmation with an agri expert.';
  }

  String _buildCorrectivePrompt({
    required Disease disease,
    required String cropId,
    required Treatment? treatment,
    required List<PlanMissingStep> missingSteps,
  }) {
    final actions = <String>[];
    if (missingSteps.contains(PlanMissingStep.treatmentLookup)) {
      actions.add('get_treatment(diseaseId="${disease.id}")');
    }
    if (missingSteps.contains(PlanMissingStep.spraySchedule)) {
      actions.add(
        'schedule_spray(cropId="$cropId", diseaseId="${disease.id}", reason="Treatment for ${disease.id}")',
      );
    }
    if (missingSteps.contains(PlanMissingStep.cartItem)) {
      final preferredId = treatment?.medicineProductIds.isNotEmpty == true
          ? treatment!.medicineProductIds.first
          : '';
      final hint = preferredId.isEmpty ? 'from list_products(diseaseId="${disease.id}")' : 'such as "$preferredId"';
      actions.add(
        'add_to_cart(productId=$hint, quantity=1, diseaseId="${disease.id}", reason="Recommended for ${disease.id}")',
      );
    }
    return 'Some required steps are still incomplete for confirmed "${disease.id}": '
        '${actions.join(' and ')}. Execute ONLY those missing tool calls now and summarize cleanly.';
  }

  String _isoDate(DateTime date) {
    final day = KarachiTime.karachiDay(date);
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '${day.year}-$m-$d';
  }
}

class _IdempotentScheduleSprayProxyTool extends AgentTool {
  _IdempotentScheduleSprayProxyTool({
    required this.delegate,
    required this.existingTaskLookup,
  });

  final AgentTool delegate;
  final SprayTask? Function() existingTaskLookup;

  @override
  String get name => delegate.name;

  @override
  String get description => delegate.description;

  @override
  bool get sideEffect => delegate.sideEffect;

  @override
  Map<String, AgentParamSchema> get parameters => delegate.parameters;

  @override
  List<String> get requiredParameters => delegate.requiredParameters;

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) {
    final existing = existingTaskLookup();
    if (existing != null) {
      final day = KarachiTime.karachiDay(existing.scheduledDate);
      final m = day.month.toString().padLeft(2, '0');
      final d = day.day.toString().padLeft(2, '0');
      final dateStr = '${day.year}-$m-$d';
      return Future<ToolResult>.value(
        ToolResult.success(
          data: <String, Object?>{
            'status': 'alreadyScheduled',
            'taskId': existing.id,
            'cropId': existing.cropId,
            'scheduledDate': dateStr,
            'window': existing.window.name,
            'isSafe': existing.status != SprayTaskStatus.needsAttention,
          },
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{
              'cropId': existing.cropId,
              'date': dateStr,
            },
          ),
        ),
      );
    }
    return delegate.execute(args, context);
  }
}
