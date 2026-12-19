import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/agent/domain/agent_events.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/domain/agent_tool.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/agent/presentation/agent_session_provider.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/voice/domain/speech_output.dart';
import 'package:fasalguard/features/voice/domain/speech_transcriber.dart';
import 'package:fasalguard/features/voice/domain/voice_confirmation_gate.dart';
import 'package:fasalguard/features/voice/domain/voice_recorder.dart';
import 'package:fasalguard/features/voice/domain/voice_settings.dart';
import 'package:fasalguard/features/voice/presentation/voice_controller.dart';
import 'package:fasalguard/features/voice/presentation/voice_providers.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import '../agent/fake_agent_model.dart';
import 'fake_voice_services.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _StubWeatherRepo implements WeatherRepository {
  const _StubWeatherRepo(this.forecast);

  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async =>
      forecast;
}

Map<String, Map<String, dynamic>> _loadSeeds() {
  const paths = <String>[
    'assets/data/crops.json',
    'assets/data/diseases.json',
    'assets/data/treatments.json',
    'assets/data/products.json',
    'assets/data/mandi_seed.json',
    'assets/data/mandi_markets.json',
  ];
  return <String, Map<String, dynamic>>{
    for (final p in paths)
      p: jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>,
  };
}

WeatherForecast _buildSafeForecast(DateTime anchorDay) {
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];
  for (var d = 0; d < 7; d++) {
    final dayKey = anchorDay.add(Duration(days: d));
    final dayStartUtc = dayKey.subtract(KarachiTime.karachiOffset);
    daily.add(
      DailyForecast(
        date: dayStartUtc,
        weatherCode: 0,
        tempMaxC: 26.0,
        tempMinC: 14.0,
        precipitationProbabilityMax: 5,
        precipitationSumMm: 0.0,
        windSpeedMaxKmh: 7.0,
        sunrise: dayStartUtc.add(const Duration(hours: 6)),
        sunset: dayStartUtc.add(const Duration(hours: 17)),
      ),
    );
    for (var h = 0; h < 24; h++) {
      hourly.add(
        HourlyPoint(
          time: dayStartUtc.add(Duration(hours: h)),
          temperatureC: 24.0,
          precipitationProbability: 5,
          precipitationMm: 0.0,
          windSpeedKmh: 7.0,
          weatherCode: 0,
        ),
      );
    }
  }
  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: anchorDay.subtract(KarachiTime.karachiOffset).add(const Duration(hours: 9)),
      temperatureC: 24.0,
      relativeHumidity: 45,
      weatherCode: 0,
      windSpeedKmh: 7.0,
      precipitationMm: 0.0,
    ),
    hourly: List<HourlyPoint>.unmodifiable(hourly),
    daily: List<DailyForecast>.unmodifiable(daily),
    fetchedAt: DateTime.utc(2026, 12, 17, 4),
    isFromCache: false,
  );
}

Future<({
  ProviderContainer container,
  FakeVoiceRecorder recorder,
  FakeSpeechTranscriber transcriber,
  FakeSpeechOutput speechOutput,
  DateTime Function() advanceNow,
  void Function(Duration) shiftNow,
})> _setupVoiceContainer(
  Map<String, Map<String, dynamic>> seeds, {
  required FakeAgentModel agentModel,
  bool consentAccepted = true,
  String initialLocale = 'en',
  MicPermissionStatus micPermission = MicPermissionStatus.granted,
  TtsLanguageAvailability urduAvailability = TtsLanguageAvailability.available,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: initialLocale,
    VoiceSettingsStore.keyVoiceConsent: consentAccepted,
  });
  final prefs = await SharedPreferences.getInstance();
  var clock = DateTime.utc(2026, 12, 17, 5);
  final recorder = FakeVoiceRecorder(permissionStatus: micPermission);
  final transcriber = FakeSpeechTranscriber();
  final speechOutput = FakeSpeechOutput(initialUrduAvailability: urduAvailability);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seeds)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      weatherRepositoryProvider.overrideWithValue(
        _StubWeatherRepo(_buildSafeForecast(DateTime.utc(2026, 12, 17))),
      ),
      schedulerNowProvider.overrideWithValue(() => clock),
      agentNowProvider.overrideWithValue(() => clock),
      voiceNowProvider.overrideWithValue(() => clock),
      agentModelProvider.overrideWithValue(agentModel),
      voiceRecorderProvider.overrideWithValue(recorder),
      speechTranscriberProvider.overrideWithValue(transcriber),
      speechOutputProvider.overrideWithValue(speechOutput),
    ],
  );

  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Tariq Mahmood',
          cityId: 'multan',
          landAcres: 4.5,
          crops: const <String>['wheat', 'cotton'],
          createdAt: clock,
        ),
      );

  return (
    container: container,
    recorder: recorder,
    transcriber: transcriber,
    speechOutput: speechOutput,
    advanceNow: () => clock,
    shiftNow: (Duration d) => clock = clock.add(d),
  );
}

void main() {
  late Map<String, Map<String, dynamic>> seeds;

  setUpAll(() {
    seeds = _loadSeeds();
  });

  group('VoiceConfirmationGate', () {
    test('pauses create_price_alert & schedule_spray in voice mode, executes real tools on confirm, leaves cancel clean', () async {
      final rig = await _setupVoiceContainer(
        seeds,
        agentModel: FakeAgentModel(),
      );
      addTearDown(rig.container.dispose);

      final gate = rig.container.read(voiceConfirmationGateProvider);
      final pending = <VoiceConfirmationRequest>[];
      final gated = gate.wrapRegistry(onPendingRequest: pending.add);

      final mandiRes = await rig.container.read(agentToolRegistryProvider).execute(
            'get_mandi_price',
            const {'cropId': 'wheat'},
            ToolExecutionContext(
              localeCode: 'en',
              now: rig.advanceNow,
              inputMode: AgentInputMode.voice,
            ),
          );
      final currentWheatRate = mandiRes.data['pricePerMaund'] as int;
      final validTarget = (currentWheatRate * 1.1).round();

      // Voice-origin create_price_alert must pause with needsUserConfirmation and save NOTHING.
      final pausedAlert = await gated.execute(
        'create_price_alert',
        {'cropId': 'wheat', 'targetPrice': validTarget},
        ToolExecutionContext(
          localeCode: 'en',
          now: rig.advanceNow,
          inputMode: AgentInputMode.voice,
        ),
      );
      expect(pausedAlert.ok, isFalse);
      expect(
        pausedAlert.errorCode,
        VoiceConfirmationGate.needsUserConfirmationCode,
      );
      expect(rig.container.read(priceAlertsProvider), isEmpty);
      expect(pending.length, 1);
      expect(pending.first.kind, VoiceConfirmationKind.createPriceAlert);
      expect(pending.first.targetPrice, validTarget);

      // Cancel must NOT save anything.
      final cancelledReq = gate.cancel(pending.first);
      expect(cancelledReq.status, VoiceConfirmationStatus.cancelled);
      expect(rig.container.read(priceAlertsProvider), isEmpty);

      // Voice-origin schedule_spray must also pause and save NOTHING until confirm.
      final pausedSpray = await gated.execute(
        'schedule_spray',
        const {
          'cropId': 'wheat',
          'diseaseId': 'wheat_leaf_rust',
          'reason': 'Wheat leaf rust check',
        },
        ToolExecutionContext(
          localeCode: 'en',
          now: rig.advanceNow,
          inputMode: AgentInputMode.voice,
        ),
      );
      expect(pausedSpray.ok, isFalse);
      expect(
        pausedSpray.errorCode,
        VoiceConfirmationGate.needsUserConfirmationCode,
      );
      expect(rig.container.read(sprayTasksProvider), isEmpty);
      expect(pending.length, 2);

      // Confirm executes the real tool through baseRegistry and returns doneByUser step.
      final exec = await gate.confirm(pending.last, localeCode: 'en');
      expect(exec.toolResult.ok, isTrue);
      expect(exec.request.status, VoiceConfirmationStatus.confirmed);
      expect(exec.step.status, AgentStepStatus.done);
      expect(exec.step.doneByUser, isTrue);
      final savedTasks = rig.container.read(sprayTasksProvider);
      expect(savedTasks.length, 1);
      expect(savedTasks.first.createdBy, SprayTaskSource.agent);

      // Typed turn (`AgentInputMode.text`) runs create_price_alert directly without pausing.
      final typedAlert = await gated.execute(
        'create_price_alert',
        {'cropId': 'wheat', 'targetPrice': validTarget},
        ToolExecutionContext(
          localeCode: 'en',
          now: rig.advanceNow,
          inputMode: AgentInputMode.text,
        ),
      );
      expect(typedAlert.ok, isTrue);
      expect(rig.container.read(priceAlertsProvider).length, 1);

      // add_to_cart stays ungated even in voice mode.
      final products = await rig.container.read(productRepositoryProvider).getAll();
      final inStock = products.firstWhere((p) => p.inStock);
      final cartRes = await gated.execute(
        'add_to_cart',
        {
          'productId': inStock.id,
          'quantity': 1,
          'reason': 'Recommended spray medicine',
        },
        ToolExecutionContext(
          localeCode: 'en',
          now: rig.advanceNow,
          inputMode: AgentInputMode.voice,
        ),
      );
      expect(cartRes.ok, isTrue);
      expect(rig.container.read(cartProvider).length, 1);
    });
  });

  group('VoiceController', () {
    test('enforces privacy consent before recording, converts Roman Urdu voice to Urdu reply, and deletes temp audio', () async {
      final agentModel = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(text: 'آج ملتان میں گندم کا ریٹ مناسب ہے۔'),
        ],
      );
      final rig = await _setupVoiceContainer(
        seeds,
        agentModel: agentModel,
        consentAccepted: false,
        initialLocale: 'ur_Latn',
      );
      addTearDown(rig.container.dispose);
      final controller = rig.container.read(voiceControllerProvider.notifier);

      await controller.onMicPressed();
      expect(rig.container.read(voiceControllerProvider).consentPromptPending, isTrue);
      expect(rig.recorder.startRecordingCalled, isFalse);

      // Declining privacy keeps recorder idle.
      controller.declinePrivacyConsent();
      expect(rig.container.read(voiceControllerProvider).consentPromptPending, isFalse);

      // Accepting privacy starts listening cleanly.
      await controller.acceptPrivacyConsentAndStart();
      expect(rig.container.read(voiceControllerProvider).phase, VoicePhase.listening);
      expect(rig.recorder.createdFilePaths.length, 1);

      // Simulate calibration + speech + > 2s silence.
      Future<void> pumpSamples(
        int startMs,
        int endMs,
        double db,
        int stepMs,
      ) async {
        for (var ms = startMs; ms <= endMs; ms += stepMs) {
          rig.recorder.emitAmplitude(db);
          await Future<void>.delayed(Duration.zero);
          rig.shiftNow(Duration(milliseconds: stepMs));
        }
      }

      await pumpSamples(0, 400, -52.0, 100);
      await pumpSamples(500, 1100, -20.0, 100);
      await pumpSamples(1200, 3400, -52.0, 200);

      // Let async capture finish & agent turn + TTS kick off.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state = rig.container.read(voiceControllerProvider);
      expect(state.phase, VoicePhase.speaking);
      expect(rig.recorder.anyCreatedFileStillExists, isFalse);
      expect(rig.speechOutput.spokenCalls.length, 1);
      // Critical rule: ur_Latn must request Urdu reply and speak as 'ur'.
      expect(rig.speechOutput.spokenCalls.first.languageCode, 'ur');
      expect(
        agentModel.recordedCalls.first.systemInstruction,
        contains('Urdu (Arabic script)'),
      );
      expect(state.lastLatency?.transcribeMs, isNotNull);
    });

    test('never auto-speaks unverifiedFigures reply and allows manual play', () async {
      final agentModel = FakeAgentModel(
        scriptedOutcomes: <Object>[
          // Both initial reply and corrective retry invent Rs. 9999 -> stays unverified.
          const AgentModelTurn(text: 'You should pay Rs. 9999 per maund.'),
          const AgentModelTurn(text: 'Sorry, still around Rs. 9999 per maund.'),
        ],
      );
      final rig = await _setupVoiceContainer(seeds, agentModel: agentModel);
      addTearDown(rig.container.dispose);
      final controller = rig.container.read(voiceControllerProvider.notifier);

      Future<void> pumpSamples(
        int startMs,
        int endMs,
        double db,
        int stepMs,
      ) async {
        for (var ms = startMs; ms <= endMs; ms += stepMs) {
          rig.recorder.emitAmplitude(db);
          await Future<void>.delayed(Duration.zero);
          rig.shiftNow(Duration(milliseconds: stepMs));
        }
      }

      await controller.onMicPressed();
      await pumpSamples(0, 400, -52.0, 100);
      await pumpSamples(500, 1100, -18.0, 100);
      await pumpSamples(1200, 3400, -52.0, 200);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final messages = rig.container.read(agentSessionProvider).messages;
      expect(messages.length, 2);
      expect(messages.last.unverifiedFigures, isTrue);
      // Must NOT auto-speak!
      expect(rig.speechOutput.spokenCalls, isEmpty);
      expect(rig.container.read(voiceControllerProvider).phase, VoicePhase.idle);

      // Manual "Listen anyway" plays cleanly.
      await controller.playEntryAudio(
        messages.last,
        ignoreUnverifiedGuard: true,
      );
      expect(rig.speechOutput.spokenCalls.length, 1);
    });

    test('handles mic denied, permanently denied, missing Urdu TTS, cancel, backgrounding, and transcriber error deletion', () async {
      // 1) Denied permission
      final rigDenied = await _setupVoiceContainer(
        seeds,
        agentModel: FakeAgentModel(),
        micPermission: MicPermissionStatus.denied,
      );
      addTearDown(rigDenied.container.dispose);
      await rigDenied.container.read(voiceControllerProvider.notifier).onMicPressed();
      expect(
        rigDenied.container.read(voiceControllerProvider).uiError,
        VoiceUiError.micPermissionDenied,
      );

      // 2) Permanently denied permission
      rigDenied.recorder.permissionStatus = MicPermissionStatus.permanentlyDenied;
      await rigDenied.container.read(voiceControllerProvider.notifier).onMicPressed();
      expect(
        rigDenied.container.read(voiceControllerProvider).uiError,
        VoiceUiError.micPermissionPermanentlyDenied,
      );

      // 3) Missing Urdu TTS: voice capture works, Urdu reply never falls back to wrong voice.
      final rigNoUrdu = await _setupVoiceContainer(
        seeds,
        agentModel: FakeAgentModel(
          scriptedOutcomes: <Object>[
            const AgentModelTurn(text: 'آج بارش کا امکان نہیں ہے۔'),
          ],
        ),
        initialLocale: 'ur',
        urduAvailability: TtsLanguageAvailability.missing,
      );
      addTearDown(rigNoUrdu.container.dispose);
      final noUrduCtrl = rigNoUrdu.container.read(voiceControllerProvider.notifier);
      await noUrduCtrl.checkUrduVoiceAvailability();
      expect(
        rigNoUrdu.container.read(voiceControllerProvider).missingUrduNoticeVisible,
        isTrue,
      );
      Future<void> pumpSamples(
        int startMs,
        int endMs,
        double db,
        int stepMs,
      ) async {
        for (var ms = startMs; ms <= endMs; ms += stepMs) {
          rigNoUrdu.recorder.emitAmplitude(db);
          await Future<void>.delayed(Duration.zero);
          rigNoUrdu.shiftNow(Duration(milliseconds: stepMs));
        }
      }

      await noUrduCtrl.onMicPressed();
      await pumpSamples(0, 400, -52.0, 100);
      await pumpSamples(500, 1100, -18.0, 100);
      await noUrduCtrl.stopListeningManually();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(rigNoUrdu.speechOutput.spokenCalls, isEmpty);
      expect(rigNoUrdu.container.read(voiceControllerProvider).phase, VoicePhase.idle);

      // 4) Transcriber throws offline -> temp file is STILL deleted!
      rigNoUrdu.transcriber.errorToThrow = const AgentError(
        type: AgentErrorType.offline,
      );
      await noUrduCtrl.onMicPressed();
      await pumpSamples(0, 400, -52.0, 100);
      await pumpSamples(500, 1100, -18.0, 100);
      await noUrduCtrl.stopListeningManually();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(rigNoUrdu.recorder.anyCreatedFileStillExists, isFalse);
      expect(
        rigNoUrdu.container.read(voiceControllerProvider).uiError,
        VoiceUiError.offline,
      );

      // 5) Backgrounding discards temp audio & stops TTS/recording cleanly.
      rigNoUrdu.transcriber.errorToThrow = null;
      await noUrduCtrl.onMicPressed();
      expect(rigNoUrdu.recorder.anyCreatedFileStillExists, isTrue);
      await noUrduCtrl.onAppBackgrounded();
      expect(rigNoUrdu.recorder.anyCreatedFileStillExists, isFalse);
      expect(rigNoUrdu.container.read(voiceControllerProvider).phase, VoicePhase.idle);
      expect(rigNoUrdu.speechOutput.stopCalls, greaterThan(0));
    });

    test('editAndResendLastTranscript rewinds previous turn & pending confirmations and runs edited text', () async {
      final model = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(text: 'Reply for old transcript'),
          const AgentModelTurn(text: 'Reply for edited transcript'),
        ],
      );
      final rig = await _setupVoiceContainer(seeds, agentModel: model);
      addTearDown(rig.container.dispose);
      final controller = rig.container.read(voiceControllerProvider.notifier);

      await controller.sendTypedQuery('wrong question');
      expect(rig.container.read(agentSessionProvider).messages.length, 2);

      final editedOk = await controller.editAndResendLastTranscript('correct question');
      expect(editedOk, isTrue);

      final msgs = rig.container.read(agentSessionProvider).messages;
      expect(msgs.length, 2);
      expect(msgs.first.text, 'correct question');
      expect(msgs.last.text, 'Reply for edited transcript');
    });

    test('manual Stop submits soft speech (>=450 ms elapsed) even if amplitude stayed below auto-threshold', () async {
      final model = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(text: 'آج موسم صاف ہے۔'),
        ],
      );
      final rig = await _setupVoiceContainer(
        seeds,
        agentModel: model,
        initialLocale: 'ur',
      );
      rig.transcriber.nextResult = const TranscriptionResult(
        transcript: 'آج موسم کیسا ہے',
        isSpeech: true,
        language: DetectedSpeechLanguage.ur,
        unclear: false,
      );
      addTearDown(rig.container.dispose);
      final ctrl = rig.container.read(voiceControllerProvider.notifier);

      await ctrl.onMicPressed();
      for (var ms = 0; ms <= 600; ms += 100) {
        rig.recorder.emitAmplitude(-49.0);
        await Future<void>.delayed(Duration.zero);
        rig.shiftNow(const Duration(milliseconds: 100));
      }
      await ctrl.stopListeningManually();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final msgs = rig.container.read(agentSessionProvider).messages;
      expect(msgs.length, 2);
      expect(msgs.first.text, 'آج موسم کیسا ہے');
      expect(rig.container.read(voiceControllerProvider).uiError, isNull);
    });

    test('speaks Urdu via Gemini route when farmer speaks Urdu even in English UI', () async {
      final model = FakeAgentModel(
        scriptedOutcomes: <Object>[
          const AgentModelTurn(text: 'کل صبح اسپرے کرنا محفوظ ہے۔'),
        ],
      );
      final rig = await _setupVoiceContainer(
        seeds,
        agentModel: model,
        initialLocale: 'en',
      );
      rig.transcriber.nextResult = const TranscriptionResult(
        transcript: 'کیا کل اسپرے کروں؟',
        isSpeech: true,
        language: DetectedSpeechLanguage.ur,
        unclear: false,
      );
      addTearDown(rig.container.dispose);
      final ctrl = rig.container.read(voiceControllerProvider.notifier);

      await ctrl.onMicPressed();
      for (var ms = 0; ms <= 400; ms += 100) {
        rig.recorder.emitAmplitude(-52.0);
        await Future<void>.delayed(Duration.zero);
        rig.shiftNow(const Duration(milliseconds: 100));
      }
      for (var ms = 500; ms <= 1000; ms += 100) {
        rig.recorder.emitAmplitude(-20.0);
        await Future<void>.delayed(Duration.zero);
        rig.shiftNow(const Duration(milliseconds: 100));
      }
      await ctrl.stopListeningManually();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(rig.speechOutput.spokenCalls, hasLength(1));
      expect(rig.speechOutput.spokenCalls.first.languageCode, 'ur');
      expect(
        model.recordedCalls.first.systemInstruction,
        contains('Urdu (Arabic script)'),
      );
    });
  });
}
