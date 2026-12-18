import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../domain/agent_events.dart';
import '../domain/agent_model.dart';
import '../domain/agent_runner.dart';
import 'agent_providers.dart';

/// Single turn message displayed in an interactive agent session.
@immutable
class AgentChatEntry {
  const AgentChatEntry({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.imageCount = 0,
    this.steps = const <AgentStep>[],
    this.unverifiedFigures = false,
    this.reachedStepLimit = false,
    this.isVoiceOrigin = false,
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final int imageCount;
  final List<AgentStep> steps;
  final bool unverifiedFigures;
  final bool reachedStepLimit;
  final bool isVoiceOrigin;
}

/// In-memory conversation & live tool-execution state for [AgentSessionNotifier].
@immutable
class AgentSessionState {
  const AgentSessionState({
    this.messages = const <AgentChatEntry>[],
    this.modelHistory = const <AgentMessage>[],
    this.activeSteps = const <AgentStep>[],
    this.isRunning = false,
    this.error,
  });

  final List<AgentChatEntry> messages;
  final List<AgentMessage> modelHistory;
  final List<AgentStep> activeSteps;
  final bool isRunning;
  final AgentError? error;

  AgentSessionState copyWith({
    List<AgentChatEntry>? messages,
    List<AgentMessage>? modelHistory,
    List<AgentStep>? activeSteps,
    bool? isRunning,
    AgentError? error,
    bool clearError = false,
  }) {
    return AgentSessionState(
      messages: messages ?? this.messages,
      modelHistory: modelHistory ?? this.modelHistory,
      activeSteps: activeSteps ?? this.activeSteps,
      isRunning: isRunning ?? this.isRunning,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages an active in-memory conversation with FasalGuard's tool-calling agent.
class AgentSessionNotifier extends Notifier<AgentSessionState> {
  StreamSubscription<AgentEvent>? _subscription;
  AgentRunner? _activeRunner;
  ({List<AgentChatEntry> messages, List<AgentMessage> modelHistory})?
      _lastTurnSnapshot;
  int _entryCounter = 0;

  @override
  AgentSessionState build() {
    ref.onDispose(() {
      unawaited(_subscription?.cancel());
      _subscription = null;
      _activeRunner = null;
    });
    return const AgentSessionState();
  }

  /// Sends [text] (and optional [images]) to [AgentRunner] and streams live progress.
  Future<void> send(
    String text, {
    List<AgentImageInput> images = const <AgentImageInput>[],
    String? systemContextHints,
    AgentInputMode inputMode = AgentInputMode.text,
    String? localeOverride,
    AgentRunner? runnerOverride,
    bool isVoiceOrigin = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty && images.isEmpty) return;
    if (state.isRunning) return;

    await _subscription?.cancel();
    _subscription = null;

    final nowTime = ref.read(agentNowProvider)();
    final localeCode =
        localeOverride ?? ref.read(localeControllerProvider).storageCode;
    final defaultRunner = ref.read(agentRunnerProvider);
    final runner = runnerOverride ?? defaultRunner;
    _activeRunner = runner;

    _lastTurnSnapshot = (
      messages: state.messages,
      modelHistory: state.modelHistory,
    );

    _entryCounter += 1;
    final userEntry = AgentChatEntry(
      id: 'entry_${nowTime.microsecondsSinceEpoch}_$_entryCounter',
      isUser: true,
      text: trimmed,
      timestamp: nowTime,
      imageCount: images.length,
      isVoiceOrigin: isVoiceOrigin,
    );

    final priorHistory = state.modelHistory;

    state = state.copyWith(
      messages: List<AgentChatEntry>.unmodifiable(<AgentChatEntry>[
        ...state.messages,
        userEntry,
      ]),
      activeSteps: const <AgentStep>[],
      isRunning: true,
      clearError: true,
    );

    final request = AgentRequest(
      userText: trimmed,
      images: images,
      locale: localeCode,
      history: priorHistory,
      systemContextHints: systemContextHints,
      inputMode: inputMode,
    );

    final doneCompleter = Completer<void>();

    _subscription = runner.run(request).listen(
      (event) {
        if (!ref.mounted) return;
        switch (event) {
          case AgentStarted():
            break;
          case StepStarted(:final step):
            state = state.copyWith(
              activeSteps: List<AgentStep>.unmodifiable(<AgentStep>[
                ...state.activeSteps,
                step,
              ]),
            );
          case StepFinished(:final step):
            final nextSteps = state.activeSteps
                .map((existing) => existing.id == step.id ? step : existing)
                .toList(growable: false);
            state = state.copyWith(
              activeSteps: List<AgentStep>.unmodifiable(nextSteps),
            );
          case AssistantMessage():
            _entryCounter += 1;
            final replyEntry = AgentChatEntry(
              id: 'entry_${ref.read(agentNowProvider)().microsecondsSinceEpoch}_$_entryCounter',
              isUser: false,
              text: event.text,
              timestamp: ref.read(agentNowProvider)(),
              steps: event.steps,
              unverifiedFigures: event.unverifiedFigures,
              reachedStepLimit: event.reachedStepLimit,
              isVoiceOrigin: isVoiceOrigin,
            );
            state = state.copyWith(
              messages: List<AgentChatEntry>.unmodifiable(<AgentChatEntry>[
                ...state.messages,
                replyEntry,
              ]),
              modelHistory: event.updatedHistory,
              activeSteps: event.steps,
              isRunning: false,
              clearError: true,
            );
          case AgentFailed(:final error, :final steps):
            _activeRunner = null;
            state = state.copyWith(
              activeSteps: steps,
              isRunning: false,
              error: error,
            );
          case AgentFinished():
            _activeRunner = null;
            if (state.isRunning) {
              state = state.copyWith(isRunning: false);
            }
            if (!doneCompleter.isCompleted) {
              doneCompleter.complete();
            }
        }
      },
      onError: (Object err) {
        if (!ref.mounted) return;
        _activeRunner = null;
        state = state.copyWith(
          isRunning: false,
          error: err is AgentError
              ? err
              : AgentError(
                  type: AgentErrorType.invalidResponse,
                  technicalDetail: err.toString(),
                ),
        );
        if (!doneCompleter.isCompleted) {
          doneCompleter.complete();
        }
      },
      onDone: () {
        _subscription = null;
        _activeRunner = null;
        if (!doneCompleter.isCompleted) {
          doneCompleter.complete();
        }
      },
    );

    await doneCompleter.future;
  }

  /// Appends a real confirmed tool execution step and short assistant confirmation note.
  void appendConfirmationResult({
    required AgentStep step,
    required String displayText,
    required String modelNoteText,
  }) {
    final nowTime = ref.read(agentNowProvider)();
    _entryCounter += 1;
    final entry = AgentChatEntry(
      id: 'entry_${nowTime.microsecondsSinceEpoch}_$_entryCounter',
      isUser: false,
      text: displayText,
      timestamp: nowTime,
      steps: List<AgentStep>.unmodifiable(<AgentStep>[step]),
      isVoiceOrigin: true,
    );
    state = state.copyWith(
      messages: List<AgentChatEntry>.unmodifiable(<AgentChatEntry>[
        ...state.messages,
        entry,
      ]),
      modelHistory: List<AgentMessage>.unmodifiable(<AgentMessage>[
        ...state.modelHistory,
        AgentMessage.userText(modelNoteText),
        AgentMessage.model(<AgentPart>[AgentTextPart(displayText)]),
      ]),
      clearError: true,
    );
  }

  /// Informs the model history that the farmer cancelled a pending confirmation request.
  void appendCancellationNote({
    required String modelNoteText,
    required String ackText,
  }) {
    state = state.copyWith(
      modelHistory: List<AgentMessage>.unmodifiable(<AgentMessage>[
        ...state.modelHistory,
        AgentMessage.userText(modelNoteText),
        AgentMessage.model(<AgentPart>[AgentTextPart(ackText)]),
      ]),
    );
  }

  /// Rewinds back to immediately before the most recent user turn.
  bool rewindLastUserTurn() {
    final snapshot = _lastTurnSnapshot;
    if (state.isRunning || snapshot == null) return false;
    state = state.copyWith(
      messages: snapshot.messages,
      modelHistory: snapshot.modelHistory,
      activeSteps: const <AgentStep>[],
      clearError: true,
    );
    _lastTurnSnapshot = null;
    return true;
  }

  /// Cancels any currently running turn.
  void cancel() {
    if (!state.isRunning) return;
    final defaultRunner = ref.read(agentRunnerProvider);
    (_activeRunner ?? defaultRunner).cancel();
  }

  /// Clears conversation history and steps in memory (also cancelling any run).
  Future<void> clear() async {
    final defaultRunner = ref.read(agentRunnerProvider);
    (_activeRunner ?? defaultRunner).cancel();
    _activeRunner = null;
    _lastTurnSnapshot = null;
    await _subscription?.cancel();
    _subscription = null;
    if (!ref.mounted) return;
    state = const AgentSessionState();
  }
}

final agentSessionProvider =
    NotifierProvider<AgentSessionNotifier, AgentSessionState>(
  AgentSessionNotifier.new,
);
