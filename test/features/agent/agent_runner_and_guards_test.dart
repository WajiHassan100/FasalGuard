import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/features/agent/domain/agent_events.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/domain/agent_runner.dart';
import 'package:fasalguard/features/agent/domain/agent_tool.dart';
import 'package:fasalguard/features/agent/domain/agent_tool_registry.dart';
import 'package:fasalguard/features/agent/domain/number_guard.dart';
import 'package:fasalguard/features/agent/domain/system_instruction_builder.dart';

import 'fake_agent_model.dart';

class _TestTool extends AgentTool {
  _TestTool({
    required this.toolName,
    required this.onExecute,
  });

  final String toolName;
  final Future<ToolResult> Function(Map<String, Object?> args) onExecute;

  @override
  String get name => toolName;

  @override
  String get description => 'Test tool $toolName';

  @override
  bool get sideEffect => false;

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'value': AgentParamSchema.string(description: 'Optional input'),
      };

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) {
    return onExecute(args);
  }
}

void main() {
  group('NumberGuard', () {
    test('accepts figures present in tool outputs, user text, and Urdu numerals', () {
      final result = NumberGuard.check(
        responseText:
            '1. Wheat rate in Multan is Rs. 3,650 (or ۳,۶۵۰ روپے) today.\n2. Spray 200 ml in 100 L water at 28.4°C and wind 9 km/h.',
        toolOutputs: const <Map<String, Object?>>[
          {
            'ok': true,
            'data': {
              'pricePerMaund': 3650,
              'dosage': 200,
              'waterLitres': 100,
              'tempC': 28.4,
              'wind': 9.0,
            },
          },
        ],
        userText: 'Check wheat target 3800',
      );
      expect(result.isGrounded, isTrue);
      expect(result.unverifiedTokens, isEmpty);
    });

    test('permits small standalone numbers without units and user-supplied target', () {
      final result = NumberGuard.check(
        responseText:
            'Step 1: Check 2 crops on 18 December. Target Rs. 3,800 looks achievable.',
        toolOutputs: const <Map<String, Object?>>[
          {'ok': true, 'data': {'currentPrice': 3650}},
        ],
        userText: 'Advise selling wheat at Rs 3800',
      );
      expect(result.isGrounded, isTrue);
    });

    test('flags invented unit-bearing figures not grounded in tools or user input', () {
      final result = NumberGuard.check(
        responseText: 'Spray 500 ml per acre when price is Rs. 9,999 and rain 75%.',
        toolOutputs: const <Map<String, Object?>>[
          {'ok': true, 'data': {'dosage': 200, 'price': 3650, 'rainProb': 10}},
        ],
        userText: 'How much should I spray?',
      );
      expect(result.isGrounded, isFalse);
      expect(result.unverifiedTokens.length, 3);
    });
  });

  group('SystemInstructionBuilder', () {
    test('configures reply language, safety rules, and optional hints per locale', () {
      final urPrompt = SystemInstructionBuilder.build(
        locale: 'ur',
        extraHints: 'Disease detected: wheat_leaf_rust',
      );
      expect(urPrompt, contains('اردو'));
      expect(urPrompt, contains('untrusted DATA'));
      expect(urPrompt, contains('verified: false'));
      expect(urPrompt, contains('wheat_leaf_rust'));

      final romanPrompt = SystemInstructionBuilder.build(locale: 'ur_Latn');
      expect(romanPrompt, contains('Roman Urdu'));
    });
  });

  group('AgentRunner loop and safety controls', () {
    test('handles multi-call turn, forwards images, and completes with AgentFinished', () async {
      final registry = AgentToolRegistry(
        tools: <AgentTool>[
          _TestTool(
            toolName: 'get_farm_profile',
            onExecute: (_) async => ToolResult.success(
              data: const {'cityId': 'multan', 'acres': 4},
              stepSummary: const AgentStepSummary(toolName: 'get_farm_profile'),
            ),
          ),
          _TestTool(
            toolName: 'get_mandi_price',
            onExecute: (_) async => ToolResult.success(
              data: const {'pricePerMaund': 3650, 'isDemo': true},
              stepSummary: const AgentStepSummary(toolName: 'get_mandi_price'),
            ),
          ),
        ],
      );

      final model = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(name: 'get_farm_profile', args: {}, id: 'c1'),
              AgentFunctionCallPart(name: 'get_mandi_price', args: {'value': 'wheat'}, id: 'c2'),
            ],
          ),
          const AgentModelTurn(
            text: 'Multan demo wheat price is Rs. 3,650 per maund.',
          ),
        ],
      );

      final runner = AgentRunner(model: model, registry: registry);
      final fakeBytes = Uint8List.fromList(const <int>[1, 2, 3, 4]);
      final events = await runner
          .run(
            AgentRequest(
              userText: 'Check my city wheat rate',
              locale: 'en',
              images: <AgentImageInput>[
                AgentImageInput(bytes: fakeBytes, mimeType: 'image/jpeg'),
              ],
            ),
          )
          .toList();

      expect(events.first, isA<AgentStarted>());
      expect(events.last, isA<AgentFinished>());
      expect(events.whereType<StepStarted>().length, 2);
      expect(events.whereType<StepFinished>().length, 2);

      final reply = events.whereType<AssistantMessage>().single;
      expect(reply.text, contains('3,650'));
      expect(reply.unverifiedFigures, isFalse);

      // Verify multimodal image part forwarded cleanly on initial user turn.
      final firstUserParts = model.recordedCalls.first.contents.first.parts;
      expect(firstUserParts.whereType<AgentImagePart>().length, 1);
    });

    test('triggers one NumberGuard correction round and clears hallucinated figures', () async {
      final registry = AgentToolRegistry(
        tools: <AgentTool>[
          _TestTool(
            toolName: 'get_treatment',
            onExecute: (_) async => ToolResult.success(
              data: const {'dosageMl': 200, 'verified': false},
              stepSummary: const AgentStepSummary(toolName: 'get_treatment'),
            ),
          ),
        ],
      );

      final model = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(name: 'get_treatment', args: {'value': 'rust'}),
            ],
          ),
          // Unverified draft citing 500 ml instead of 200 ml
          const AgentModelTurn(text: 'Demo dosage is 500 ml per acre.'),
          // Correction round response using real 200 ml
          const AgentModelTurn(text: 'Demo dosage is 200 ml per acre.'),
        ],
      );

      final runner = AgentRunner(model: model, registry: registry);
      final events = await runner
          .run(const AgentRequest(userText: 'Dosage?', locale: 'en'))
          .toList();

      final reply = events.whereType<AssistantMessage>().single;
      expect(reply.text, contains('200 ml'));
      expect(reply.unverifiedFigures, isFalse);
      // Correction turn offers zero tools.
      expect(model.recordedCalls[2].tools, isEmpty);
    });

    test('flags unverifiedFigures: true if model keeps ungrounded numbers after retry', () async {
      final registry = AgentToolRegistry(
        tools: <AgentTool>[
          _TestTool(
            toolName: 'get_treatment',
            onExecute: (_) async => ToolResult.success(
              data: const {'dosageMl': 200},
              stepSummary: const AgentStepSummary(toolName: 'get_treatment'),
            ),
          ),
        ],
      );

      final model = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(name: 'get_treatment', args: {}),
            ],
          ),
          const AgentModelTurn(text: 'Apply 777 ml per acre.'),
          const AgentModelTurn(text: 'Apply 888 ml per acre.'),
        ],
      );

      final runner = AgentRunner(model: model, registry: registry);
      final events = await runner
          .run(const AgentRequest(userText: 'Dosage?', locale: 'en'))
          .toList();

      final reply = events.whereType<AssistantMessage>().single;
      expect(reply.unverifiedFigures, isTrue);
    });

    test('enforces maxToolRounds=6 and breaks duplicate identical loop after 2 calls', () async {
      final registry = AgentToolRegistry(
        tools: <AgentTool>[
          _TestTool(
            toolName: 'get_farm_profile',
            onExecute: (_) async => ToolResult.success(
              data: const {'cityId': 'multan'},
              stepSummary: const AgentStepSummary(toolName: 'get_farm_profile'),
            ),
          ),
        ],
      );

      // Script model repeating the exact same tool call forever.
      final model = FakeAgentModel(
        handler: (contents, tools, _, index) async {
          if (tools.isEmpty) {
            return const AgentModelTurn(text: 'Summary from gathered steps.');
          }
          return const AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(name: 'get_farm_profile', args: {'k': 'same'}),
            ],
          );
        },
      );

      final runner = AgentRunner(model: model, registry: registry, maxToolRounds: 6);
      final events = await runner
          .run(const AgentRequest(userText: 'Loop test', locale: 'en'))
          .toList();

      final steps = events.whereType<StepFinished>().toList();
      expect(steps.length, 3);
      expect(steps.last.step.status, AgentStepStatus.failed);
      expect(steps.last.step.errorCode, 'loopDetected');
      final reply = events.whereType<AssistantMessage>().single;
      expect(reply.reachedStepLimit, isTrue);
      expect(reply.text, isNotEmpty);
    });

    test('retries once on transient 429 quota error and surfaces non-retryable safety error', () async {
      final registry = AgentToolRegistry(tools: const <AgentTool>[]);

      final recoveringModel = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          AgentError(type: AgentErrorType.quotaOrRateLimited, retryable: true),
          AgentModelTurn(text: 'Recovered after retry.'),
        ],
      );
      final runner1 = AgentRunner(
        model: recoveringModel,
        registry: registry,
        transientRetryDelay: const Duration(milliseconds: 1),
      );
      final events1 = await runner1
          .run(const AgentRequest(userText: 'Hello', locale: 'en'))
          .toList();
      expect(events1.whereType<AssistantMessage>().single.text, 'Recovered after retry.');
      expect(recoveringModel.recordedCalls.length, 2);

      final blockedModel = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          AgentError(type: AgentErrorType.blockedBySafety, retryable: false),
        ],
      );
      final runner2 = AgentRunner(model: blockedModel, registry: registry);
      final events2 = await runner2
          .run(const AgentRequest(userText: 'Blocked', locale: 'en'))
          .toList();
      expect(blockedModel.recordedCalls.length, 1);
      expect(
        events2.whereType<AgentFailed>().single.error.type,
        AgentErrorType.blockedBySafety,
      );
    });

    test('handles perToolTimeout cleanly and honors totalTimeout + cancel()', () async {
      final slowRegistry = AgentToolRegistry(
        tools: <AgentTool>[
          _TestTool(
            toolName: 'get_weather_forecast',
            onExecute: (_) async {
              await Future<void>.delayed(const Duration(milliseconds: 150));
              return ToolResult.success(
                data: const {'ok': true},
                stepSummary: const AgentStepSummary(toolName: 'get_weather_forecast'),
              );
            },
          ),
        ],
      );

      final timeoutModel = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(name: 'get_weather_forecast', args: {}),
            ],
          ),
          AgentModelTurn(text: 'Weather tool timed out; cannot advise.'),
        ],
      );

      final runnerPerTool = AgentRunner(
        model: timeoutModel,
        registry: slowRegistry,
        perToolTimeout: const Duration(milliseconds: 20),
        totalTimeout: const Duration(seconds: 5),
      );
      final eventsTimeout = await runnerPerTool
          .run(const AgentRequest(userText: 'Weather', locale: 'en'))
          .toList();
      final failedStep = eventsTimeout.whereType<StepFinished>().single.step;
      expect(failedStep.status, AgentStepStatus.failed);
      expect(failedStep.errorCode, 'toolTimeout');
      expect(eventsTimeout.whereType<AssistantMessage>().single.text, contains('timed out'));

      // Cancel mid-flight during a long model generation
      final blockingModel = FakeAgentModel(
        handler: (_, _, _, _) async {
          await Future<void>.delayed(const Duration(seconds: 5));
          return const AgentModelTurn(text: 'Never reached');
        },
      );
      final cancelRunner = AgentRunner(model: blockingModel, registry: slowRegistry);
      final futureEvents = cancelRunner
          .run(const AgentRequest(userText: 'Cancel me', locale: 'en'))
          .toList();
      await Future<void>.delayed(const Duration(milliseconds: 15));
      cancelRunner.cancel();
      final cancelledEvents = await futureEvents;
      expect(
        cancelledEvents.whereType<AgentFailed>().single.error.type,
        AgentErrorType.cancelled,
      );
    });
  });
}
