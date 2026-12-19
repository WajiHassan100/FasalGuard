import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/voice/data/gemini_tts_output.dart';
import 'package:fasalguard/features/voice/domain/gemini_tts_client.dart';
import 'package:fasalguard/features/voice/domain/speech_output.dart';
import 'package:fasalguard/features/voice/domain/voice_settings.dart';
import 'package:fasalguard/features/voice/domain/wav_audio_player.dart';
import 'package:fasalguard/features/voice/domain/wav_encoder.dart';
import 'package:fasalguard/features/voice/presentation/voice_providers.dart';
import 'package:fasalguard/features/voice/presentation/widgets/voice_sheets.dart';

import 'fake_voice_services.dart';

class _FakeGeminiTtsClient implements GeminiTtsClient {
  _FakeGeminiTtsClient();

  final List<({String text, String languageCode})> requests =
      <({String text, String languageCode})>[];
  List<String> get requestedTexts =>
      requests.map((r) => r.text).toList(growable: false);

  GeminiTtsSynthesisResult nextResult = GeminiTtsSynthesisResult.success(
    GeminiTtsAudioData(
      wavBytes: WavEncoder.wrapPcm16Mono(Uint8List(480)),
      mimeType: 'audio/wav',
      durationMs: 10,
    ),
  );
  Completer<GeminiTtsSynthesisResult>? pendingCompleter;
  bool lastObservedCancelled = false;

  @override
  Future<GeminiTtsSynthesisResult> synthesize(
    String text, {
    required String languageCode,
    bool Function()? isCancelled,
  }) async {
    requests.add((text: text, languageCode: languageCode));
    final pending = pendingCompleter;
    if (pending != null) {
      final result = await pending.future;
      lastObservedCancelled = isCancelled?.call() ?? false;
      return result;
    }
    lastObservedCancelled = isCancelled?.call() ?? false;
    return nextResult;
  }
}

class _FakeWavAudioPlayer implements WavAudioPlayer {
  final StreamController<WavPlaybackEvent> _events =
      StreamController<WavPlaybackEvent>.broadcast();

  final List<({Uint8List bytes, double rate})> playCalls =
      <({Uint8List bytes, double rate})>[];
  int stopCalls = 0;
  bool failNextPlay = false;

  @override
  Stream<WavPlaybackEvent> get events => _events.stream;

  void completePlayback() {
    if (!_events.isClosed) {
      _events.add(WavPlaybackEvent.completed);
    }
  }

  @override
  Future<WavPlayResult> playWavBytes(
    Uint8List wavBytes, {
    double playbackRate = 1.0,
  }) async {
    playCalls.add((bytes: wavBytes, rate: playbackRate));
    if (failNextPlay) {
      return const WavPlayResult.failed(errorDetail: 'Device codec rejected');
    }
    return const WavPlayResult.started(method: 'BytesSource (in-memory)');
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
  }

  @override
  Future<void> dispose() async {
    if (!_events.isClosed) {
      await _events.close();
    }
  }
}

void main() {
  group('GeminiTtsConfig & VoiceSettingsStore', () {
    test('uses phone-verified Gemini 3.8 Flash TTS, Puck voice, and ur-PK', () {
      expect(GeminiTtsConfig.modelId, 'gemini-3.8-flash-tts');
      expect(GeminiTtsConfig.voiceName, 'Puck');
      expect(GeminiTtsConfig.languageCode, 'ur-PK');
    });

    test('persists VoiceQualityOption with betterOnline default', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final store = VoiceSettingsStore(prefs);

      expect(store.load().voiceQuality, VoiceQualityOption.betterOnline);

      await store.save(
        const VoiceSettings(voiceQuality: VoiceQualityOption.phoneVoice),
      );
      expect(store.load().voiceQuality, VoiceQualityOption.phoneVoice);
    });
  });

  group('GeminiTtsOutput routing, sanitization, stop & fallback', () {
    late _FakeGeminiTtsClient geminiClient;
    late _FakeWavAudioPlayer wavPlayer;
    late FakeSpeechOutput fallback;
    late VoiceQualityOption quality;
    late GeminiTtsOutput output;

    setUp(() {
      geminiClient = _FakeGeminiTtsClient();
      wavPlayer = _FakeWavAudioPlayer();
      fallback = FakeSpeechOutput();
      quality = VoiceQualityOption.betterOnline;
      output = GeminiTtsOutput(
        geminiClient: geminiClient,
        wavPlayer: wavPlayer,
        fallback: fallback,
        readVoiceQuality: () => quality,
      );
    });

    tearDown(() async {
      await output.dispose();
    });

    test('routes English replies through Gemini (en-US) in Better (online) mode and falls back on failure', () async {
      final result = await output.speak(
        'Wheat rate is Rs. 3200 per maund.',
        languageCode: 'en',
        speed: TtsSpeedOption.normal,
      );

      expect(result.started, isTrue);
      expect(geminiClient.requests, hasLength(1));
      expect(geminiClient.requests.first.languageCode, 'en-US');
      expect(wavPlayer.playCalls, hasLength(1));
      expect(fallback.spokenCalls, isEmpty);

      wavPlayer.completePlayback();
      await pumpEventQueue();
      expect(output.currentState, SpeechOutputState.idle);

      // Automatic fallback to system English TTS on Gemini error.
      geminiClient.nextResult = const GeminiTtsSynthesisResult.failure(
        GeminiTtsFailureReason.offline,
      );
      final fb = await output.speak(
        'Spray tomorrow morning.',
        languageCode: 'en',
        speed: TtsSpeedOption.normal,
      );
      expect(fb.started, isTrue);
      expect(fallback.spokenCalls, hasLength(1));
      expect(fallback.spokenCalls.first.languageCode, 'en');
    });

    test('routes Urdu-script text to Gemini ur-PK even if UI languageCode was en', () async {
      final result = await output.speak(
        'آج موسم صاف ہے اور کل صبح اسپرے محفوظ ہے۔',
        languageCode: 'en',
        speed: TtsSpeedOption.normal,
      );

      expect(result.started, isTrue);
      expect(geminiClient.requests, hasLength(1));
      expect(geminiClient.requests.first.languageCode, 'ur-PK');
      expect(wavPlayer.playCalls, hasLength(1));
      expect(fallback.spokenCalls, isEmpty);
    });

    test('routes both Urdu and English replies to system TTS when Phone voice setting is active', () async {
      quality = VoiceQualityOption.phoneVoice;

      final urResult = await output.speak(
        'ملتان میں گندم کا ریٹ 3200 روپے فی من ہے۔',
        languageCode: 'ur',
        speed: TtsSpeedOption.slow,
      );
      final enResult = await output.speak(
        'Tomorrow morning is safe for spraying.',
        languageCode: 'en',
        speed: TtsSpeedOption.normal,
      );

      expect(urResult.started, isTrue);
      expect(enResult.started, isTrue);
      expect(geminiClient.requestedTexts, isEmpty);
      expect(fallback.spokenCalls, hasLength(2));
      expect(fallback.spokenCalls[0].speed, TtsSpeedOption.slow);
      expect(fallback.spokenCalls[1].languageCode, 'en');
    });

    test('speaks sanitized Urdu text via Gemini and completes state stream cleanly', () async {
      final states = <SpeechOutputState>[];
      final sub = output.stateStream.listen(states.add);
      addTearDown(sub.cancel);

      final result = await output.speak(
        '**ملتان** میں گندم کا ریٹ `3200` روپے ہے۔ 🌾 https://example.com',
        languageCode: 'ur',
        speed: TtsSpeedOption.slow,
      );

      expect(result.started, isTrue);
      expect(geminiClient.requestedTexts, <String>['ملتان میں گندم کا ریٹ 3200 روپے ہے۔']);
      expect(wavPlayer.playCalls, hasLength(1));
      expect(wavPlayer.playCalls.first.rate, GeminiTtsConfig.slowPlaybackRate);
      expect(fallback.spokenCalls, isEmpty);
      expect(output.currentState, SpeechOutputState.speaking);

      wavPlayer.completePlayback();
      await pumpEventQueue();
      expect(output.currentState, SpeechOutputState.idle);
      expect(states, containsAllInOrder(<SpeechOutputState>[
        SpeechOutputState.speaking,
        SpeechOutputState.idle,
      ]));
    });

    test('automatically falls back to system Urdu TTS on Gemini failure without raw errors', () async {
      for (final reason in <GeminiTtsFailureReason>[
        GeminiTtsFailureReason.offline,
        GeminiTtsFailureReason.timeout,
        GeminiTtsFailureReason.quotaOrRateLimit,
        GeminiTtsFailureReason.unavailable,
        GeminiTtsFailureReason.blocked,
        GeminiTtsFailureReason.empty,
      ]) {
        fallback.spokenCalls.clear();
        geminiClient.nextResult = GeminiTtsSynthesisResult.failure(reason);

        final res = await output.speak(
          'کل صبح اسپرے کرنا بہتر ہے۔',
          languageCode: 'ur',
          speed: TtsSpeedOption.normal,
        );

        expect(res.started, isTrue, reason: 'Failed fallback for $reason');
        expect(fallback.spokenCalls, hasLength(1));
      }
    });

    test('falls back cleanly when WAV player fails and propagates missingUrduVoice without wrong-language fallback', () async {
      wavPlayer.failNextPlay = true;
      fallback.setUrduAvailability(TtsLanguageAvailability.missing);

      final res = await output.speak(
        'گندم کی فصل کا معائنہ کریں۔',
        languageCode: 'ur',
        speed: TtsSpeedOption.normal,
      );

      expect(res.started, isFalse);
      expect(res.missingUrduVoice, isTrue);
      expect(fallback.spokenCalls, isEmpty);
      expect(output.currentState, SpeechOutputState.idle);
    });

    test('stop() cancels in-flight Gemini synthesis so no ghost audio plays', () async {
      final completer = Completer<GeminiTtsSynthesisResult>();
      geminiClient.pendingCompleter = completer;

      final speakFuture = output.speak(
        'آج موسم صاف ہے۔',
        languageCode: 'ur',
        speed: TtsSpeedOption.normal,
      );
      await pumpEventQueue();
      expect(output.currentState, SpeechOutputState.speaking);

      await output.stop();
      expect(output.currentState, SpeechOutputState.idle);

      completer.complete(
        GeminiTtsSynthesisResult.success(
          GeminiTtsAudioData(
            wavBytes: WavEncoder.wrapPcm16Mono(Uint8List(320)),
            mimeType: 'audio/wav',
            durationMs: 6,
          ),
        ),
      );

      final result = await speakFuture;
      expect(result.started, isFalse);
      expect(geminiClient.lastObservedCancelled, isTrue);
      expect(wavPlayer.playCalls, isEmpty);
      expect(fallback.spokenCalls, isEmpty);
      expect(output.currentState, SpeechOutputState.idle);
    });

    test('overlapping speak() discards stale synthesis when newer reply begins', () async {
      final firstCompleter = Completer<GeminiTtsSynthesisResult>();
      geminiClient.pendingCompleter = firstCompleter;

      final firstFuture = output.speak(
        'پہلا جملہ۔',
        languageCode: 'ur',
        speed: TtsSpeedOption.normal,
      );
      await pumpEventQueue();

      geminiClient.pendingCompleter = null;
      final secondResult = await output.speak(
        'دوسرا جملہ۔',
        languageCode: 'ur',
        speed: TtsSpeedOption.normal,
      );
      expect(secondResult.started, isTrue);
      expect(wavPlayer.playCalls, hasLength(1));

      firstCompleter.complete(
        GeminiTtsSynthesisResult.success(
          GeminiTtsAudioData(
            wavBytes: WavEncoder.wrapPcm16Mono(Uint8List(320)),
            mimeType: 'audio/wav',
            durationMs: 6,
          ),
        ),
      );

      final firstResult = await firstFuture;
      expect(firstResult.started, isFalse);
      expect(wavPlayer.playCalls, hasLength(1));
      expect(output.currentState, SpeechOutputState.speaking);
    });

    test('checkUrduAvailability reports available online and delegates in Phone voice mode', () async {
      fallback.setUrduAvailability(TtsLanguageAvailability.missing);

      expect(
        await output.checkUrduAvailability(),
        TtsLanguageAvailability.available,
      );

      quality = VoiceQualityOption.phoneVoice;
      expect(
        await output.checkUrduAvailability(),
        TtsLanguageAvailability.missing,
      );
    });
  });

  group('VoiceSettingsSheet voice quality toggle', () {
    testWidgets('renders persisted Voice quality options and rechecks Urdu availability', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'en',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeSpeech = FakeSpeechOutput(
        initialUrduAvailability: TtsLanguageAvailability.available,
      );

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            speechOutputProvider.overrideWithValue(fakeSpeech),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light(),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Builder(
                    builder: (ctx) => Center(
                      child: ElevatedButton(
                        onPressed: () => showVoiceSettingsSheet(ctx),
                        child: const Text('Open'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Voice quality'), findsOneWidget);
      expect(find.text('Better (online)'), findsOneWidget);
      expect(find.text('Phone voice'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('voice_quality_opt_phone_voice')),
      );
      await tester.tap(
        find.byKey(const ValueKey('voice_quality_opt_phone_voice')),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(voiceSettingsProvider).voiceQuality,
        VoiceQualityOption.phoneVoice,
      );
      expect(
        prefs.getString(VoiceSettingsStore.keyVoiceQuality),
        VoiceQualityOption.phoneVoice.id,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders localized Voice quality chips cleanly in Urdu RTL at 1.3x scale', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'ur',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeSpeech = FakeSpeechOutput(
        initialUrduAvailability: TtsLanguageAvailability.available,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            speechOutputProvider.overrideWithValue(fakeSpeech),
          ],
          child: MaterialApp(
            locale: const Locale('ur'),
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: Builder(
                    builder: (ctx) => Center(
                      child: ElevatedButton(
                        onPressed: () => showVoiceSettingsSheet(ctx),
                        child: const Text('Open'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('آواز کا معیار'), findsOneWidget);
      expect(find.text('بہتر (آن لائن)'), findsOneWidget);
      expect(find.text('فون کی آواز'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('voice_view_privacy_tile')),
      );
      await tester.tap(find.byKey(const ValueKey('voice_view_privacy_tile')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('جواب کا متن بھی بولنے کے لیے گوگل کو بھیجا جاتا ہے'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('voice privacy consent sheet mentions reply text is sent to Google in Better (online) mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => showVoicePrivacyConsentSheet(ctx),
                  child: const Text('Consent'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Consent'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('reply text is also sent to Google to be spoken'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
