import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../domain/speech_output.dart';
import '../domain/voice_rules.dart';
import '../domain/voice_settings.dart';

/// System Text-to-Speech backend built on `flutter_tts`.
///
/// Enforces honest Urdu voice checks so Urdu answers are never spoken through a
/// non-Urdu fallback voice.
class SystemTtsOutput implements SpeechOutput {
  SystemTtsOutput({
    FlutterTts? tts,
    MethodChannel? systemChannel,
  })  : _tts = tts ?? FlutterTts(),
        _systemChannel =
            systemChannel ?? const MethodChannel('com.fasalguard.app/system');

  static const List<String> _urduTagOrder = <String>[
    'ur-PK',
    'ur-IN',
    'ur',
  ];
  static const List<String> _englishTagOrder = <String>[
    'en-PK',
    'en-IN',
    'en-GB',
    'en-US',
    'en',
  ];

  final FlutterTts _tts;
  final MethodChannel _systemChannel;

  final StreamController<SpeechOutputState> _stateController =
      StreamController<SpeechOutputState>.broadcast();
  final StreamController<TtsLanguageAvailability> _urduController =
      StreamController<TtsLanguageAvailability>.broadcast();

  SpeechOutputState _currentState = SpeechOutputState.idle;
  TtsLanguageAvailability _currentUrduAvailability =
      TtsLanguageAvailability.unknown;
  bool _configured = false;
  bool _disposed = false;
  String? _selectedUrduTag;
  Map<String, String>? _selectedUrduVoice;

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
    if (_disposed || _currentState == state) {
      return;
    }
    _currentState = state;
    _stateController.add(state);
  }

  void _emitUrduAvailability(TtsLanguageAvailability value) {
    if (_disposed || _currentUrduAvailability == value) {
      return;
    }
    _currentUrduAvailability = value;
    _urduController.add(value);
  }

  Future<void> _ensureConfigured() async {
    if (_configured || _disposed) {
      return;
    }
    _configured = true;
    try {
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {
      // Ignore if platform doesn't support explicit completion mode toggle.
    }
    _tts.setStartHandler(() {
      _emitState(SpeechOutputState.speaking);
    });
    _tts.setCompletionHandler(() {
      _emitState(SpeechOutputState.idle);
    });
    _tts.setCancelHandler(() {
      _emitState(SpeechOutputState.idle);
    });
    _tts.setErrorHandler((dynamic _) {
      _emitState(SpeechOutputState.idle);
    });
  }

  bool _isTruthyResult(dynamic result) {
    if (result is bool) {
      return result;
    }
    if (result is num) {
      return result == 1;
    }
    return false;
  }

  String _normalizeLocaleTag(String raw) {
    return raw.trim().replaceAll('_', '-').toLowerCase();
  }

  Future<Map<String, String>?> _findUrduVoiceFromEngine() async {
    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is! List) {
        return null;
      }
      final candidates = <({String locale, Map<String, String> voice})>[];
      for (final item in rawVoices) {
        if (item is! Map) {
          continue;
        }
        final name = item['name']?.toString();
        final locale = item['locale']?.toString();
        if (name == null || locale == null) {
          continue;
        }
        final normalized = _normalizeLocaleTag(locale);
        if (normalized == 'ur' || normalized.startsWith('ur-')) {
          candidates.add((
            locale: normalized,
            voice: <String, String>{
              'name': name,
              'locale': locale,
            },
          ));
        }
      }
      if (candidates.isEmpty) {
        return null;
      }
      for (final preferred in _urduTagOrder) {
        final target = preferred.toLowerCase();
        for (final candidate in candidates) {
          if (candidate.locale == target) {
            return candidate.voice;
          }
        }
      }
      return candidates.first.voice;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<TtsLanguageAvailability> checkUrduAvailability() async {
    await _ensureConfigured();
    _selectedUrduTag = null;
    _selectedUrduVoice = null;

    try {
      for (final tag in _urduTagOrder) {
        final available = _isTruthyResult(await _tts.isLanguageAvailable(tag));
        if (available) {
          _selectedUrduTag = tag;
          _selectedUrduVoice = await _findUrduVoiceFromEngine();
          _emitUrduAvailability(TtsLanguageAvailability.available);
          return TtsLanguageAvailability.available;
        }
      }

      final voice = await _findUrduVoiceFromEngine();
      if (voice != null) {
        _selectedUrduVoice = voice;
        _selectedUrduTag = voice['locale'];
        _emitUrduAvailability(TtsLanguageAvailability.available);
        return TtsLanguageAvailability.available;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VoiceTts] Urdu probe failed cleanly: ${e.runtimeType}');
      }
    }

    _emitUrduAvailability(TtsLanguageAvailability.missing);
    return TtsLanguageAvailability.missing;
  }

  Future<bool> _applyUrduLanguage() async {
    var availability = _currentUrduAvailability;
    if (availability == TtsLanguageAvailability.unknown ||
        availability == TtsLanguageAvailability.missing) {
      availability = await checkUrduAvailability();
    }
    if (availability != TtsLanguageAvailability.available) {
      return false;
    }

    final tagsToTry = <String>[
      ?_selectedUrduTag,
      ..._urduTagOrder.where((t) => t != _selectedUrduTag),
    ];

    for (final tag in tagsToTry) {
      try {
        final result = await _tts.setLanguage(tag);
        if (_isTruthyResult(result)) {
          final voice = _selectedUrduVoice ?? await _findUrduVoiceFromEngine();
          if (voice != null) {
            try {
              await _tts.setVoice(voice);
            } catch (_) {
              // Setting preferred voice is best-effort once Urdu locale succeeded.
            }
          }
          _selectedUrduTag = tag;
          return true;
        }
      } catch (_) {
        // Try next Urdu tag candidate.
      }
    }

    _emitUrduAvailability(TtsLanguageAvailability.missing);
    return false;
  }

  Future<void> _applyEnglishLanguage() async {
    for (final tag in _englishTagOrder) {
      try {
        if (_isTruthyResult(await _tts.isLanguageAvailable(tag))) {
          final res = await _tts.setLanguage(tag);
          if (_isTruthyResult(res)) {
            return;
          }
        }
      } catch (_) {
        // Continue down English fallback order.
      }
    }
    try {
      await _tts.setLanguage('en-US');
    } catch (_) {
      // Ignore if default locale already applies.
    }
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

    await _ensureConfigured();
    await stop();

    final isUrdu = languageCode.trim().toLowerCase().startsWith('ur');
    if (isUrdu) {
      final ready = await _applyUrduLanguage();
      if (!ready) {
        if (kDebugMode) {
          debugPrint('[VoiceTts] Urdu TTS missing; skipped fallback speech.');
        }
        return const SpeechPlayResult.missingUrduVoice();
      }
    } else {
      await _applyEnglishLanguage();
    }

    final rate = speed == TtsSpeedOption.slow
        ? VoiceRules.ttsSlowRate
        : VoiceRules.ttsNormalRate;
    try {
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(1.0);
      _emitState(SpeechOutputState.speaking);
      final speakResult = await _tts.speak(cleanText, focus: true);
      if (speakResult == 0 || speakResult == false) {
        _emitState(SpeechOutputState.idle);
        return const SpeechPlayResult.failed();
      }
      if (kDebugMode) {
        debugPrint(
          '[VoiceTts] Started speech (lang=${isUrdu ? 'ur' : 'en'}, speed=${speed.name}, chars=${cleanText.length})',
        );
      }
      return const SpeechPlayResult.started();
    } catch (e) {
      _emitState(SpeechOutputState.idle);
      if (kDebugMode) {
        debugPrint('[VoiceTts] Speak failed cleanly: ${e.runtimeType}');
      }
      return const SpeechPlayResult.failed();
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore stop failures cleanly.
    }
    _emitState(SpeechOutputState.idle);
  }

  @override
  Future<bool> openTtsSettings() async {
    try {
      final opened = await _systemChannel.invokeMethod<bool>('openTtsSettings');
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    await stop();
    _disposed = true;
    await _stateController.close();
    await _urduController.close();
  }
}
