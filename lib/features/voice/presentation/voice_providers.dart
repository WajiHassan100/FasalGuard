import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../agent/domain/agent_runner.dart';
import '../../agent/domain/agent_tool_registry.dart';
import '../../agent/presentation/agent_providers.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../weather/domain/demo_weather_controller.dart';
import '../../weather/domain/weather_forecast.dart';
import '../../weather/presentation/weather_providers.dart';
import '../data/audioplayers_wav_player.dart';
import '../data/firebase_gemini_tts_client.dart';
import '../data/gemini_transcriber.dart';
import '../data/gemini_tts_output.dart';
import '../data/record_package_recorder.dart';
import '../data/system_tts_output.dart';
import '../domain/gemini_tts_client.dart';
import '../domain/speech_output.dart';
import '../domain/speech_transcriber.dart';
import '../domain/voice_confirmation_gate.dart';
import '../domain/voice_recorder.dart';
import '../domain/voice_settings.dart';
import '../domain/wav_audio_player.dart';

/// Builds a voice-scoped [AgentRunner] wrapping a gated [AgentToolRegistry].
typedef VoiceRunnerFactory = AgentRunner Function(AgentToolRegistry registry);

/// Clock used for voice capture timing and latency telemetry.
final voiceNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Persistence helper for Voice Assistant user settings and privacy consent.
final voiceSettingsStoreProvider = Provider<VoiceSettingsStore>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return VoiceSettingsStore(prefs);
});

/// Manages reactive persisted settings (silence timeout, auto-speak, TTS speed, consent).
class VoiceSettingsNotifier extends Notifier<VoiceSettings> {
  @override
  VoiceSettings build() {
    final store = ref.watch(voiceSettingsStoreProvider);
    return store.load();
  }

  Future<void> setSilenceTimeout(SilenceTimeoutOption option) async {
    final next = state.copyWith(silenceTimeout: option);
    state = next;
    await ref.read(voiceSettingsStoreProvider).save(next);
  }

  Future<void> setAutoSpeak(bool enabled) async {
    final next = state.copyWith(autoSpeakVoiceReplies: enabled);
    state = next;
    await ref.read(voiceSettingsStoreProvider).save(next);
  }

  Future<void> setSpeechSpeed(TtsSpeedOption speed) async {
    final next = state.copyWith(speechSpeed: speed);
    state = next;
    await ref.read(voiceSettingsStoreProvider).save(next);
  }

  Future<void> setVoiceQuality(VoiceQualityOption quality) async {
    if (state.voiceQuality == quality) return;
    final next = state.copyWith(voiceQuality: quality);
    state = next;
    await ref.read(voiceSettingsStoreProvider).save(next);
  }

  Future<void> acceptPrivacyConsent() async {
    if (state.voiceConsentAccepted) return;
    final next = state.copyWith(voiceConsentAccepted: true);
    state = next;
    await ref.read(voiceSettingsStoreProvider).save(next);
  }
}

final voiceSettingsProvider =
    NotifierProvider<VoiceSettingsNotifier, VoiceSettings>(
  VoiceSettingsNotifier.new,
);

/// Audio capture service (`record` 16 kHz mono WAV).
final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final settingsStore = ref.watch(voiceSettingsStoreProvider);
  final recorder = RecordPackageRecorder(settingsStore: settingsStore);
  ref.onDispose(() => unawaited(recorder.dispose()));
  return recorder;
});

/// Audio-to-transcript service via Firebase AI Logic.
final speechTranscriberProvider = Provider<SpeechTranscriber>((ref) {
  return GeminiTranscriber(
    httpClient: ref.watch(agentHttpClientProvider),
  );
});

/// Online Gemini TTS synthesizer (`gemini-3.8-flash-tts`, `Puck`, `ur-PK`).
final geminiTtsClientProvider = Provider<GeminiTtsClient>((ref) {
  return FirebaseGeminiTtsClient(
    httpClient: ref.watch(agentHttpClientProvider),
  );
});

/// Shared WAV playback adapter (in-memory BytesSource + auto-deleted temp cache fallback).
final wavAudioPlayerProvider = Provider<WavAudioPlayer>((ref) {
  final player = AudioplayersWavPlayer();
  ref.onDispose(() => unawaited(player.dispose()));
  return player;
});

/// Device system Text-to-Speech fallback backend.
final systemSpeechOutputProvider = Provider<SpeechOutput>((ref) {
  final tts = SystemTtsOutput();
  ref.onDispose(() => unawaited(tts.dispose()));
  return tts;
});

/// Hybrid SpeechOutput: online Gemini TTS for Urdu when selected, system TTS fallback & English.
final speechOutputProvider = Provider<SpeechOutput>((ref) {
  final tts = GeminiTtsOutput(
    geminiClient: ref.watch(geminiTtsClientProvider),
    wavPlayer: ref.watch(wavAudioPlayerProvider),
    fallback: ref.watch(systemSpeechOutputProvider),
    readVoiceQuality: () => ref.read(voiceSettingsProvider).voiceQuality,
  );
  ref.onDispose(() => unawaited(tts.dispose()));
  return tts;
});

/// Confirmation gate pausing voice-triggered `create_price_alert` and `schedule_spray`.
final voiceConfirmationGateProvider = Provider<VoiceConfirmationGate>((ref) {
  Future<WeatherForecast> readEffectiveForecast() async {
    final current = ref.read(effectiveWeatherForecastProvider);
    if (current.asData?.value case final loaded?) {
      return loaded;
    }
    final live = await ref.read(weatherForecastProvider.future);
    final simDate = ref.read(demoWeatherControllerProvider).simulatedRainDate;
    return overlayRainSimulation(live, simDate);
  }

  return VoiceConfirmationGate(
    baseRegistry: ref.watch(agentToolRegistryProvider),
    cropRepository: ref.watch(cropRepositoryProvider),
    diseaseRepository: ref.watch(diseaseRepositoryProvider),
    productRepository: ref.watch(productRepositoryProvider),
    mandiRepository: ref.watch(mandiRepositoryProvider),
    readForecast: readEffectiveForecast,
    readFarmProfile: () => ref.read(farmProfileProvider),
    now: ref.watch(agentNowProvider),
  );
});

/// Factory producing gated [AgentRunner] instances using the app's configured model.
final voiceRunnerFactoryProvider = Provider<VoiceRunnerFactory>((ref) {
  final model = ref.watch(agentModelProvider);
  final now = ref.watch(agentNowProvider);
  return (AgentToolRegistry registry) => AgentRunner(
        model: model,
        registry: registry,
        now: now,
      );
});
