/// Central timing, audio, and silence-detection configuration for M9 Voice Assistant.
abstract final class VoiceRules {
  /// Mono 16 kHz WAV (PCM16) — supported across all Android API 23+ devices
  /// without external codecs and natively accepted by Gemini (`audio/wav`).
  static const int sampleRateHz = 16000;
  static const int numChannels = 1;
  static const String audioMimeType = 'audio/wav';
  static const String audioFileExtension = 'wav';

  /// Polling interval for live waveform & silence detection samples.
  static const Duration amplitudeSampleInterval = Duration(milliseconds: 100);

  /// Initial window used to measure room ambient noise floor on mic start.
  static const Duration calibrationDuration = Duration(milliseconds: 400);

  /// Adaptive speech start margin above calibrated ambient noise floor (dBFS).
  static const double speechStartMarginDb = 11.0;

  /// Lower hysteresis margin to sustain active speech across brief dips (dBFS).
  static const double speechSustainMarginDb = 5.5;

  /// Bounds keeping adaptive noise floor calibration realistic across rooms.
  static const double minNoiseFloorDb = -65.0;
  static const double maxNoiseFloorDb = -22.0;
  static const double fallbackNoiseFloorDb = -50.0;
  static const double minStartThresholdDb = -52.0;
  static const double maxStartThresholdDb = -10.0;
  static const double maxSustainThresholdDb = -15.0;

  /// Default pause tolerance so farmers can think briefly without being cut off.
  static const Duration defaultSilenceTimeout = Duration(seconds: 2);
  static const Duration shortSilenceTimeout = Duration(milliseconds: 1500);
  static const Duration longSilenceTimeout = Duration(seconds: 3);

  /// Speech shorter than this is treated as too brief / accidental tap.
  static const Duration minSpeechDuration = Duration(milliseconds: 400);

  /// If no speech begins within this window, stop with a friendly retry message.
  static const Duration noSpeechTimeout = Duration(seconds: 8);

  /// Hard upper bound per voice recording turn.
  static const Duration maxRecordingDuration = Duration(seconds: 60);

  /// Normalized visual floor/ceiling for live waveform bar height (dBFS -> 0..1).
  static const double visualMinDb = -62.0;
  static const double visualMaxDb = -10.0;

  /// System TTS rate values (`flutter_tts` multiplies by 2.0 on Android).
  static const double ttsSlowRate = 0.40;
  static const double ttsNormalRate = 0.46;
}
