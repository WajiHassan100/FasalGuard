import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/l10n/locale_provider.dart';
import '../../agent/domain/agent_model.dart';

/// Recognized spoken language reported by [SpeechTranscriber].
enum DetectedSpeechLanguage {
  ur('ur'),
  en('en'),
  mixed('mixed'),
  unknown('unknown');

  const DetectedSpeechLanguage(this.id);

  final String id;

  static DetectedSpeechLanguage fromId(Object? raw) {
    final normalized = raw?.toString().trim().toLowerCase();
    for (final value in values) {
      if (value.id == normalized) return value;
    }
    return DetectedSpeechLanguage.unknown;
  }
}

/// Structured transcription output from Gemini audio analysis.
@immutable
class TranscriptionResult {
  const TranscriptionResult({
    required this.transcript,
    required this.isSpeech,
    required this.language,
    required this.unclear,
  });

  final String transcript;
  final bool isSpeech;
  final DetectedSpeechLanguage language;
  final bool unclear;

  bool get isUsable =>
      isSpeech && !unclear && transcript.trim().isNotEmpty;

  /// Parses structured JSON returned by [GeminiTranscriber].
  factory TranscriptionResult.fromModelJson(String? rawText) {
    if (rawText == null || rawText.trim().isEmpty) {
      throw const AgentError(
        type: AgentErrorType.invalidResponse,
        technicalDetail: 'Empty transcription JSON response.',
      );
    }

    final decoded = _decodeJsonMap(rawText);
    if (decoded == null) {
      throw const AgentError(
        type: AgentErrorType.invalidResponse,
        technicalDetail: 'Malformed transcription JSON response.',
      );
    }

    final rawTranscript = decoded['transcript'];
    final isSpeech = decoded['isSpeech'];
    final unclear = decoded['unclear'];
    final language = DetectedSpeechLanguage.fromId(decoded['language']);

    if (rawTranscript is! String || isSpeech is! bool || unclear is! bool) {
      throw const AgentError(
        type: AgentErrorType.invalidResponse,
        technicalDetail: 'Transcription JSON missing required typed fields.',
      );
    }

    final normalizedTranscript = rawTranscript.trim();
    return TranscriptionResult(
      transcript: normalizedTranscript,
      isSpeech: isSpeech && normalizedTranscript.isNotEmpty,
      language: language,
      unclear: unclear || !isSpeech || normalizedTranscript.isEmpty,
    );
  }

  static Map<String, Object?>? _decodeJsonMap(String raw) {
    try {
      final parsed = jsonDecode(raw.trim());
      if (parsed is Map) {
        return Map<String, Object?>.from(parsed);
      }
    } catch (_) {
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start != -1 && end > start) {
        try {
          final extracted = jsonDecode(raw.substring(start, end + 1));
          if (extracted is Map) {
            return Map<String, Object?>.from(extracted);
          }
        } catch (_) {
          return null;
        }
      }
    }
    return null;
  }
}

/// Resolves the agent reply locale for voice-origin turns.
///
/// For Roman Urdu (`ur_Latn`) UI, voice replies MUST be produced in Urdu script
/// (`ur`) so speech synthesis pronounces them accurately while matching the
/// displayed bubble text verbatim. When a farmer speaks Urdu (`ur`) even inside
/// English UI, honor their spoken Urdu language so Urdu replies & Gemini Urdu
/// voice activate naturally.
String resolveVoiceReplyLocaleCode(
  AppLanguage uiLanguage, {
  DetectedSpeechLanguage? spokenLanguage,
}) {
  if (spokenLanguage == DetectedSpeechLanguage.ur) {
    return 'ur';
  }
  return switch (uiLanguage) {
    AppLanguage.english => 'en',
    AppLanguage.urdu || AppLanguage.romanUrdu => 'ur',
  };
}

/// Converts captured audio bytes into an accurate transcript without answering.
abstract interface class SpeechTranscriber {
  Future<TranscriptionResult> transcribe({
    required Uint8List audioBytes,
    required String mimeType,
    required AppLanguage uiLanguage,
  });
}
