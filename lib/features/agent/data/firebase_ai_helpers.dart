import 'dart:async';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../domain/agent_model.dart';

/// Shared safety configuration applied to Gemini developer-API calls.
final List<SafetySetting> defaultFirebaseSafetySettings = <SafetySetting>[
  SafetySetting(HarmCategory.harassment, HarmBlockThreshold.medium, null),
  SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.medium, null),
  SafetySetting(
    HarmCategory.sexuallyExplicit,
    HarmBlockThreshold.medium,
    null,
  ),
  SafetySetting(
    HarmCategory.dangerousContent,
    HarmBlockThreshold.medium,
    null,
  ),
];

/// Wraps [client] in a lightweight debug-only timing logger (logs host/path,
/// HTTP status, and duration without payloads or user identifiers).
http.Client? wrapDebugHttpTimingClient(http.Client? client) {
  if (client == null) return null;
  return kDebugMode ? _DebugHttpTimingClient(client) : client;
}

class _DebugHttpTimingClient extends http.BaseClient {
  _DebugHttpTimingClient(this._inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final sw = Stopwatch()..start();
    debugPrint(
      '[FirebaseAIHttp] -> ${request.method} ${request.url.host}${request.url.path}',
    );
    try {
      final response = await _inner.send(request);
      debugPrint(
        '[FirebaseAIHttp] <- status=${response.statusCode} ms=${sw.elapsedMilliseconds}',
      );
      return response;
    } catch (e) {
      debugPrint(
        '[FirebaseAIHttp] !! error=${e.runtimeType} ms=${sw.elapsedMilliseconds}',
      );
      rethrow;
    }
  }
}

/// Validates that [response] has an unblocked candidate and safe finish reason.
Candidate ensureResponseNotBlocked(GenerateContentResponse response) {
  if (response.promptFeedback?.blockReason != null) {
    throw AgentError(
      type: AgentErrorType.blockedBySafety,
      technicalDetail:
          'Prompt blocked: ${response.promptFeedback?.blockReason}',
    );
  }

  if (response.candidates.isEmpty) {
    throw const AgentError(
      type: AgentErrorType.invalidResponse,
      technicalDetail: 'No candidates returned by model',
    );
  }

  final candidate = response.candidates.first;
  final finishReason = candidate.finishReason;
  if (finishReason == FinishReason.safety ||
      finishReason == FinishReason.recitation ||
      finishReason == FinishReason.blocklist ||
      finishReason == FinishReason.prohibitedContent ||
      finishReason == FinishReason.spii) {
    throw AgentError(
      type: AgentErrorType.blockedBySafety,
      technicalDetail: 'Candidate blocked: $finishReason',
    );
  }
  return candidate;
}

/// Maps SDK and transport failures into typed [AgentError] instances.
AgentError mapFirebaseExecutionException(Object error) {
  if (error is AgentError) return error;
  if (error is TimeoutException) {
    return AgentError(
      type: AgentErrorType.timeout,
      technicalDetail: error.message ?? 'Model request timed out',
      retryable: true,
    );
  }
  if (error is SocketException) {
    return AgentError(
      type: AgentErrorType.offline,
      technicalDetail: error.message,
      retryable: true,
    );
  }
  if (error is FirebaseAIException) {
    return mapFirebaseAIException(error);
  }

  final lower = error.toString().toLowerCase();
  if (lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('network is unreachable') ||
      lower.contains('connection closed') ||
      lower.contains('clientexception')) {
    return const AgentError(
      type: AgentErrorType.offline,
      technicalDetail: 'Network unreachable while calling Gemini',
      retryable: true,
    );
  }
  if (lower.contains('firebase_app_check') ||
      lower.contains('app attestation') ||
      lower.contains('app check')) {
    return AgentError(
      type: AgentErrorType.modelUnavailable,
      technicalDetail: error.toString(),
    );
  }
  return AgentError(
    type: AgentErrorType.invalidResponse,
    technicalDetail: error.toString(),
  );
}

/// Maps a [FirebaseAIException] into a typed [AgentError].
AgentError mapFirebaseAIException(FirebaseAIException error) {
  if (error is QuotaExceeded) {
    return AgentError(
      type: AgentErrorType.quotaOrRateLimited,
      technicalDetail: error.message,
      retryable: true,
    );
  }
  if (error is ServiceApiNotEnabled ||
      error is UnsupportedUserLocation ||
      error is InvalidApiKey) {
    return AgentError(
      type: AgentErrorType.modelUnavailable,
      technicalDetail: error.message,
    );
  }

  final lower = error.message.toLowerCase();
  if (lower.contains('safety') ||
      lower.contains('blocked') ||
      lower.contains('recitation')) {
    return AgentError(
      type: AgentErrorType.blockedBySafety,
      technicalDetail: error.message,
    );
  }
  if (lower.contains('429') ||
      lower.contains('rate limit') ||
      lower.contains('resource_exhausted') ||
      lower.contains('quota')) {
    return AgentError(
      type: AgentErrorType.quotaOrRateLimited,
      technicalDetail: error.message,
      retryable: true,
    );
  }
  if (lower.contains('503') ||
      lower.contains('500') ||
      lower.contains('unavailable') ||
      lower.contains('overloaded')) {
    return AgentError(
      type: AgentErrorType.modelUnavailable,
      technicalDetail: error.message,
      retryable: true,
    );
  }
  if (lower.contains('timeout') || lower.contains('deadline_exceeded')) {
    return AgentError(
      type: AgentErrorType.timeout,
      technicalDetail: error.message,
      retryable: true,
    );
  }
  if (lower.contains('network') ||
      lower.contains('socket') ||
      lower.contains('host lookup')) {
    return AgentError(
      type: AgentErrorType.offline,
      technicalDetail: error.message,
      retryable: true,
    );
  }
  return AgentError(
    type: AgentErrorType.modelUnavailable,
    technicalDetail: error.message,
  );
}
