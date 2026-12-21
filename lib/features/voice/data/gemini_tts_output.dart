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
      final waiter = _playbackWaiter;
      if (waiter != null && !waiter.isCompleted) {
        _playbackWaiter = null;
        waiter.complete(event);
        return;
      }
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
  Completer<WavPlaybackEvent>? _playbackWaiter;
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

    final chunks = SpeechSentenceSplitter.split(cleanText);
    bool isCancelled() => _disposed || myGen != _generation;
    final rate = speed == TtsSpeedOption.slow
        ? GeminiTtsConfig.slowPlaybackRate
        : GeminiTtsConfig.normalPlaybackRate;

    if (chunks.length <= 1) {
      final synth = await _geminiClient.synthesize(
        cleanText,
        languageCode: targetTtsLang,
        isCancelled: isCancelled,
      );

      if (_disposed || myGen != _generation) {
        return const SpeechPlayResult.failed();
      }

      if (synth.audioData != null) {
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

    // Pipeline multi-sentence replies: play sentence 1 as soon as it arrives
    // while synthesizing sentence 2 concurrently during playback.
    final firstSynth = await _geminiClient.synthesize(
      chunks.first,
      languageCode: targetTtsLang,
      isCancelled: isCancelled,
    );

    if (_disposed || myGen != _generation) {
      return const SpeechPlayResult.failed();
    }

    if (firstSynth.audioData == null) {
      _geminiActive = false;
      return _speakViaFallback(
        cleanText,
        languageCode: fallbackLang,
        speed: speed,
        myGen: myGen,
      );
    }

    final secondSynthFuture = _geminiClient.synthesize(
      chunks[1],
      languageCode: targetTtsLang,
      isCancelled: isCancelled,
    );
    final firstWaiter = Completer<WavPlaybackEvent>();
    _playbackWaiter = firstWaiter;

    final firstPlayed = await _wavPlayer.playWavBytes(
      firstSynth.audioData!.wavBytes,
      playbackRate: rate,
    );

    if (_disposed || myGen != _generation) {
      _clearPlaybackWaiter(firstWaiter);
      if (_disposed) {
        await _wavPlayer.stop();
      }
      return const SpeechPlayResult.failed();
    }

    if (!firstPlayed.ok) {
      _clearPlaybackWaiter(firstWaiter);
      _geminiActive = false;
      return _speakViaFallback(
        cleanText,
        languageCode: fallbackLang,
        speed: speed,
        myGen: myGen,
      );
    }

    unawaited(
      _continueRemainingChunks(
        chunks: chunks,
        initialWaiter: firstWaiter,
        initialNextSynth: secondSynthFuture,
        targetTtsLang: targetTtsLang,
        fallbackLang: fallbackLang,
        speed: speed,
        rate: rate,
        myGen: myGen,
      ),
    );
    return const SpeechPlayResult.started();
  }

  void _clearPlaybackWaiter(Completer<WavPlaybackEvent> waiter) {
    if (identical(_playbackWaiter, waiter)) {
      _playbackWaiter = null;
    }
    if (!waiter.isCompleted) {
      waiter.complete(WavPlaybackEvent.failed);
    }
  }

  Future<void> _continueRemainingChunks({
    required List<String> chunks,
    required Completer<WavPlaybackEvent> initialWaiter,
    required Future<GeminiTtsSynthesisResult> initialNextSynth,
    required String targetTtsLang,
    required String fallbackLang,
    required TtsSpeedOption speed,
    required double rate,
    required int myGen,
  }) async {
    bool isCancelled() => _disposed || myGen != _generation;
    var activeWaiter = initialWaiter;
    var currentSynthFuture = initialNextSynth;

    try {
      for (var i = 1; i < chunks.length; i++) {
        final prevEvent = await activeWaiter.future;
        if (_disposed || myGen != _generation) return;

        if (prevEvent == WavPlaybackEvent.failed) {
          _geminiActive = false;
          await _speakViaFallback(
            chunks.sublist(i).join(' '),
            languageCode: fallbackLang,
            speed: speed,
            myGen: myGen,
          );
          return;
        }

        final synth = await currentSynthFuture;
        if (_disposed || myGen != _generation) return;

        if (synth.audioData == null) {
          _geminiActive = false;
          await _speakViaFallback(
            chunks.sublist(i).join(' '),
            languageCode: fallbackLang,
            speed: speed,
            myGen: myGen,
          );
          return;
        }

        final isLast = i == chunks.length - 1;
        Future<GeminiTtsSynthesisResult>? nextPrefetch;
        Completer<WavPlaybackEvent>? nextWaiter;
        if (!isLast) {
          nextPrefetch = _geminiClient.synthesize(
            chunks[i + 1],
            languageCode: targetTtsLang,
            isCancelled: isCancelled,
          );
          nextWaiter = Completer<WavPlaybackEvent>();
          _playbackWaiter = nextWaiter;
        } else {
          _playbackWaiter = null;
        }

        final played = await _wavPlayer.playWavBytes(
          synth.audioData!.wavBytes,
          playbackRate: rate,
        );

        if (_disposed || myGen != _generation) {
          if (nextWaiter != null) _clearPlaybackWaiter(nextWaiter);
          if (_disposed) {
            await _wavPlayer.stop();
          }
          return;
        }

        if (!played.ok) {
          if (nextWaiter != null) _clearPlaybackWaiter(nextWaiter);
          _geminiActive = false;
          await _speakViaFallback(
            chunks.sublist(i).join(' '),
            languageCode: fallbackLang,
            speed: speed,
            myGen: myGen,
          );
          return;
        }

        if (!isLast) {
          activeWaiter = nextWaiter!;
          currentSynthFuture = nextPrefetch!;
        }
      }
    } catch (_) {
      if (!_disposed && myGen == _generation) {
        _playbackWaiter = null;
        _geminiActive = false;
        _emitState(SpeechOutputState.idle);
      }
    }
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
    final waiter = _playbackWaiter;
    _playbackWaiter = null;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete(WavPlaybackEvent.failed);
    }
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

/// Splits multi-sentence spoken replies into natural chunks so TTS can play the
/// first sentence while synthesizing the remaining sentences concurrently.
abstract final class SpeechSentenceSplitter {
  static const int _minSplitTextLength = 72;
  static const int _minChunkLength = 24;
  static const int _maxChunks = 3;

  static final Set<String> _abbreviations = <String>{
    'rs',
    'dr',
    'mr',
    'mrs',
    'ms',
    'prof',
    'approx',
    'vs',
    'etc',
    'km',
    'hr',
    'hrs',
    'no',
  };

  static final RegExp _boundaryRegex = RegExp(r'[۔.؟?!]+(?=\s+|$)');

  static List<String> split(String input) {
    final normalized = input.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return const <String>[];
    if (normalized.length <= _minSplitTextLength) {
      return <String>[normalized];
    }

    final rawSegments = <String>[];
    var start = 0;

    for (final match in _boundaryRegex.allMatches(normalized)) {
      final token = match.group(0)!;
      if (token == '.' && _isAbbreviationOrDecimal(normalized, match.start)) {
        continue;
      }
      final piece = normalized.substring(start, match.end).trim();
      if (piece.isNotEmpty) {
        rawSegments.add(piece);
      }
      start = match.end;
      while (start < normalized.length && normalized[start] == ' ') {
        start += 1;
      }
    }

    if (start < normalized.length) {
      final tail = normalized.substring(start).trim();
      if (tail.isNotEmpty) {
        rawSegments.add(tail);
      }
    }

    if (rawSegments.length <= 1) {
      return <String>[normalized];
    }

    // Merge tiny fragments so every TTS request has enough natural context.
    final merged = <String>[];
    var pending = '';
    for (final seg in rawSegments) {
      final candidate = pending.isEmpty ? seg : '$pending $seg';
      if (candidate.length < _minChunkLength || _wordCount(candidate) < 3) {
        pending = candidate;
      } else {
        merged.add(candidate);
        pending = '';
      }
    }
    if (pending.isNotEmpty) {
      if (merged.isEmpty) {
        merged.add(pending);
      } else {
        merged[merged.length - 1] = '${merged.last} $pending';
      }
    }

    if (merged.length <= _maxChunks) {
      return List<String>.unmodifiable(merged);
    }

    final capped = <String>[
      ...merged.take(_maxChunks - 1),
      merged.skip(_maxChunks - 1).join(' '),
    ];
    return List<String>.unmodifiable(capped);
  }

  static bool _isAbbreviationOrDecimal(String text, int dotIndex) {
    if (dotIndex <= 0) return false;
    final prev = text.codeUnitAt(dotIndex - 1);
    if (prev >= 0x30 && prev <= 0x39) {
      return dotIndex + 1 < text.length &&
          text.codeUnitAt(dotIndex + 1) >= 0x30 &&
          text.codeUnitAt(dotIndex + 1) <= 0x39;
    }
    var wordStart = dotIndex - 1;
    while (wordStart > 0 && _isAsciiLetter(text.codeUnitAt(wordStart - 1))) {
      wordStart -= 1;
    }
    final word = text.substring(wordStart, dotIndex).toLowerCase();
    return _abbreviations.contains(word);
  }

  static bool _isAsciiLetter(int code) =>
      (code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A);

  static int _wordCount(String s) =>
      s.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}
