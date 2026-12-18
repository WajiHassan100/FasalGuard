import 'package:flutter/foundation.dart';

import 'agent_model.dart';

/// Lifecycle status of one tool invocation displayed in the timeline UI.
enum AgentStepStatus { running, done, failed }

/// Single tracked tool execution step within an [AgentRunner] turn.
@immutable
class AgentStep {
  const AgentStep({
    required this.id,
    required this.toolName,
    required this.status,
    required this.startedAt,
    this.params = const <String, String>{},
    this.sideEffect = false,
    this.finishedAt,
    this.errorCode,
    this.elapsedMs,
    this.isTruncatedResult = false,
    this.debugArgs,
    this.debugResultBytes,
    this.doneByUser = false,
  });

  final String id;
  final String toolName;
  final Map<String, String> params;
  final AgentStepStatus status;
  final bool sideEffect;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final String? errorCode;
  final int? elapsedMs;
  final bool isTruncatedResult;

  /// True when the farmer completed this step manually (e.g. fallback button).
  final bool doneByUser;

  /// Populated strictly in memory for the debug-only Agent Console toggle.
  final Map<String, Object?>? debugArgs;
  final int? debugResultBytes;

  AgentStep copyWith({
    Map<String, String>? params,
    AgentStepStatus? status,
    bool? sideEffect,
    DateTime? finishedAt,
    String? errorCode,
    int? elapsedMs,
    bool? isTruncatedResult,
    int? debugResultBytes,
    bool? doneByUser,
  }) {
    return AgentStep(
      id: id,
      toolName: toolName,
      params: params ?? this.params,
      status: status ?? this.status,
      sideEffect: sideEffect ?? this.sideEffect,
      startedAt: startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      errorCode: errorCode ?? this.errorCode,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      isTruncatedResult: isTruncatedResult ?? this.isTruncatedResult,
      debugArgs: debugArgs,
      debugResultBytes: debugResultBytes ?? this.debugResultBytes,
      doneByUser: doneByUser ?? this.doneByUser,
    );
  }
}

/// Multimodal input request handed to [AgentRunner.run] (used by M8 & M9 too).
@immutable
class AgentRequest {
  const AgentRequest({
    required this.userText,
    required this.locale,
    this.images = const <AgentImageInput>[],
    this.history = const <AgentMessage>[],
    this.systemContextHints,
    this.inputMode = AgentInputMode.text,
  });

  final String userText;
  final List<AgentImageInput> images;
  final String locale;
  final List<AgentMessage> history;
  final String? systemContextHints;
  final AgentInputMode inputMode;
}

/// Streamed lifecycle events emitted by [AgentRunner.run].
@immutable
sealed class AgentEvent {
  const AgentEvent();
}

final class AgentStarted extends AgentEvent {
  const AgentStarted({required this.startedAt});

  final DateTime startedAt;
}

final class StepStarted extends AgentEvent {
  const StepStarted({required this.step});

  final AgentStep step;
}

final class StepFinished extends AgentEvent {
  const StepFinished({required this.step});

  final AgentStep step;
}

final class AssistantMessage extends AgentEvent {
  const AssistantMessage({
    required this.text,
    required this.updatedHistory,
    required this.steps,
    this.unverifiedFigures = false,
    this.reachedStepLimit = false,
  });

  final String text;
  final List<AgentMessage> updatedHistory;
  final List<AgentStep> steps;
  final bool unverifiedFigures;
  final bool reachedStepLimit;
}

final class AgentFailed extends AgentEvent {
  const AgentFailed({
    required this.error,
    required this.steps,
  });

  final AgentError error;
  final List<AgentStep> steps;
}

final class AgentFinished extends AgentEvent {
  const AgentFinished({required this.finishedAt});

  final DateTime finishedAt;
}
