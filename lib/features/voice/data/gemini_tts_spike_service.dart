import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' show ClientException;
import 'package:path_provider/path_provider.dart';

import '../domain/wav_encoder.dart';

/// Fixed debug-spike test sentence definition (M9b Part 1).
@immutable
class TtsSpikeSentence {
  const TtsSpikeSentence({
    required this.id,
    required this.label,
    required this.text,
    required this.systemTtsLangCode,
  });

  final String id;
  final String label;
  final String text;
  final String systemTtsLangCode;
}

/// Model option exposed in the M9b debug spike picker.
@immutable
class GeminiTtsModelCandidate {
  const GeminiTtsModelCandidate({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;
}

/// Typed failure classification for the M9b Gemini TTS spike (no raw dumps).
enum GeminiTtsSpikeErrorType {
  offline,
  timeout,
  billingOrPlanRequired,
  quotaOrRateLimit,
  modelNotFoundOrUnsupported,
  blockedBySafety,
  emptyAudio,
  playbackFailed,
  unknown,
}

/// Measured latency, format, and response diagnostics for a single spike run.
@immutable
class GeminiTtsSpikeResult {
  const GeminiTtsSpikeResult({
    required this.sentenceId,
    required this.modelId,
    required this.voiceName,
    required this.languageCode,
    required this.timeToFirstAudioMs,
    required this.totalGenerationMs,
    required this.audioDurationMs,
    required this.byteCount,
    required this.mimeType,
    required this.playbackMethod,
    required this.hasTextParts,
    required this.finishReasons,
    required this.safetySummary,
    this.promptTokens,
    this.outputTokens,
    this.errorType,
    this.errorSummary,
  });

  final String sentenceId;
  final String modelId;
  final String voiceName;
  final String? languageCode;
  final int? timeToFirstAudioMs;
  final int totalGenerationMs;
  final int audioDurationMs;
  final int byteCount;
  final String? mimeType;
  final String? playbackMethod;
  final bool hasTextParts;
  final List<String> finishReasons;
  final String safetySummary;
  final int? promptTokens;
  final int? outputTokens;
  final GeminiTtsSpikeErrorType? errorType;
  final String? errorSummary;

  bool get ok => errorType == null;
}

/// Debug-only (`kDebugMode`) service testing Gemini audio generation via
/// `FirebaseAI.googleAI()` (Spark developer tier) and WAV playback via `audioplayers`.
class GeminiTtsSpikeService {
  GeminiTtsSpikeService({
    FirebaseAI? firebaseAI,
    AudioPlayer? audioPlayer,
    this.requestTimeout = const Duration(seconds: 25),
  })  : _firebaseAI = firebaseAI ?? FirebaseAI.googleAI(),
        _player = audioPlayer ?? AudioPlayer();

  static const List<GeminiTtsModelCandidate> modelCandidates =
      <GeminiTtsModelCandidate>[
    GeminiTtsModelCandidate(
      id: 'gemini-3.8-flash-lite-tts',
      label: 'gemini-3.8-flash-lite-tts',
    ),
    GeminiTtsModelCandidate(
      id: 'gemini-3.8-flash-tts',
      label: 'gemini-3.8-flash-tts',
    ),
    GeminiTtsModelCandidate(
      id: 'gemini-3.1-flash-tts-preview',
      label: 'gemini-3.1-flash-tts-preview',
    ),
  ];

  static const List<String> prebuiltVoices = <String>[
    'Kore',
    'Puck',
    'Fenrir',
    'Aoede',
    'Charon',
    'Leda',
  ];

  static const List<String?> languageCodeOptions = <String?>[
    'ur-PK',
    'ur',
    'ur-IN',
    'en-US',
    null,
  ];

  static const List<TtsSpikeSentence> testSentences = <TtsSpikeSentence>[
    TtsSpikeSentence(
      id: 'a',
      label: '(a) Plain Urdu',
      text: 'السلام علیکم کسان بھائی، آج آپ کی فصل کے لیے موسم بالکل صاف ہے۔',
      systemTtsLangCode: 'ur',
    ),
    TtsSpikeSentence(
      id: 'b',
      label: '(b) Price + digits (3200)',
      text: 'ملتان میں گندم کا ریٹ 3200 روپے فی من ہے۔',
      systemTtsLangCode: 'ur',
    ),
    TtsSpikeSentence(
      id: 'c',
      label: '(c) Spray date + temp + %',
      text:
          '19 دسمبر کو اسپرے کریں، درجہ حرارت 24 ڈگری اور بارش کا امکان 10 فیصد ہے۔',
      systemTtsLangCode: 'ur',
    ),
    TtsSpikeSentence(
      id: 'd',
      label: '(d) 3-sentence Urdu answer',
      text:
          'گندم کی فصل میں زنگ کی علامات نظر آ رہی ہیں۔ کل صبح چھ سے دس بجے کے درمیان اسپرے کرنا محفوظ رہے گا کیونکہ بارش کا امکان نہیں ہے۔ تجویز کردہ دوا منظوری کے لیے کارٹ میں شامل کر دی گئی ہے۔',
      systemTtsLangCode: 'ur',
    ),
    TtsSpikeSentence(
      id: 'e',
      label: '(e) English comparison',
      text:
          'Wheat in Multan is 3,200 rupees per maund today, and tomorrow morning is safe for spraying.',
      systemTtsLangCode: 'en',
    ),
  ];

  final FirebaseAI _firebaseAI;
  final AudioPlayer _player;
  final Duration requestTimeout;

  StreamSubscription<void>? _completeSub;
  String? _activeTempWavPath;
  bool _disposed = false;

  Stream<PlayerState> get playerStateStream => _player.onPlayerStateChanged;

  /// Generates audio for [sentence] via `FirebaseAI.googleAI()`, plays the
  /// WAV-wrapped audio cleanly, and returns non-PII diagnostic metrics.
  Future<GeminiTtsSpikeResult> generateAndPlay({
    required TtsSpikeSentence sentence,
    required String modelId,
    required String voiceName,
    required String? languageCode,
  }) async {
    assert(kDebugMode, 'GeminiTtsSpikeService is debug-only.');
    await stopPlayback();

    final stopwatch = Stopwatch()..start();
    int? ttfaMs;
    String? detectedMimeType;
    final pcmBuffer = BytesBuilder(copy: false);
    final finishReasons = <String>{};
    final safetyTags = <String>{};
    var hasTextParts = false;
    var blockedBySafety = false;
    int? promptTokens;
    int? outputTokens;

    try {
      final speechConfig = SpeechConfig(
        voiceName: voiceName,
        languageCode: languageCode,
      );
      final generationConfig = GenerationConfig(
        responseModalities: const <ResponseModalities>[ResponseModalities.audio],
        speechConfig: speechConfig,
      );

      final model = _firebaseAI.generativeModel(
        model: modelId,
        generationConfig: generationConfig,
      );

      final stream = model.generateContentStream(
        <Content>[Content.text(sentence.text)],
      );

      await for (final chunk in stream.timeout(requestTimeout)) {
        if (_disposed) {
          return GeminiTtsSpikeResult(
            sentenceId: sentence.id,
            modelId: modelId,
            voiceName: voiceName,
            languageCode: languageCode,
            timeToFirstAudioMs: ttfaMs,
            totalGenerationMs: stopwatch.elapsedMilliseconds,
            audioDurationMs: 0,
            byteCount: 0,
            mimeType: detectedMimeType,
            playbackMethod: null,
            hasTextParts: hasTextParts,
            finishReasons: finishReasons.toList(growable: false),
            safetySummary: 'cancelled',
          );
        }

        if (chunk.promptFeedback?.blockReason != null) {
          blockedBySafety = true;
          safetyTags.add('promptBlock:${chunk.promptFeedback!.blockReason!.name}');
        }

        if (chunk.usageMetadata != null) {
          promptTokens = chunk.usageMetadata!.promptTokenCount ?? promptTokens;
          outputTokens =
              chunk.usageMetadata!.candidatesTokenCount ?? outputTokens;
        }

        for (final candidate in chunk.candidates) {
          if (candidate.finishReason != null) {
            finishReasons.add(candidate.finishReason!.name);
            if (candidate.finishReason == FinishReason.safety ||
                candidate.finishReason == FinishReason.recitation) {
              blockedBySafety = true;
            }
          }
          final ratings = candidate.safetyRatings;
          if (ratings != null && ratings.isNotEmpty) {
            for (final r in ratings) {
              if (r.isBlocked == true ||
                  r.probability != HarmProbability.negligible) {
                safetyTags.add('${r.category.name}:${r.probability.name}');
              }
            }
          }
          for (final part in candidate.content.parts) {
            if (part is TextPart && part.text.trim().isNotEmpty) {
              hasTextParts = true;
            } else if (part is InlineDataPart &&
                part.mimeType.toLowerCase().startsWith('audio/') &&
                part.bytes.isNotEmpty) {
              ttfaMs ??= stopwatch.elapsedMilliseconds;
              detectedMimeType ??= part.mimeType;
              pcmBuffer.add(part.bytes);
            }
          }
        }
      }

      stopwatch.stop();
      final totalMs = stopwatch.elapsedMilliseconds;
      final rawBytes = pcmBuffer.takeBytes();
      final mime = detectedMimeType ?? 'audio/l16; rate=24000';
      final safetySummary = safetyTags.isEmpty ? 'clean' : safetyTags.join(', ');

      if (blockedBySafety && rawBytes.isEmpty) {
        return GeminiTtsSpikeResult(
          sentenceId: sentence.id,
          modelId: modelId,
          voiceName: voiceName,
          languageCode: languageCode,
          timeToFirstAudioMs: ttfaMs,
          totalGenerationMs: totalMs,
          audioDurationMs: 0,
          byteCount: 0,
          mimeType: detectedMimeType,
          playbackMethod: null,
          hasTextParts: hasTextParts,
          finishReasons: finishReasons.toList(growable: false),
          safetySummary: safetySummary,
          promptTokens: promptTokens,
          outputTokens: outputTokens,
          errorType: GeminiTtsSpikeErrorType.blockedBySafety,
          errorSummary: 'Response blocked by safety filter ($safetySummary).',
        );
      }

      if (rawBytes.isEmpty) {
        return GeminiTtsSpikeResult(
          sentenceId: sentence.id,
          modelId: modelId,
          voiceName: voiceName,
          languageCode: languageCode,
          timeToFirstAudioMs: ttfaMs,
          totalGenerationMs: totalMs,
          audioDurationMs: 0,
          byteCount: 0,
          mimeType: detectedMimeType,
          playbackMethod: null,
          hasTextParts: hasTextParts,
          finishReasons: finishReasons.toList(growable: false),
          safetySummary: safetySummary,
          promptTokens: promptTokens,
          outputTokens: outputTokens,
          errorType: GeminiTtsSpikeErrorType.emptyAudio,
          errorSummary: 'Model returned zero audio bytes (finish=$finishReasons).',
        );
      }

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

      if (kDebugMode) {
        debugPrint(
          '[TtsSpike] model=$modelId lang=${languageCode ?? 'auto'} ttfa=${ttfaMs}ms total=${totalMs}ms audio=${durationMs}ms bytes=${rawBytes.lengthInBytes} textParts=$hasTextParts',
        );
      }

      final playbackOutcome = await _playWavWithFallback(wavBytes);
      return GeminiTtsSpikeResult(
        sentenceId: sentence.id,
        modelId: modelId,
        voiceName: voiceName,
        languageCode: languageCode,
        timeToFirstAudioMs: ttfaMs,
        totalGenerationMs: totalMs,
        audioDurationMs: durationMs,
        byteCount: rawBytes.lengthInBytes,
        mimeType: mime,
        playbackMethod: playbackOutcome.method,
        hasTextParts: hasTextParts,
        finishReasons: finishReasons.toList(growable: false),
        safetySummary: safetySummary,
        promptTokens: promptTokens,
        outputTokens: outputTokens,
        errorType: playbackOutcome.errorType,
        errorSummary: playbackOutcome.errorSummary,
      );
    } catch (e) {
      stopwatch.stop();
      final classified = _classifyError(e);
      if (kDebugMode) {
        debugPrint(
          '[TtsSpike] failed model=$modelId errorType=${classified.type.name} (${e.runtimeType})',
        );
      }
      return GeminiTtsSpikeResult(
        sentenceId: sentence.id,
        modelId: modelId,
        voiceName: voiceName,
        languageCode: languageCode,
        timeToFirstAudioMs: ttfaMs,
        totalGenerationMs: stopwatch.elapsedMilliseconds,
        audioDurationMs: 0,
        byteCount: 0,
        mimeType: detectedMimeType,
        playbackMethod: null,
        hasTextParts: hasTextParts,
        finishReasons: finishReasons.toList(growable: false),
        safetySummary: safetyTags.isEmpty ? 'error' : safetyTags.join(', '),
        promptTokens: promptTokens,
        outputTokens: outputTokens,
        errorType: classified.type,
        errorSummary: classified.summary,
      );
    }
  }

  Future<({
    String? method,
    GeminiTtsSpikeErrorType? errorType,
    String? errorSummary,
  })> _playWavWithFallback(Uint8List wavBytes) async {
    await _completeSub?.cancel();
    _completeSub = null;

    // Option 1: Try in-memory BytesSource first (no disk file needed).
    try {
      await _player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
      return (
        method: 'BytesSource (in-memory)',
        errorType: null,
        errorSummary: null,
      );
    } catch (_) {
      // Fall through cleanly to temp cache WAV file if device MediaPlayer rejects BytesSource.
    }

    // Option 2: Cache temp .wav file deleted immediately on completion/stop/dispose.
    try {
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}${Platform.pathSeparator}tts_spike_${DateTime.now().microsecondsSinceEpoch}.wav';
      final file = File(filePath);
      await file.writeAsBytes(wavBytes, flush: true);
      _activeTempWavPath = filePath;
      _completeSub = _player.onPlayerComplete.listen((_) {
        unawaited(_deleteActiveTempFile());
      });
      await _player.play(DeviceFileSource(filePath, mimeType: 'audio/wav'));
      return (
        method: 'Temp cache .wav (auto-deleted)',
        errorType: null,
        errorSummary: null,
      );
    } catch (e) {
      await _deleteActiveTempFile();
      return (
        method: null,
        errorType: GeminiTtsSpikeErrorType.playbackFailed,
        errorSummary: 'Audio playback failed (${e.runtimeType}).',
      );
    }
  }

  Future<void> _deleteActiveTempFile() async {
    final path = _activeTempWavPath;
    _activeTempWavPath = null;
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<void> stopPlayback() async {
    await _completeSub?.cancel();
    _completeSub = null;
    try {
      await _player.stop();
    } catch (_) {}
    await _deleteActiveTempFile();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stopPlayback();
    try {
      await _player.dispose();
    } catch (_) {}
  }

  static ({GeminiTtsSpikeErrorType type, String summary}) _classifyError(
    Object error,
  ) {
    if (error is SocketException || error is ClientException) {
      return (
        type: GeminiTtsSpikeErrorType.offline,
        summary: 'Network unavailable or dropped while calling Gemini TTS.',
      );
    }
    if (error is TimeoutException) {
      return (
        type: GeminiTtsSpikeErrorType.timeout,
        summary: 'Request timed out waiting for Gemini TTS audio.',
      );
    }
    if (error is QuotaExceeded) {
      final lower = error.message.toLowerCase();
      if (lower.contains('billing') ||
          lower.contains('blaze') ||
          lower.contains('tier') ||
          lower.contains('paid')) {
        return (
          type: GeminiTtsSpikeErrorType.billingOrPlanRequired,
          summary:
              'Backend requires billing / paid tier for this TTS model or quota.',
        );
      }
      return (
        type: GeminiTtsSpikeErrorType.quotaOrRateLimit,
        summary: 'Rate limit or Spark free quota exceeded.',
      );
    }
    if (error is ServiceApiNotEnabled || error is InvalidApiKey) {
      return (
        type: GeminiTtsSpikeErrorType.billingOrPlanRequired,
        summary: 'Firebase AI Logic API / Spark access rejected request.',
      );
    }
    if (error is UnsupportedUserLocation) {
      return (
        type: GeminiTtsSpikeErrorType.modelNotFoundOrUnsupported,
        summary: 'TTS API not supported in current user region.',
      );
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('network is unreachable')) {
      return (
        type: GeminiTtsSpikeErrorType.offline,
        summary: 'Device appears offline.',
      );
    }
    if (raw.contains('billing') ||
        raw.contains('blaze') ||
        raw.contains('upgrade') ||
        raw.contains('permission_denied') && raw.contains('billing')) {
      return (
        type: GeminiTtsSpikeErrorType.billingOrPlanRequired,
        summary: 'Billing / Blaze plan required for this model.',
      );
    }
    if (raw.contains('429') ||
        raw.contains('quota') ||
        raw.contains('resource_exhausted')) {
      return (
        type: GeminiTtsSpikeErrorType.quotaOrRateLimit,
        summary: 'Quota or rate limit hit (429).',
      );
    }
    if (raw.contains('404') ||
        raw.contains('not found') ||
        raw.contains('deprecated') ||
        raw.contains('retired') ||
        raw.contains('not supported') ||
        raw.contains('invalid argument') ||
        raw.contains('modality')) {
      return (
        type: GeminiTtsSpikeErrorType.modelNotFoundOrUnsupported,
        summary: 'Model ID or audio/language option unsupported on backend.',
      );
    }
    if (raw.contains('safety') || raw.contains('blocked')) {
      return (
        type: GeminiTtsSpikeErrorType.blockedBySafety,
        summary: 'Request or output blocked by safety filter.',
      );
    }
    return (
      type: GeminiTtsSpikeErrorType.unknown,
      summary: 'Unexpected failure (${error.runtimeType}).',
    );
  }
}
