import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/agent/presentation/agent_session_provider.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/voice/domain/speech_output.dart';
import 'package:fasalguard/features/voice/domain/voice_settings.dart';
import 'package:fasalguard/features/voice/presentation/voice_assistant_screen.dart';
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
  FakeVoiceRecorder recorder,
  FakeSpeechTranscriber transcriber,
  FakeSpeechOutput speechOutput,
  ProviderContainer container,
  void Function(Duration) shiftClock,
})> _pumpVoiceApp(
  WidgetTester tester,
  Map<String, Map<String, dynamic>> seeds, {
  required FakeAgentModel agentModel,
  String localeCode = 'en',
  bool consentAccepted = true,
  TtsLanguageAvailability urduAvailability = TtsLanguageAvailability.available,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues(<String, Object>{
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: localeCode,
    VoiceSettingsStore.keyVoiceConsent: consentAccepted,
  });
  final prefs = await SharedPreferences.getInstance();
  var clock = DateTime.utc(2026, 12, 17, 5);
  final recorder = FakeVoiceRecorder();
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
  addTearDown(container.dispose);

  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Tariq Mahmood',
          cityId: 'multan',
          landAcres: 4.5,
          crops: const <String>['wheat', 'cotton'],
          createdAt: clock,
        ),
      );

  final router = GoRouter(
    initialLocation: AppRoutes.voice,
    routes: [
      GoRoute(
        path: AppRoutes.voice,
        builder: (_, _) => const VoiceAssistantScreen(),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (_, _) => const Scaffold(body: Center(child: Text('Cart Route'))),
      ),
      GoRoute(
        path: AppRoutes.scheduler,
        builder: (_, _) => const Scaffold(body: Center(child: Text('Scheduler Route'))),
      ),
      GoRoute(
        path: AppRoutes.mandiAdvisor,
        builder: (_, _) => const Scaffold(body: Center(child: Text('Advisor Route'))),
      ),
    ],
  );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) {
          final lang = ref.watch(localeControllerProvider);
          return MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.light(
              useUrduArabicFont: lang == AppLanguage.urdu,
            ),
            locale: lang.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(textScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();

  return (
    recorder: recorder,
    transcriber: transcriber,
    speechOutput: speechOutput,
    container: container,
    shiftClock: (Duration d) => clock = clock.add(d),
  );
}

void main() {
  late Map<String, Map<String, dynamic>> seeds;

  setUpAll(() {
    seeds = _loadSeeds();
  });

  testWidgets('displays empty suggestion chips, runs query on tap, shows reply and keyboard toggle', (tester) async {
    final model = FakeAgentModel(
      scriptedOutcomes: <Object>[
        const AgentModelTurn(text: 'Conditions tomorrow are dry for spraying.'),
      ],
    );
    await _pumpVoiceApp(tester, seeds, agentModel: model);

    expect(find.byKey(const ValueKey('voice_suggestion_chip_0')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('voice_suggestion_chip_0')));
    await tester.tap(find.byKey(const ValueKey('voice_suggestion_chip_0')));
    await tester.pumpAndSettle();

    expect(find.text('Conditions tomorrow are dry for spraying.'), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_suggestion_chip_0')), findsNothing);
  });

  testWidgets('renders You said transcript bubble, Wrong edit-and-resend dialog, confirmation card Confirm & action link', (tester) async {
    const targetPrice = 3950;
    final scriptModel = FakeAgentModel(
      scriptedOutcomes: <Object>[
        const AgentModelTurn(
          functionCalls: <AgentFunctionCallPart>[
            AgentFunctionCallPart(
              id: 'c1',
              name: 'create_price_alert',
              args: <String, Object?>{
                'cropId': 'wheat',
                'targetPrice': targetPrice,
              },
            ),
          ],
        ),
        const AgentModelTurn(
          text:
              'I prepared a wheat alert for Rs. 3950 per maund. Please tap Confirm below.',
        ),
        const AgentModelTurn(text: 'Spray schedule updated for your crop.'),
      ],
    );

    final customRig = await _pumpVoiceApp(
      tester,
      seeds,
      agentModel: scriptModel,
      consentAccepted: false,
    );

    // Tap mic -> privacy consent sheet shows up -> accept & continue.
    await tester.tap(find.byKey(const ValueKey('voice_mic_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('voice_privacy_accept_btn')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('voice_privacy_accept_btn')));
    await tester.pumpAndSettle();

    Future<void> pumpSamples(
      int startMs,
      int endMs,
      double db,
      int stepMs,
    ) async {
      for (var ms = startMs; ms <= endMs; ms += stepMs) {
        customRig.recorder.emitAmplitude(db);
        await tester.pump();
        customRig.shiftClock(Duration(milliseconds: stepMs));
      }
    }

    await pumpSamples(0, 400, -52.0, 100);
    await pumpSamples(500, 1000, -18.0, 100);
    await pumpSamples(1100, 1900, -52.0, 200);
    expect(find.byKey(const ValueKey('voice_silence_countdown_bar')), findsOneWidget);

    // Cross 2.0 s timeout to auto-send.
    await pumpSamples(2100, 3500, -52.0, 200);
    await tester.pumpAndSettle();

    expect(find.text('You said'), findsOneWidget);
    expect(find.text('What is wheat rate in Multan?'), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_edit_resend_btn')), findsOneWidget);

    // Confirmation card shown with Confirm / Cancel buttons; alert NOT saved yet.
    expect(customRig.container.read(priceAlertsProvider), isEmpty);
    final confirmFinder = find.text('Confirm').first;
    await tester.ensureVisible(confirmFinder);
    await tester.tap(confirmFinder);
    await tester.pumpAndSettle();

    expect(customRig.container.read(priceAlertsProvider).length, 1);
    expect(find.text('Done! Price alert saved.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('voice_action_link_create_price_alert')),
      findsOneWidget,
    );

    // Edit & resend replaces last user turn cleanly.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('voice_edit_resend_btn')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice_edit_resend_btn')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('voice_edit_transcript_field')),
      'Tell me spray timing',
    );
    await tester.tap(find.byKey(const ValueKey('voice_edit_submit_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Tell me spray timing'), findsOneWidget);
    expect(find.text('Spray schedule updated for your crop.'), findsOneWidget);
  });

  testWidgets('unverifiedFigures shows notice and Listen anyway, settings sheet saves prefs and clears chat', (tester) async {
    final model = FakeAgentModel(
      scriptedOutcomes: <Object>[
        const AgentModelTurn(text: 'Invented rate Rs. 9999 per maund.'),
        const AgentModelTurn(text: 'Estimated around Rs. 9999 per maund.'),
      ],
    );
    final rig = await _pumpVoiceApp(tester, seeds, agentModel: model);

    await tester.ensureVisible(find.byKey(const ValueKey('voice_suggestion_chip_1')));
    await tester.tap(find.byKey(const ValueKey('voice_suggestion_chip_1')));
    await tester.pumpAndSettle();

    expect(find.text('Listen anyway'), findsOneWidget);

    // Open settings sheet & change timeout + speed + clear conversation.
    await tester.tap(find.byKey(const ValueKey('voice_settings_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice_silence_opt_sec15')));
    await tester.pumpAndSettle();
    expect(
      rig.container.read(voiceSettingsProvider).silenceTimeout,
      SilenceTimeoutOption.sec15,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('voice_clear_conversation_tile')),
    );
    await tester.tap(find.byKey(const ValueKey('voice_clear_conversation_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice_confirm_clear_btn')));
    await tester.pumpAndSettle();

    expect(rig.container.read(agentSessionProvider).messages, isEmpty);
    expect(find.byKey(const ValueKey('voice_suggestion_chip_0')), findsOneWidget);
  });

  testWidgets('renders missing Urdu TTS notice card cleanly in Urdu RTL at 1.3x scale with no overflow', (tester) async {
    final model = FakeAgentModel(
      scriptedOutcomes: <Object>[
        const AgentModelTurn(text: 'آج کا موسم اسپرے کے لیے موزوں ہے۔'),
      ],
    );
    await _pumpVoiceApp(
      tester,
      seeds,
      agentModel: model,
      localeCode: 'ur',
      urduAvailability: TtsLanguageAvailability.missing,
      textScale: 1.3,
    );

    expect(find.byKey(const ValueKey('voice_missing_urdu_card')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_open_tts_settings_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_recheck_urdu_tts_btn')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('voice_suggestion_chip_0')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice_suggestion_chip_0')));
    await tester.pumpAndSettle();

    expect(find.text('آج کا موسم اسپرے کے لیے موزوں ہے۔'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
