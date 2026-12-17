import 'dart:async';

import 'package:fasalguard/features/agent/domain/agent_model.dart';

typedef FakeModelHandler = Future<AgentModelTurn> Function(
  List<AgentMessage> contents,
  List<AgentToolDeclaration> tools,
  String systemInstruction,
  int callIndex,
);

/// Recorded single call sent to [FakeAgentModel.generate].
class RecordedModelCall {
  const RecordedModelCall({
    required this.contents,
    required this.tools,
    required this.systemInstruction,
  });

  final List<AgentMessage> contents;
  final List<AgentToolDeclaration> tools;
  final String systemInstruction;
}

/// Deterministic test implementation of [AgentModel] avoiding live Gemini calls.
class FakeAgentModel implements AgentModel {
  FakeAgentModel({
    List<Object> scriptedOutcomes = const <Object>[],
    this.handler,
  }) : _scriptedOutcomes = List<Object>.of(scriptedOutcomes);

  final List<Object> _scriptedOutcomes;
  final FakeModelHandler? handler;
  final List<RecordedModelCall> recordedCalls = <RecordedModelCall>[];
  int _callCount = 0;

  @override
  Future<AgentModelTurn> generate({
    required List<AgentMessage> contents,
    required List<AgentToolDeclaration> tools,
    required String systemInstruction,
  }) async {
    final index = _callCount;
    _callCount += 1;
    recordedCalls.add(
      RecordedModelCall(
        contents: List<AgentMessage>.unmodifiable(contents),
        tools: List<AgentToolDeclaration>.unmodifiable(tools),
        systemInstruction: systemInstruction,
      ),
    );

    if (handler != null) {
      return handler!(contents, tools, systemInstruction, index);
    }

    if (index >= _scriptedOutcomes.length) {
      return const AgentModelTurn(text: 'Done.');
    }

    final outcome = _scriptedOutcomes[index];
    if (outcome is AgentError) {
      throw outcome;
    }
    if (outcome is Exception || outcome is Error) {
      throw outcome;
    }
    if (outcome is Future<AgentModelTurn> Function()) {
      return outcome();
    }
    if (outcome is AgentModelTurn) {
      return outcome;
    }
    throw StateError('Unsupported scripted outcome type: ${outcome.runtimeType}');
  }
}
