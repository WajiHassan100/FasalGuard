import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'agent_config.dart';
import 'agent_events.dart';
import 'agent_model.dart';
import 'agent_tool.dart';
import 'agent_tool_registry.dart';
import 'number_guard.dart';
import 'system_instruction_builder.dart';

class _RunCancellationToken {
  bool isCancelled = false;
  final List<VoidCallback> _listeners = <VoidCallback>[];

  VoidCallback addListener(VoidCallback listener) {
    if (isCancelled) {
      listener();
      return () {};
    }
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  void cancel() {
    if (isCancelled) return;
    isCancelled = true;
    final snapshot = List<VoidCallback>.of(_listeners);
    _listeners.clear();
    for (final listener in snapshot) {
      listener();
    }
  }
}

/// Orchestrates multi-turn Gemini tool execution, loop guards, timeouts,
/// transient error retries, [NumberGuard] grounding checks, and cancellation.
class AgentRunner {
  AgentRunner({
    required this.model,
    required this.registry,
    DateTime Function()? now,
    this.maxToolRounds = AgentConfig.maxToolRounds,
    this.perToolTimeout = AgentConfig.perToolTimeout,
    this.totalTimeout = AgentConfig.totalTimeout,
    this.maxHistoryTurns = AgentConfig.maxHistoryTurns,
    this.maxToolResultChars = AgentConfig.maxToolResultChars,
    this.transientRetryDelay = AgentConfig.transientRetryDelay,
  }) : _now = now ?? DateTime.now;

  final AgentModel model;
  final AgentToolRegistry registry;
  final DateTime Function() _now;
  final int maxToolRounds;
  final Duration perToolTimeout;
  final Duration totalTimeout;
  final int maxHistoryTurns;
  final int maxToolResultChars;
  final Duration transientRetryDelay;

  _RunCancellationToken? _activeToken;

  /// Cancels the currently active run (if any) promptly.
  void cancel() {
    _activeToken?.cancel();
  }

  /// Runs a single user turn (optionally with images and conversation history)
  /// and streams lifecycle, tool-step, final answer, or typed failure events.
  Stream<AgentEvent> run(AgentRequest request) {
    final token = _RunCancellationToken();
    _activeToken?.cancel();
    _activeToken = token;

    late final StreamController<AgentEvent> controller;
    controller = StreamController<AgentEvent>(
      onCancel: token.cancel,
    );

    unawaited(_execute(request, controller, token));
    return controller.stream;
  }

  Future<void> _execute(
    AgentRequest request,
    StreamController<AgentEvent> controller,
    _RunCancellationToken token,
  ) async {
    final startedAt = _now();
    final deadline = startedAt.add(totalTimeout);
    final steps = <AgentStep>[];
    final collectedToolOutputs = <Map<String, Object?>>[];
    final signatureCounts = <String, int>{};

    void emit(AgentEvent event) {
      if (!controller.isClosed) {
        controller.add(event);
      }
    }

    emit(AgentStarted(startedAt: startedAt));

    try {
      final workingHistory = _trimHistory(request.history);
      final userMessage = AgentMessage.userText(
        request.userText,
        images: request.images,
      );
      workingHistory.add(userMessage);

      final systemInstruction = SystemInstructionBuilder.build(
        locale: request.locale,
        extraHints: request.systemContextHints,
        inputMode: request.inputMode,
      );
      final declarations = registry.declarations;

      var stepCounter = 0;
      var reachedStepLimit = false;
      var forceTextSummaryNext = false;

      for (var round = 0; round <= maxToolRounds; round++) {
        if (token.isCancelled) {
          throw const AgentError(type: AgentErrorType.cancelled);
        }

        final allowToolsThisRound =
            !forceTextSummaryNext && round < maxToolRounds;

        final turn = await _generateWithRetry(
          contents: workingHistory,
          tools: allowToolsThisRound
              ? declarations
              : const <AgentToolDeclaration>[],
          systemInstruction: systemInstruction,
          deadline: deadline,
          token: token,
        );

        if (!turn.hasFunctionCalls) {
          var finalText = (turn.text ?? '').trim();
          var unverifiedFigures = false;

          if (finalText.isEmpty && steps.isNotEmpty) {
            finalText = _fallbackSummaryFromSteps(
              locale: request.locale,
              steps: steps,
            );
          }

          final guardResult = NumberGuard.check(
            responseText: finalText,
            toolOutputs: collectedToolOutputs,
            userText: request.userText,
          );

          AgentMessage finalAssistantMsg = turn.toAssistantMessage();

          if (!guardResult.isGrounded) {
            final correctionPrompt = _buildCorrectionPrompt(
              unverifiedTokens: guardResult.unverifiedTokens,
              locale: request.locale,
            );
            final correctionHistory = <AgentMessage>[
              ...workingHistory,
              turn.toAssistantMessage(),
              AgentMessage.userText(correctionPrompt),
            ];

            try {
              final correctedTurn = await _generateWithRetry(
                contents: correctionHistory,
                tools: const <AgentToolDeclaration>[],
                systemInstruction: systemInstruction,
                deadline: deadline,
                token: token,
              );
              final correctedText = (correctedTurn.text ?? '').trim();
              if (correctedText.isNotEmpty) {
                final secondCheck = NumberGuard.check(
                  responseText: correctedText,
                  toolOutputs: collectedToolOutputs,
                  userText: request.userText,
                );
                finalText = correctedText;
                finalAssistantMsg = correctedTurn.toAssistantMessage();
                unverifiedFigures = !secondCheck.isGrounded;
              } else {
                unverifiedFigures = true;
              }
            } on AgentError catch (e) {
              if (e.type == AgentErrorType.cancelled ||
                  e.type == AgentErrorType.timeout) {
                rethrow;
              }
              unverifiedFigures = true;
            }
          }

          final updatedHistory = <AgentMessage>[
            ...workingHistory,
            finalAssistantMsg,
          ];

          emit(
            AssistantMessage(
              text: finalText,
              updatedHistory: List<AgentMessage>.unmodifiable(updatedHistory),
              steps: List<AgentStep>.unmodifiable(steps),
              unverifiedFigures: unverifiedFigures,
              reachedStepLimit: reachedStepLimit,
            ),
          );
          return;
        }

        // Model requested tools when round limit or loop breaker already hit.
        if (!allowToolsThisRound) {
          reachedStepLimit = true;
          final fallbackText = (turn.text != null && turn.text!.trim().isNotEmpty)
              ? turn.text!.trim()
              : _fallbackSummaryFromSteps(
                  locale: request.locale,
                  steps: steps,
                );
          final updatedHistory = <AgentMessage>[
            ...workingHistory,
            AgentMessage.model(<AgentPart>[AgentTextPart(fallbackText)]),
          ];
          emit(
            AssistantMessage(
              text: fallbackText,
              updatedHistory: List<AgentMessage>.unmodifiable(updatedHistory),
              steps: List<AgentStep>.unmodifiable(steps),
              reachedStepLimit: true,
            ),
          );
          return;
        }

        workingHistory.add(turn.toAssistantMessage());

        final functionResponses = <AgentFunctionResponsePart>[];
        final toolContext = ToolExecutionContext(
          localeCode: request.locale,
          now: _now,
          inputMode: request.inputMode,
        );

        for (final call in turn.functionCalls) {
          if (token.isCancelled) {
            throw const AgentError(type: AgentErrorType.cancelled);
          }

          stepCounter += 1;
          final stepId = 'step_${round}_$stepCounter';
          final stepStart = _now();
          final registeredTool = registry.toolByName(call.name);
          final isSideEffect = registeredTool?.sideEffect ?? false;

          final initialStep = AgentStep(
            id: stepId,
            toolName: call.name,
            status: AgentStepStatus.running,
            sideEffect: isSideEffect,
            startedAt: stepStart,
            debugArgs: kDebugMode
                ? Map<String, Object?>.unmodifiable(call.args)
                : null,
          );
          steps.add(initialStep);
          emit(StepStarted(step: initialStep));

          final signature = _canonicalCallSignature(call.name, call.args);
          final seenCount = (signatureCounts[signature] ?? 0) + 1;
          signatureCounts[signature] = seenCount;

          late final ToolResult result;
          if (seenCount > 2) {
            reachedStepLimit = true;
            forceTextSummaryNext = true;
            result = ToolResult.failure(
              errorCode: 'loopDetected',
              errorMessageForModel:
                  'Repeated identical tool call "${call.name}" blocked to avoid an infinite loop. Provide a direct answer to the farmer from data gathered so far.',
              stepSummary: AgentStepSummary(
                toolName: call.name,
                sideEffect: isSideEffect,
              ),
            );
          } else {
            result = await _executeToolWithTimeoutAndCancel(
              call: call,
              tool: registeredTool,
              context: toolContext,
              deadline: deadline,
              token: token,
            );
          }

          final stepFinish = _now();
          final elapsedMs = stepFinish.difference(stepStart).inMilliseconds;
          final responseJson =
              result.toModelResponseJson(maxChars: maxToolResultChars);
          collectedToolOutputs.add(responseJson);

          final encodedLen = jsonEncode(responseJson).length;
          final dataSection = responseJson['data'];
          final isTruncated = responseJson['truncated'] == true ||
              (dataSection is Map && dataSection['truncated'] == true);

          if (kDebugMode) {
            debugPrint(
              '[AgentTool] tool=${call.name} ok=${result.ok} error=${result.errorCode} ms=$elapsedMs bytes=$encodedLen',
            );
          }

          final completedStep = initialStep.copyWith(
            params: result.stepSummary.params,
            status: result.ok ? AgentStepStatus.done : AgentStepStatus.failed,
            sideEffect: result.stepSummary.sideEffect,
            finishedAt: stepFinish,
            errorCode: result.errorCode,
            elapsedMs: elapsedMs,
            isTruncatedResult: isTruncated,
            debugResultBytes: kDebugMode ? encodedLen : null,
          );
          steps[steps.length - 1] = completedStep;
          emit(StepFinished(step: completedStep));

          functionResponses.add(
            AgentFunctionResponsePart(
              name: call.name,
              response: responseJson,
              id: call.id,
            ),
          );
        }

        workingHistory.add(AgentMessage.functionResponses(functionResponses));
      }
    } on AgentError catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[AgentError] type=${error.type.name} detail=${error.technicalDetail}',
        );
      }
      emit(
        AgentFailed(
          error: error,
          steps: List<AgentStep>.unmodifiable(steps),
        ),
      );
    } catch (e) {
      emit(
        AgentFailed(
          error: AgentError(
            type: AgentErrorType.invalidResponse,
            technicalDetail: e.toString(),
          ),
          steps: List<AgentStep>.unmodifiable(steps),
        ),
      );
    } finally {
      if (identical(_activeToken, token)) {
        _activeToken = null;
      }
      emit(AgentFinished(finishedAt: _now()));
      if (!controller.isClosed) {
        await controller.close();
      }
    }
  }

  Future<AgentModelTurn> _generateWithRetry({
    required List<AgentMessage> contents,
    required List<AgentToolDeclaration> tools,
    required String systemInstruction,
    required DateTime deadline,
    required _RunCancellationToken token,
  }) async {
    try {
      return await _raceModelCall(
        contents: contents,
        tools: tools,
        systemInstruction: systemInstruction,
        deadline: deadline,
        token: token,
      );
    } on AgentError catch (error) {
      final shouldRetry = error.type == AgentErrorType.quotaOrRateLimited ||
          (error.type == AgentErrorType.modelUnavailable && error.retryable);
      if (!shouldRetry) rethrow;

      final remaining = deadline.difference(_now());
      if (remaining <= transientRetryDelay) {
        throw const AgentError(
          type: AgentErrorType.timeout,
          technicalDetail: 'Insufficient time remaining for retry',
        );
      }

      await _waitWithCancel(transientRetryDelay, token);

      return _raceModelCall(
        contents: contents,
        tools: tools,
        systemInstruction: systemInstruction,
        deadline: deadline,
        token: token,
      );
    }
  }

  Future<AgentModelTurn> _raceModelCall({
    required List<AgentMessage> contents,
    required List<AgentToolDeclaration> tools,
    required String systemInstruction,
    required DateTime deadline,
    required _RunCancellationToken token,
  }) async {
    if (token.isCancelled) {
      throw const AgentError(type: AgentErrorType.cancelled);
    }
    final remaining = deadline.difference(_now());
    if (remaining <= Duration.zero) {
      throw const AgentError(
        type: AgentErrorType.timeout,
        technicalDetail: 'Agent run total timeout exceeded before model turn',
      );
    }

    final completer = Completer<AgentModelTurn>();

    final removeCancelListener = token.addListener(() {
      if (!completer.isCompleted) {
        completer.completeError(
          const AgentError(type: AgentErrorType.cancelled),
        );
      }
    });
    final timeoutTimer = Timer(remaining, () {
      if (!completer.isCompleted) {
        completer.completeError(
          const AgentError(
            type: AgentErrorType.timeout,
            technicalDetail: 'Agent total timeout exceeded',
          ),
        );
      }
    });

    unawaited(
      model
          .generate(
            contents: List<AgentMessage>.unmodifiable(contents),
            tools: tools,
            systemInstruction: systemInstruction,
          )
          .then(
            (value) {
              if (!completer.isCompleted) {
                completer.complete(value);
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!completer.isCompleted) {
                completer.completeError(error, stackTrace);
              }
            },
          ),
    );

    try {
      return await completer.future;
    } finally {
      timeoutTimer.cancel();
      removeCancelListener();
    }
  }

  Future<ToolResult> _executeToolWithTimeoutAndCancel({
    required AgentFunctionCallPart call,
    required AgentTool? tool,
    required ToolExecutionContext context,
    required DateTime deadline,
    required _RunCancellationToken token,
  }) async {
    if (token.isCancelled) {
      throw const AgentError(type: AgentErrorType.cancelled);
    }

    final remainingTotal = deadline.difference(_now());
    if (remainingTotal <= Duration.zero) {
      throw const AgentError(
        type: AgentErrorType.timeout,
        technicalDetail: 'Agent run total timeout exceeded before tool call',
      );
    }

    final effectiveTimeout =
        remainingTotal < perToolTimeout ? remainingTotal : perToolTimeout;

    final completer = Completer<ToolResult>();
    final timeoutTimer = Timer(effectiveTimeout, () {
      if (!completer.isCompleted) {
        final hitTotalLimit = remainingTotal <= perToolTimeout;
        if (hitTotalLimit) {
          completer.completeError(
            const AgentError(
              type: AgentErrorType.timeout,
              technicalDetail: 'Agent total timeout exceeded during tool call',
            ),
          );
        } else {
          completer.complete(
            ToolResult.failure(
              errorCode: 'toolTimeout',
              errorMessageForModel:
                  'Tool "${call.name}" timed out after ${perToolTimeout.inSeconds}s. Tell the farmer cleanly without guessing.',
              stepSummary: AgentStepSummary(
                toolName: call.name,
                sideEffect: tool?.sideEffect ?? false,
              ),
            ),
          );
        }
      }
    });

    final removeCancelListener = token.addListener(() {
      if (!completer.isCompleted) {
        completer.completeError(
          const AgentError(type: AgentErrorType.cancelled),
        );
      }
    });

    unawaited(
      registry.execute(call.name, call.args, context).then(
        (res) {
          if (!completer.isCompleted) {
            completer.complete(res);
          }
        },
        onError: (Object err, StackTrace st) {
          if (!completer.isCompleted) {
            completer.completeError(err, st);
          }
        },
      ),
    );

    try {
      return await completer.future;
    } finally {
      timeoutTimer.cancel();
      removeCancelListener();
    }
  }

  Future<void> _waitWithCancel(
    Duration duration,
    _RunCancellationToken token,
  ) async {
    if (token.isCancelled) {
      throw const AgentError(type: AgentErrorType.cancelled);
    }
    final completer = Completer<void>();
    final timer = Timer(duration, () {
      if (!completer.isCompleted) completer.complete();
    });
    final removeCancelListener = token.addListener(() {
      if (!completer.isCompleted) {
        completer.completeError(
          const AgentError(type: AgentErrorType.cancelled),
        );
      }
    });
    try {
      await completer.future;
    } finally {
      timer.cancel();
      removeCancelListener();
    }
  }

  List<AgentMessage> _trimHistory(List<AgentMessage> history) {
    if (history.length <= maxHistoryTurns) {
      return List<AgentMessage>.of(history);
    }
    var start = history.length - maxHistoryTurns;
    // Align trimmed window onto a clean user boundary when possible.
    while (start < history.length && history[start].role != AgentRole.user) {
      start += 1;
    }
    if (start >= history.length) {
      return <AgentMessage>[];
    }
    return List<AgentMessage>.of(history.sublist(start));
  }

  String _canonicalCallSignature(String name, Map<String, Object?> args) {
    final sorted = _sortDynamic(args);
    return '$name:${jsonEncode(sorted)}';
  }

  Object? _sortDynamic(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return <String, Object?>{
        for (final k in keys) k: _sortDynamic(value[k]),
      };
    }
    if (value is List) {
      return value.map(_sortDynamic).toList(growable: false);
    }
    return value;
  }

  String _buildCorrectionPrompt({
    required List<String> unverifiedTokens,
    required String locale,
  }) {
    final joined = unverifiedTokens.join(', ');
    return 'CORRECTION REQUIRED: Your draft contained figures with units not present in any tool result ($joined). Rewrite your response in "$locale" using ONLY exact figures from the tool results above or omit unverified numbers.';
  }

  String _fallbackSummaryFromSteps({
    required String locale,
    required List<AgentStep> steps,
  }) {
    final succeeded =
        steps.where((s) => s.status == AgentStepStatus.done).length;
    final failed = steps.where((s) => s.status == AgentStepStatus.failed).length;
    return switch (locale) {
      'ur' =>
        'ایجنٹ نے $succeeded مراحل مکمل کیے اور $failed مراحل مکمل نہ ہو سکے۔ براہِ کرم اپنا سوال مختصر کر کے دوبارہ پوچھیں۔',
      'ur_Latn' =>
        'Agent ne $succeeded steps mukammal kiye aur $failed steps complete nahi ho sake. Meherbani farma kar sawal thora mukhtasir kar ke dobara poochein.',
      _ =>
        'Completed $succeeded step(s) and encountered $failed incomplete step(s). Please try a shorter follow-up question.',
    };
  }
}
