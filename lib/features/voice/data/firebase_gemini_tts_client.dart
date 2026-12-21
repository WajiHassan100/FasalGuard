import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../agent/data/firebase_ai_helpers.dart';
import '../domain/gemini_tts_client.dart';
import '../domain/wav_encoder.dart';

/// Synthesizes Urdu (`ur-PK`) and English (`en-US`) speech through Firebase AI
/// Logic (`googleAI()` Spark path).
///
/// Privacy invariant: never logs the input sentence text or generated audio bytes.
class FirebaseGeminiTtsClient implements GeminiTtsClient {
  FirebaseGeminiTtsClient({
    FirebaseAI? firebaseAI,
    http.Client? httpClient,
    this.requestTimeout = GeminiTtsConfig.requestTimeout,
  }) : _injectedFirebaseAI = firebaseAI,
       _httpClient = wrapDebugHttpTimingClient(httpClient);

  final FirebaseAI? _injectedFirebaseAI;
  final http.Client? _httpClient;
  FirebaseAI? _cachedFirebaseAI;
  final Duration requestTimeout;

  @override
  Future<GeminiTtsSynthesisResult> synthesize(
    String text, {
    required String languageCode,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() ?? false) {
      return const GeminiTtsSynthesisResult.failure(
        GeminiTtsFailureReason.cancelled,
      );
    }

    final stopwatch = Stopwatch()..start();
    final pcmBuffer = BytesBuilder(copy: false);
    String? detectedMimeType;
    var blockedBySafety = false;
    int? ttfaMs;
    var chunkCount = 0;

    try {
      final firebaseAI =
          _injectedFirebaseAI ?? (_cachedFirebaseAI ??= FirebaseAI.googleAI());
      final model = firebaseAI.generativeModel(
        model: GeminiTtsConfig.modelId,
        generationConfig: GenerationConfig(
          responseModalities: const <ResponseModalities>[
            ResponseModalities.audio,
          ],
          speechConfig: SpeechConfig(
            voiceName: GeminiTtsConfig.voiceName,
            languageCode: languageCode,
          ),
        ),
        httpClient: _httpClient,
      );

      final stream = model.generateContentStream(
        <Content>[Content.text(text)],
      );

      await for (final chunk in stream.timeout(requestTimeout)) {
        if (isCancelled?.call() ?? false) {
          return const GeminiTtsSynthesisResult.failure(
            GeminiTtsFailureReason.cancelled,
          );
        }

        if (chunk.promptFeedback?.blockReason != null) {
          blockedBySafety = true;
        }

        for (final candidate in chunk.candidates) {
          if (candidate.finishReason == FinishReason.safety ||
              candidate.finishReason == FinishReason.recitation) {
            blockedBySafety = true;
          }
          for (final part in candidate.content.parts) {
            if (part is InlineDataPart &&
                part.mimeType.toLowerCase().startsWith('audio/') &&
                part.bytes.isNotEmpty) {
              ttfaMs ??= stopwatch.elapsedMilliseconds;
              chunkCount += 1;
              detectedMimeType ??= part.mimeType;
              pcmBuffer.add(part.bytes);
            }
          }
        }
      }

      if (isCancelled?.call() ?? false) {
        return const GeminiTtsSynthesisResult.failure(
          GeminiTtsFailureReason.cancelled,
        );
      }

      final rawBytes = pcmBuffer.takeBytes();
      if (blockedBySafety && rawBytes.isEmpty) {
        _logFailure(GeminiTtsFailureReason.blocked);
        return const GeminiTtsSynthesisResult.failure(
          GeminiTtsFailureReason.blocked,
        );
      }
      if (rawBytes.isEmpty) {
        _logFailure(GeminiTtsFailureReason.empty);
        return const GeminiTtsSynthesisResult.failure(
          GeminiTtsFailureReason.empty,
        );
      }

      final mime = detectedMimeType ?? 'audio/l16; rate=24000';
      final sampleRate = WavEncoder.parseSampleRateFromMimeType(mime);
      final wavBytes = WavEncoder.looksLikeWav(rawBytes)
          ? rawBytes
          : WavEncoder.wrapPcm16Mono(rawBytes, sampleRate: sampleRate);
      final rawPcmByteCount = WavEncoder.looksLikeWav(rawBytes)
          ? (rawBytes.lengthInBytes - 44).clamp(0, rawBytes.lengthInBytes)
          : rawBytes.lengthInBytes;
      final durationMs = WavEncoder.computePcm16MonoDurationMs(
        rawPcmByteCount,
        sampleRate: sampleRate,
      );

      stopwatch.stop();
      if (kDebugMode) {
        debugPrint(
          '[GeminiTts] ok model=${GeminiTtsConfig.modelId} lang=$languageCode ms=${stopwatch.elapsedMilliseconds} ttfa=${ttfaMs ?? -1}ms chunks=$chunkCount audio=${durationMs}ms bytes=${wavBytes.lengthInBytes}',
        );
      }

      return GeminiTtsSynthesisResult.success(
        GeminiTtsAudioData(
          wavBytes: wavBytes,
          mimeType: 'audio/wav',
          durationMs: durationMs,
        ),
      );
    } catch (e) {
      if (isCancelled?.call() ?? false) {
        return const GeminiTtsSynthesisResult.failure(
          GeminiTtsFailureReason.cancelled,
        );
      }
      final reason = _classifyError(e);
      _logFailure(reason, runtimeType: e.runtimeType);
      return GeminiTtsSynthesisResult.failure(reason);
    }
  }

  static void _logFailure(
    GeminiTtsFailureReason reason, {
    Type? runtimeType,
  }) {
    if (!kDebugMode) return;
    final suffix = runtimeType != null ? ' ($runtimeType)' : '';
    debugPrint(
      '[GeminiTts] fallback reason=${reason.name}$suffix',
    );
  }

  static GeminiTtsFailureReason _classifyError(Object error) {
    if (error is SocketException || error is http.ClientException) {
      return GeminiTtsFailureReason.offline;
    }
    if (error is TimeoutException) {
      return GeminiTtsFailureReason.timeout;
    }
    if (error is QuotaExceeded) {
      return GeminiTtsFailureReason.quotaOrRateLimit;
    }
    if (error is ServiceApiNotEnabled ||
        error is InvalidApiKey ||
        error is UnsupportedUserLocation) {
      return GeminiTtsFailureReason.unavailable;
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('network is unreachable')) {
      return GeminiTtsFailureReason.offline;
    }
    if (raw.contains('429') ||
        raw.contains('quota') ||
        raw.contains('resource_exhausted')) {
      return GeminiTtsFailureReason.quotaOrRateLimit;
    }
    if (raw.contains('safety') || raw.contains('blocked')) {
      return GeminiTtsFailureReason.blocked;
    }
    if (raw.contains('404') ||
        raw.contains('not found') ||
        raw.contains('not supported') ||
        raw.contains('billing') ||
        raw.contains('permission_denied')) {
      return GeminiTtsFailureReason.unavailable;
    }
    return GeminiTtsFailureReason.unknown;
  }
}
