import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/agent/domain/agent_events.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/agent/presentation/agent_session_provider.dart';
import 'package:fasalguard/features/agent/presentation/debug_agent_console_screen.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:fasalguard/shared/widgets/shared_widgets.dart';

import 'fake_agent_model.dart';

class _DiskAssetLoader implements AssetJsonLoader {
  const _DiskAssetLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async =>
      assets[assetPath]!;
}

class _InstantWeatherRepo implements WeatherRepository {
  const _InstantWeatherRepo(this.forecast);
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

WeatherForecast _buildSampleForecast() {
  final day0 = DateTime.utc(2026, 12, 17);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];
  for (var d = 0; d < 7; d++) {
    final dayKey = day0.add(Duration(days: d));
    final startUtc = dayKey.subtract(KarachiTime.karachiOffset);
    daily.add(
      DailyForecast(
        date: startUtc,
        weatherCode: 0,
        tempMaxC: 26,
        tempMinC: 14,
        precipitationProbabilityMax: 10,
        precipitationSumMm: 0,
        windSpeedMaxKmh: 8,
        sunrise: startUtc.add(const Duration(hours: 6)),
        sunset: startUtc.add(const Duration(hours: 17)),
      ),
    );
    for (var h = 0; h < 24; h++) {
      hourly.add(
        HourlyPoint(
          time: startUtc.add(Duration(hours: h)),
          temperatureC: 24,
          precipitationProbability: 5,
          precipitationMm: 0,
          windSpeedKmh: 8,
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
      time: day0.subtract(KarachiTime.karachiOffset).add(const Duration(hours: 9)),
      temperatureC: 24,
      relativeHumidity: 45,
      weatherCode: 0,
      windSpeedKmh: 8,
      precipitationMm: 0,
    ),
    hourly: List<HourlyPoint>.unmodifiable(hourly),
    daily: List<DailyForecast>.unmodifiable(daily),
    fetchedAt: DateTime.utc(2026, 12, 17, 4),
    isFromCache: false,
  );
}

void main() {
  late Map<String, Map<String, dynamic>> seeds;

  setUpAll(() {
    seeds = _loadSeeds();
  });

  group('AgentActivityTimeline widget', () {
    final sampleSteps = <AgentStep>[
      AgentStep(
        id: 's1',
        toolName: 'get_weather_forecast',
        status: AgentStepStatus.running,
        startedAt: DateTime.utc(2026, 12, 17, 5, 10),
      ),
      AgentStep(
        id: 's2',
        toolName: 'schedule_spray',
        params: const {'cropId': 'wheat', 'date': '2026-12-18'},
        status: AgentStepStatus.done,
        sideEffect: true,
        startedAt: DateTime.utc(2026, 12, 17, 5, 10),
        finishedAt: DateTime.utc(2026, 12, 17, 5, 11),
        elapsedMs: 120,
      ),
      AgentStep(
        id: 's3',
        toolName: 'get_mandi_price',
        params: const {'cropId': 'cotton', 'cityId': 'multan'},
        status: AgentStepStatus.failed,
        startedAt: DateTime.utc(2026, 12, 17, 5, 12),
        finishedAt: DateTime.utc(2026, 12, 17, 5, 12),
        errorCode: 'dataUnavailable',
      ),
    ];

    for (final lang in AppLanguage.values) {
      testWidgets(
        'renders cleanly without overflow in ${lang.storageCode} at 1.3x text scale',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
              locale: lang.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: MediaQuery(
                data: const MediaQueryData(
                  textScaler: TextScaler.linear(1.3),
                  size: Size(360, 720),
                ),
                child: Directionality(
                  textDirection:
                      lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                  child: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: AgentActivityTimeline(
                        steps: sampleSteps,
                        showDebugDetails: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          expect(find.byIcon(Icons.check_rounded), findsOneWidget);
          expect(find.byIcon(Icons.close_rounded), findsOneWidget);
          // 05:11 UTC -> 10:11 PKT
          expect(find.text('10:11'), findsOneWidget);
        },
      );
    }
  });

  group('DebugAgentConsoleScreen widget flow', () {
    testWidgets(
      'executes sample prompt, shows timeline & answer, toggles raw details, and handles errors',
      (tester) async {
        SharedPreferences.setMockInitialValues(const <String, Object>{
          'preferred_locale': 'en',
        });
        final prefs = await SharedPreferences.getInstance();

        final fakeModel = FakeAgentModel(
          scriptedOutcomes: <Object>[
            const AgentModelTurn(
              functionCalls: <AgentFunctionCallPart>[
                AgentFunctionCallPart(name: 'get_farm_profile', args: {}),
              ],
            ),
            const AgentModelTurn(
              text: 'Your Multan farm covers wheat and cotton crops.',
            ),
            // Second prompt raises offline error cleanly
            const AgentError(type: AgentErrorType.offline),
          ],
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetLoader(seeds)),
            dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
            weatherRepositoryProvider.overrideWithValue(
              _InstantWeatherRepo(_buildSampleForecast()),
            ),
            agentModelProvider.overrideWithValue(fakeModel),
          ],
        );
        addTearDown(container.dispose);

        await container.read(farmProfileProvider.notifier).saveProfile(
              FarmProfile(
                fullName: 'Bilal',
                cityId: 'multan',
                landAcres: 4,
                crops: const ['wheat'],
                createdAt: DateTime.utc(2026, 12, 17),
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, _) {
                final lang = ref.watch(localeControllerProvider);
                return MaterialApp(
                  theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
                  locale: lang.locale,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  home: const MediaQuery(
                    data: MediaQueryData(
                      textScaler: TextScaler.linear(1.3),
                      size: Size(390, 844),
                    ),
                    child: DebugAgentConsoleScreen(),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('agent_sample_chip_0')));
        await tester.pumpAndSettle();

        expect(find.byType(AgentActivityTimeline), findsOneWidget);
        expect(
          find.text('Your Multan farm covers wheat and cotton crops.'),
          findsOneWidget,
        );

        // Toggle raw tool logs and verify tool signature shows
        await tester.tap(find.byKey(const ValueKey('agent_console_raw_toggle')));
        await tester.pumpAndSettle();
        expect(find.textContaining('get_farm_profile('), findsOneWidget);

        // Second prompt hits offline error banner (no raw exception strings)
        final inputFinder = find.byKey(const ValueKey('agent_console_input'));
        await tester.enterText(inputFinder, 'Second prompt offline test');
        await tester.pump();
        expect(
          tester.widget<TextField>(inputFinder).controller?.text,
          'Second prompt offline test',
        );
        final sendFinder = find.byKey(const ValueKey('agent_console_send_btn'));
        await tester.tap(sendFinder);
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(inputFinder).controller?.text,
          isEmpty,
          reason:
              'send_btn rect=${tester.getRect(sendFinder)}, session=${container.read(agentSessionProvider).messages.length}, running=${container.read(agentSessionProvider).isRunning}, error=${container.read(agentSessionProvider).error}',
        );
        expect(
          fakeModel.recordedCalls.length,
          3,
          reason:
              'msgs=${container.read(agentSessionProvider).messages.length}, '
              'running=${container.read(agentSessionProvider).isRunning}, '
              'error=${container.read(agentSessionProvider).error}, '
              'steps=${container.read(agentSessionProvider).activeSteps.length}',
        );
        expect(
          container.read(agentSessionProvider).error?.type,
          AgentErrorType.offline,
        );
        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('agent_console_error_banner')), findsOneWidget);

        // Switch locale live to Urdu and clear session
        await tester.tap(find.byKey(const ValueKey('agent_console_locale_ur')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('agent_console_clear_btn')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
