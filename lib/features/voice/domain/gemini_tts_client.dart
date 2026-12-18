import 'dart:typed_data';

/// Single source of truth for production Gemini Urdu TTS synthesis (M9b Part 2).
abstract final class GeminiTtsConfig {
  /// Verified on Spark via `FirebaseAI.googleAI()` in M9b Part 1.
  static const String modelId = 'gemini-3.8-flash-tts';

  /// Selected prebuilt voice and locale verified for Urdu speech quality.
  static const String voiceName = 'Puck';
  static const String languageCode = 'ur-PK';

  static const Duration requestTimeout = Duration(seconds: 15);

  /// Playback rate multipliers applied by the WAV player (`slow` vs `normal`).
  static const double slowPlaybackRate = 0.85;
  static const double normalPlaybackRate = 1.0;
}

/// Non-PII failure classification for Gemini speech synthesis fallback logic.
enum GeminiTtsFailureReason {
  offline,
  timeout,
  quotaOrRateLimit,
  unavailable,
  blocked,
  empty,
  cancelled,
  unknown,
}

/// Synthesized WAV-wrapped audio ready for playback.
class GeminiTtsAudioData {
  const GeminiTtsAudioData({
    required this.wavBytes,
    required this.mimeType,
    required this.durationMs,
  });

  final Uint8List wavBytes;
  final String mimeType;
  final int durationMs;
}

/// Result of synthesizing Urdu speech via [GeminiTtsClient].
class GeminiTtsSynthesisResult {
  const GeminiTtsSynthesisResult.success(GeminiTtsAudioData this.audioData)
      : failureReason = null;

  const GeminiTtsSynthesisResult.failure(GeminiTtsFailureReason this.failureReason)
      : audioData = null;

  final GeminiTtsAudioData? audioData;
  final GeminiTtsFailureReason? failureReason;

  bool get ok => audioData != null;
}

/// Abstraction over online Gemini speech synthesis so unit tests inject fakes.
abstract interface class GeminiTtsClient {
  Future<GeminiTtsSynthesisResult> synthesizeUrdu(
    String text, {
    bool Function()? isCancelled,
  });
}
