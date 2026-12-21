import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/l10n/locale_provider.dart';
import '../../agent/data/firebase_ai_helpers.dart';
import '../../agent/domain/agent_config.dart';
import '../domain/speech_transcriber.dart';

/// Audio transcription adapter backed by Firebase AI Logic (`firebase_ai`).
///
/// Uses an inline audio part + strict JSON schema so transcription stays
/// separated from tool-calling, NumberGuard, and safety enforcement.
class GeminiTranscriber implements SpeechTranscriber {
  GeminiTranscriber({
    FirebaseAI? firebaseAI,
    http.Client? httpClient,
    this.modelName = AgentConfig.modelName,
    this.timeout = const Duration(seconds: 20),
  }) : _firebaseAI = firebaseAI ?? FirebaseAI.googleAI(),
       _httpClient = wrapDebugHttpTimingClient(httpClient);

  final FirebaseAI _firebaseAI;
  final http.Client? _httpClient;
  final String modelName;
  final Duration timeout;

  static const String _systemPrompt = '''
You are a verbatim speech-to-text transcriber for Pakistani farmers speaking Urdu, Pakistani English, or a mix of both.

STRICT RULES:
1. Transcribe ONLY what was actually spoken in the audio clip. Do NOT answer the question, do NOT add advice, and do NOT invent missing words.
2. Write ALL spoken numbers as Western digits (0-9). Examples: "اٹھائیس سو" -> "2800", "تین ہزار آٹھ سو" -> "3800", "ساڑھے چار ایکڑ" -> "4.5 ایکڑ", "do hazaar paanch sau" -> "2500".
3. Keep Urdu words in standard Urdu Arabic script (اردو). Keep English words in Latin script.
4. Set `isSpeech` to false if the audio contains only silence, breathing, wind, or room noise without intelligible human speech.
5. Set `unclear` to true if speech is too muffled, noisy, garbled, or cut off to understand reliably, and leave `transcript` empty instead of guessing.
''';

  @override
  Future<TranscriptionResult> transcribe({
    required Uint8List audioBytes,
    required String mimeType,
    required AppLanguage uiLanguage,
  }) async {
    if (audioBytes.isEmpty) {
      return const TranscriptionResult(
        transcript: '',
        isSpeech: false,
        language: DetectedSpeechLanguage.unknown,
        unclear: true,
      );
    }

    final responseSchema = Schema.object(
      properties: <String, Schema>{
        'transcript': Schema.string(
          description:
              'Verbatim transcript in Urdu script and/or English with all numbers as Western digits. Empty when unclear or non-speech.',
        ),
        'isSpeech': Schema.boolean(
          description: 'True only if intelligible human speech is present.',
        ),
        'language': Schema.enumString(
          enumValues: const <String>['ur', 'en', 'mixed', 'unknown'],
          description: 'Primary spoken language detected in the recording.',
        ),
        'unclear': Schema.boolean(
          description:
              'True if audio is too noisy, muffled, or ambiguous to transcribe reliably.',
        ),
      },
    );

    final model = _firebaseAI.generativeModel(
      model: modelName,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: responseSchema,
        maxOutputTokens: 256,
        thinkingConfig: ThinkingConfig.withThinkingLevel(
          ThinkingLevel.minimal,
        ),
      ),
      safetySettings: defaultFirebaseSafetySettings,
      systemInstruction: Content.system(_systemPrompt),
      httpClient: _httpClient,
    );

    final sw = kDebugMode ? (Stopwatch()..start()) : null;
    if (kDebugMode) {
      debugPrint(
        '[GeminiTranscriber] start model=$modelName bytes=${audioBytes.length} mime=$mimeType uiLang=${uiLanguage.storageCode}',
      );
    }

    try {
      final response = await model
          .generateContent(<Content>[
            Content.multi(<Part>[
              TextPart(
                'Transcribe the farmer audio clip accurately. User interface language preference: ${uiLanguage.storageCode}.',
              ),
              InlineDataPart(mimeType, audioBytes),
            ]),
          ])
          .timeout(timeout);

      ensureResponseNotBlocked(response);
      final result = TranscriptionResult.fromModelJson(response.text);
      if (kDebugMode) {
        debugPrint(
          '[GeminiTranscriber] ok ms=${sw!.elapsedMilliseconds} isSpeech=${result.isSpeech} lang=${result.language.id} unclear=${result.unclear}',
        );
      }
      return result;
    } catch (e) {
      final mapped = mapFirebaseExecutionException(e);
      if (kDebugMode) {
        debugPrint(
          '[GeminiTranscriber] failed type=${mapped.type.name} (${e.runtimeType})',
        );
      }
      throw mapped;
    }
  }
}
