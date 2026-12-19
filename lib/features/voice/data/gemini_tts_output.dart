import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/gemini_tts_client.dart';
import '../domain/speech_output.dart';
import '../domain/voice_settings.dart';
import '../domain/wav_audio_player.dart';

/// Online Gemini speech output (`gemini-3.8-flash-tts`, `Puck`) for Urdu
/// (`ur-PK`) and English (`en-US`) wrapped behind [SpeechOutput] with automatic
/// fallback to system TTS.
///
/// - `Phone voice` mode routes both Urdu and English directly to system TTS.
/// - Any Gemini network, quota, timeout, or WAV playback failure falls back to
///   system TTS (which still refuses non-Urdu voices for Urdu text).
class GeminiTtsOutput implements SpeechOutput {
  GeminiTtsOutput({
    required this._geminiClient,
    required this._wavPlayer,
    required this._fallback,
    required this._readVoiceQuality,
  }) {
    _currentUrduAvailability = _isBetterOnline()
        ? TtsLanguageAvailability.available
        : _fallback.currentUrduAvailability;

    _wavEventSub = _wavPlayer.events.listen((event) {
      if (_disposed || !_geminiActive) return;
      if (event == WavPlaybackEvent.completed ||
          event == WavPlaybackEvent.failed) {
        _geminiActive = false;
        _emitState(SpeechOutputState.idle);
      }
    });

    _fallbackStateSub = _fallback.stateStream.listen((state) {
      if (_disposed || _geminiActive) return;
      _emitState(state);
    });

    _fallbackUrduSub = _fallback.urduAvailabilityStream.listen((avail) {
      if (_disposed || _isBetterOnline()) return;
      _emitUrduAvailability(avail);
    });
  }

  final GeminiTtsClient _geminiClient;
  final WavAudioPlayer _wavPlayer;
  final SpeechOutput _fallback;
  final VoiceQualityOption Function() _readVoiceQuality;

  final StreamController<SpeechOutputState> _stateController =
      StreamController<SpeechOutputState>.broadcast();
  final StreamController<TtsLanguageAvailability> _urduController =
      StreamController<TtsLanguageAvailability>.broadcast();

  StreamSubscription<WavPlaybackEvent>? _wavEventSub;
  StreamSubscription<SpeechOutputState>? _fallbackStateSub;
  StreamSubscription<TtsLanguageAvailability>? _fallbackUrduSub;

  SpeechOutputState _currentState = SpeechOutputState.idle;
  late TtsLanguageAvailability _currentUrduAvailability;
  bool _geminiActive = false;
  bool _disposed = false;
  int _generation = 0;

  bool _isBetterOnline() =>
      _readVoiceQuality() == VoiceQualityOption.betterOnline;

  @override
  Stream<SpeechOutputState> get stateStream => _stateController.stream;

  @override
  SpeechOutputState get currentState => _currentState;

  @override
  Stream<TtsLanguageAvailability> get urduAvailabilityStream =>
      _urduController.stream;

  @override
  TtsLanguageAvailability get currentUrduAvailability =>
      _currentUrduAvailability;

  void _emitState(SpeechOutputState state) {
    if (_disposed || _currentState == state) return;
    _currentState = state;
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  void _emitUrduAvailability(TtsLanguageAvailability value) {
    if (_disposed || _currentUrduAvailability == value) return;
    _currentUrduAvailability = value;
    if (!_urduController.isClosed) {
      _urduController.add(value);
    }
  }

  @override
  Future<TtsLanguageAvailability> checkUrduAvailability() async {
    if (_disposed) return _currentUrduAvailability;
    if (_isBetterOnline()) {
      _emitUrduAvailability(TtsLanguageAvailability.available);
      return TtsLanguageAvailability.available;
    }
    final avail = await _fallback.checkUrduAvailability();
    if (!_disposed) {
      _emitUrduAvailability(avail);
    }
    return avail;
  }

  @override
  Future<SpeechPlayResult> speak(
    String text, {
    required String languageCode,
    required TtsSpeedOption speed,
  }) async {
    if (_disposed) {
      return const SpeechPlayResult.failed();
    }

    final cleanText = SpeechTextSanitizer.sanitize(text);
    if (cleanText.isEmpty) {
      return const SpeechPlayResult.started();
    }

    final myGen = ++_generation;
    await _stopPlayers();
    if (_disposed || myGen != _generation) {
      return const SpeechPlayResult.failed();
    }

    final isUrdu = languageCode.trim().toLowerCase().startsWith('ur') ||
        SpeechTextSanitizer.containsUrduScript(cleanText);
    final fallbackLang = isUrdu ? 'ur' : 'en';
    final useGemini = _isBetterOnline();
    final targetTtsLang = isUrdu
        ? GeminiTtsConfig.urduLanguageCode
        : GeminiTtsConfig.englishLanguageCode;
    if (kDebugMode) {
      debugPrint(
        '[GeminiTts] route=${useGemini ? 'gemini' : 'system'} lang=$targetTtsLang',
      );
    }
    if (!useGemini) {
      return _speakViaFallback(
        cleanText,
        languageCode: fallbackLang,
        speed: speed,
        myGen: myGen,
      );
    }

    _geminiActive = true;
    _emitState(SpeechOutputState.speaking);

    final synth = await _geminiClient.synthesize(
      cleanText,
      languageCode: targetTtsLang,
      isCancelled: () => _disposed || myGen != _generation,
    );

    if (_disposed || myGen != _generation) {
      return const SpeechPlayResult.failed();
    }

    if (synth.audioData != null) {
      final rate = speed == TtsSpeedOption.slow
          ? GeminiTtsConfig.slowPlaybackRate
          : GeminiTtsConfig.normalPlaybackRate;
      final played = await _wavPlayer.playWavBytes(
        synth.audioData!.wavBytes,
        playbackRate: rate,
      );

      if (_disposed || myGen != _generation) {
        if (_disposed) {
          await _wavPlayer.stop();
        }
        return const SpeechPlayResult.failed();
      }

      if (played.ok) {
        return const SpeechPlayResult.started();
      }
    }

    // Any synthesis or WAV playback failure falls back cleanly to system TTS.
    _geminiActive = false;
    return _speakViaFallback(
      cleanText,
      languageCode: fallbackLang,
      speed: speed,
      myGen: myGen,
    );
  }

  Future<SpeechPlayResult> _speakViaFallback(
    String cleanText, {
    required String languageCode,
    required TtsSpeedOption speed,
    required int myGen,
  }) async {
    final result = await _fallback.speak(
      cleanText,
      languageCode: languageCode,
      speed: speed,
    );
    if (_disposed || myGen != _generation) {
      if (_disposed) {
        await _fallback.stop();
      }
      return const SpeechPlayResult.failed();
    }
    if (result.missingUrduVoice) {
      _emitUrduAvailability(TtsLanguageAvailability.missing);
      _emitState(SpeechOutputState.idle);
      return result;
    }
    if (!result.started) {
      _emitState(SpeechOutputState.idle);
    }
    return result;
  }

  Future<void> _stopPlayers() async {
    _geminiActive = false;
    await _wavPlayer.stop();
    await _fallback.stop();
    _emitState(SpeechOutputState.idle);
  }

  @override
  Future<void> stop() async {
    _generation += 1;
    await _stopPlayers();
  }

  @override
  Future<bool> openTtsSettings() => _fallback.openTtsSettings();

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _generation += 1;
    _disposed = true;
    await _stopPlayers();
    await _wavEventSub?.cancel();
    _wavEventSub = null;
    await _fallbackStateSub?.cancel();
    _fallbackStateSub = null;
    await _fallbackUrduSub?.cancel();
    _fallbackUrduSub = null;
    await _wavPlayer.dispose();
    await _fallback.dispose();
    if (!_stateController.isClosed) {
      await _stateController.close();
    }
    if (!_urduController.isClosed) {
      await _urduController.close();
    }
  }
}
