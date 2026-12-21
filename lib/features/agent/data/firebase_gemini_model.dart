import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../domain/agent_config.dart';
import '../domain/agent_model.dart';
import 'firebase_ai_helpers.dart';

/// [AgentModel] implementation backed by Firebase AI Logic (`firebase_ai`).
///
/// Uses [FirebaseAI.googleAI] so authentication flows through Firebase /
/// `google-services.json` with zero hardcoded API keys.
class FirebaseGeminiModel implements AgentModel {
  FirebaseGeminiModel({
    FirebaseAI? firebaseAI,
    http.Client? httpClient,
    this.modelName = AgentConfig.modelName,
  }) : _firebaseAI = firebaseAI ?? FirebaseAI.googleAI(),
       _httpClient = wrapDebugHttpTimingClient(httpClient);

  final FirebaseAI _firebaseAI;
  final http.Client? _httpClient;
  final String modelName;

  @override
  Future<AgentModelTurn> generate({
    required List<AgentMessage> contents,
    required List<AgentToolDeclaration> tools,
    required String systemInstruction,
  }) async {
    final model = _firebaseAI.generativeModel(
      model: modelName,
      generationConfig: GenerationConfig(
        maxOutputTokens: AgentConfig.maxOutputTokens,
        thinkingConfig: ThinkingConfig.withThinkingLevel(
          ThinkingLevel.minimal,
        ),
      ),
      safetySettings: defaultFirebaseSafetySettings,
      tools: tools.isEmpty
          ? null
          : <Tool>[
              Tool.functionDeclarations(
                tools.map(_toFunctionDeclaration).toList(growable: false),
              ),
            ],
      systemInstruction: Content.system(systemInstruction),
      httpClient: _httpClient,
    );

    final mappedContents = contents.map(_toContent).toList(growable: false);
    final sw = kDebugMode ? (Stopwatch()..start()) : null;
    if (kDebugMode) {
      debugPrint(
        '[FirebaseGemini] start model=$modelName turns=${mappedContents.length} tools=${tools.length}',
      );
    }

    try {
      final response = await model.generateContent(mappedContents);
      final parsed = _parseResponse(response);
      if (kDebugMode) {
        debugPrint(
          '[FirebaseGemini] ok ms=${sw!.elapsedMilliseconds} calls=${parsed.functionCalls.length} finish=${parsed.finishReasonCode}',
        );
      }
      return parsed;
    } catch (e) {
      final mapped = mapFirebaseExecutionException(e);
      if (kDebugMode) {
        debugPrint(
          '[FirebaseGemini] failed type=${mapped.type.name} (${e.runtimeType})',
        );
      }
      throw mapped;
    }
  }

  AgentModelTurn _parseResponse(GenerateContentResponse response) {
    final candidate = ensureResponseNotBlocked(response);
    final finishReason = candidate.finishReason;

    if (finishReason == FinishReason.malformedFunctionCall ||
        finishReason == FinishReason.unexpectedToolCall ||
        finishReason == FinishReason.missingThoughtSignature) {
      throw AgentError(
        type: AgentErrorType.invalidResponse,
        technicalDetail: 'Tool call finish error: $finishReason',
      );
    }

    final calls = response.functionCalls
        .map(
          (call) => AgentFunctionCallPart(
            name: call.name,
            args: Map<String, Object?>.unmodifiable(call.args),
            id: call.id,
          ),
        )
        .toList(growable: false);

    String? text;
    try {
      text = response.text;
    } on FirebaseAIException catch (e) {
      throw mapFirebaseAIException(e);
    }

    if ((text == null || text.trim().isEmpty) && calls.isEmpty) {
      throw AgentError(
        type: AgentErrorType.invalidResponse,
        technicalDetail: 'Empty candidate text and no function calls ($finishReason)',
      );
    }

    final usage = response.usageMetadata == null
        ? null
        : AgentModelUsage(
            promptTokens: response.usageMetadata!.promptTokenCount,
            candidateTokens: response.usageMetadata!.candidatesTokenCount,
            totalTokens: response.usageMetadata!.totalTokenCount,
          );

    return AgentModelTurn(
      text: text,
      functionCalls: calls,
      rawPlatformContent: candidate.content,
      usage: usage,
      finishReasonCode: finishReason?.toString(),
    );
  }

  Content _toContent(AgentMessage message) {
    if (message.rawPlatformContent case final Content raw) {
      return raw;
    }

    switch (message.role) {
      case AgentRole.function:
        final responses = message.parts
            .whereType<AgentFunctionResponsePart>()
            .map(
              (part) => FunctionResponse(
                part.name,
                part.response,
                id: part.id,
              ),
            )
            .toList(growable: false);
        return Content.functionResponses(responses);
      case AgentRole.user:
        return Content.multi(message.parts.map(_toPart).toList(growable: false));
      case AgentRole.model:
        return Content.model(message.parts.map(_toPart).toList(growable: false));
    }
  }

  Part _toPart(AgentPart part) {
    switch (part) {
      case AgentTextPart(:final text):
        return TextPart(text);
      case AgentImagePart(:final bytes, :final mimeType):
        return InlineDataPart(mimeType, bytes);
      case AgentFunctionCallPart(:final name, :final args, :final id):
        return FunctionCall(name, args, id: id);
      case AgentFunctionResponsePart(:final name, :final response, :final id):
        return FunctionResponse(name, response, id: id);
    }
  }

  FunctionDeclaration _toFunctionDeclaration(AgentToolDeclaration tool) {
    final params = <String, Schema>{
      for (final entry in tool.parameters.entries)
        entry.key: _toSchema(entry.value),
    };
    final optionalParams = tool.parameters.keys
        .where((name) => !tool.requiredParameters.contains(name))
        .toList(growable: false);

    return FunctionDeclaration(
      tool.name,
      tool.description,
      parameters: params,
      optionalParameters: optionalParams,
    );
  }

  Schema _toSchema(AgentParamSchema schema) {
    switch (schema.type) {
      case AgentParamType.string:
        if (schema.enumValues != null && schema.enumValues!.isNotEmpty) {
          return Schema.enumString(
            enumValues: schema.enumValues!,
            description: schema.description,
          );
        }
        return Schema.string(description: schema.description);
      case AgentParamType.integer:
        return Schema.integer(
          description: schema.description,
          minimum: schema.minimum?.toInt(),
          maximum: schema.maximum?.toInt(),
        );
      case AgentParamType.number:
        return Schema.number(
          description: schema.description,
          minimum: schema.minimum?.toDouble(),
          maximum: schema.maximum?.toDouble(),
        );
      case AgentParamType.boolean:
        return Schema.boolean(description: schema.description);
      case AgentParamType.array:
        return Schema.array(
          items: _toSchema(schema.items!),
          description: schema.description,
        );
      case AgentParamType.object:
        final props = <String, Schema>{
          for (final entry in (schema.properties ?? const <String, AgentParamSchema>{}).entries)
            entry.key: _toSchema(entry.value),
        };
        final requiredProps = schema.requiredProperties ?? const <String>[];
        final optionalProps = props.keys
            .where((name) => !requiredProps.contains(name))
            .toList(growable: false);
        return Schema.object(
          properties: props,
          optionalProperties: optionalProps,
          description: schema.description,
        );
    }
  }
}
