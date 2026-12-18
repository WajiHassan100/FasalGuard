import 'package:flutter/foundation.dart';

/// Conversation role for agent messages.
enum AgentRole { user, model, function }

/// Origin channel of an agent user turn (`text` typed vs `voice` spoken).
enum AgentInputMode { text, voice }

/// Image bytes paired with MIME type for multimodal agent inputs (e.g. M8 leaf photos).
@immutable
class AgentImageInput {
  const AgentImageInput({
    required this.bytes,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String mimeType;
}

/// Base class for parts within an [AgentMessage].
@immutable
sealed class AgentPart {
  const AgentPart();
}

/// Plain text part.
@immutable
class AgentTextPart extends AgentPart {
  const AgentTextPart(this.text);

  final String text;
}

/// Inline image part.
@immutable
class AgentImagePart extends AgentPart {
  const AgentImagePart({
    required this.bytes,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String mimeType;
}

/// Model-requested tool invocation part.
@immutable
class AgentFunctionCallPart extends AgentPart {
  const AgentFunctionCallPart({
    required this.name,
    required this.args,
    this.id,
  });

  final String name;
  final Map<String, Object?> args;
  final String? id;
}

/// App-supplied tool output part returned to the model.
@immutable
class AgentFunctionResponsePart extends AgentPart {
  const AgentFunctionResponsePart({
    required this.name,
    required this.response,
    this.id,
  });

  final String name;
  final Map<String, Object?> response;
  final String? id;
}

/// Single conversation message exchanged with an [AgentModel].
@immutable
class AgentMessage {
  const AgentMessage({
    required this.role,
    required this.parts,
    this.rawPlatformContent,
  });

  factory AgentMessage.userText(
    String text, {
    List<AgentImageInput> images = const <AgentImageInput>[],
  }) {
    return AgentMessage(
      role: AgentRole.user,
      parts: <AgentPart>[
        AgentTextPart(text),
        for (final image in images)
          AgentImagePart(bytes: image.bytes, mimeType: image.mimeType),
      ],
    );
  }

  factory AgentMessage.model(
    List<AgentPart> parts, {
    Object? rawPlatformContent,
  }) {
    return AgentMessage(
      role: AgentRole.model,
      parts: parts,
      rawPlatformContent: rawPlatformContent,
    );
  }

  factory AgentMessage.functionResponses(
    List<AgentFunctionResponsePart> responses,
  ) {
    return AgentMessage(
      role: AgentRole.function,
      parts: responses,
    );
  }

  final AgentRole role;
  final List<AgentPart> parts;

  /// Opaque SDK content object kept untouched so multi-turn thought signatures
  /// emitted by Gemini 3.x models survive round-trips.
  final Object? rawPlatformContent;
}

/// JSON-Schema-like parameter types supported by [AgentToolDeclaration].
enum AgentParamType { string, integer, number, boolean, array, object }

/// Schema description for a single tool parameter.
@immutable
class AgentParamSchema {
  const AgentParamSchema._({
    required this.type,
    this.description,
    this.enumValues,
    this.minimum,
    this.maximum,
    this.items,
    this.properties,
    this.requiredProperties,
  });

  const AgentParamSchema.string({
    String? description,
    List<String>? enumValues,
  }) : this._(
          type: AgentParamType.string,
          description: description,
          enumValues: enumValues,
        );

  const AgentParamSchema.integer({
    String? description,
    int? minimum,
    int? maximum,
  }) : this._(
          type: AgentParamType.integer,
          description: description,
          minimum: minimum,
          maximum: maximum,
        );

  const AgentParamSchema.number({
    String? description,
    double? minimum,
    double? maximum,
  }) : this._(
          type: AgentParamType.number,
          description: description,
          minimum: minimum,
          maximum: maximum,
        );

  const AgentParamSchema.boolean({
    String? description,
  }) : this._(
          type: AgentParamType.boolean,
          description: description,
        );

  const AgentParamSchema.array({
    String? description,
    required AgentParamSchema items,
  }) : this._(
          type: AgentParamType.array,
          description: description,
          items: items,
        );

  const AgentParamSchema.object({
    String? description,
    required Map<String, AgentParamSchema> properties,
    List<String> requiredProperties = const <String>[],
  }) : this._(
          type: AgentParamType.object,
          description: description,
          properties: properties,
          requiredProperties: requiredProperties,
        );

  final AgentParamType type;
  final String? description;
  final List<String>? enumValues;
  final num? minimum;
  final num? maximum;
  final AgentParamSchema? items;
  final Map<String, AgentParamSchema>? properties;
  final List<String>? requiredProperties;
}

/// Tool declaration sent to an [AgentModel].
@immutable
class AgentToolDeclaration {
  const AgentToolDeclaration({
    required this.name,
    required this.description,
    required this.parameters,
    this.requiredParameters = const <String>[],
  });

  final String name;
  final String description;
  final Map<String, AgentParamSchema> parameters;
  final List<String> requiredParameters;
}

/// Token accounting snapshot reported by a model turn when available.
@immutable
class AgentModelUsage {
  const AgentModelUsage({
    this.promptTokens,
    this.candidateTokens,
    this.totalTokens,
  });

  final int? promptTokens;
  final int? candidateTokens;
  final int? totalTokens;
}

/// Output produced by one [AgentModel.generate] call.
@immutable
class AgentModelTurn {
  const AgentModelTurn({
    this.text,
    this.functionCalls = const <AgentFunctionCallPart>[],
    this.rawPlatformContent,
    this.usage,
    this.finishReasonCode,
  });

  final String? text;
  final List<AgentFunctionCallPart> functionCalls;
  final Object? rawPlatformContent;
  final AgentModelUsage? usage;
  final String? finishReasonCode;

  bool get hasFunctionCalls => functionCalls.isNotEmpty;

  /// Converts this turn into an [AgentMessage] that can be appended to history.
  AgentMessage toAssistantMessage() {
    final parts = <AgentPart>[
      if (text != null && text!.isNotEmpty) AgentTextPart(text!),
      ...functionCalls,
    ];
    return AgentMessage.model(
      parts,
      rawPlatformContent: rawPlatformContent,
    );
  }
}

/// Typed agent error categories exposed to the UI.
enum AgentErrorType {
  offline,
  timeout,
  quotaOrRateLimited,
  modelUnavailable,
  blockedBySafety,
  invalidResponse,
  cancelled,
}

/// Typed exception thrown by [AgentModel] or surfaced by [AgentRunner].
@immutable
class AgentError implements Exception {
  const AgentError({
    required this.type,
    this.technicalDetail,
    this.retryable = false,
  });

  final AgentErrorType type;
  final String? technicalDetail;
  final bool retryable;

  @override
  String toString() => 'AgentError(type: $type, detail: $technicalDetail)';
}

/// Abstract LLM adapter used by [AgentRunner] so production Firebase AI and
/// test fakes share one contract.
abstract interface class AgentModel {
  Future<AgentModelTurn> generate({
    required List<AgentMessage> contents,
    required List<AgentToolDeclaration> tools,
    required String systemInstruction,
  });
}
