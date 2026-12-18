import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/crop_doctor/domain/treatment_plan_orchestrator.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import '../agent/fake_agent_model.dart';
import 'fakes/fake_crop_doctor_fakes.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _StubWeatherRepo implements WeatherRepository {
  _StubWeatherRepo({this.forecast, this.error});

  final WeatherForecast? forecast;
  final WeatherUnavailable? error;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    if (error != null) throw error!;
    return forecast!;
  }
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

Future<ProviderContainer> _createOrchestratorContainer(
  Map<String, Map<String, dynamic>> seeds, {
  required AgentModel agentModel,
  WeatherUnavailable? weatherError,
  Directory? tempDir,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    AppStorageKeys.preferredLocale: 'en',
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seeds)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      agentNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 5)),
      schedulerNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 5)),
      cropDoctorNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 5)),
      if (tempDir != null)
        cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
      weatherRepositoryProvider.overrideWithValue(
        _StubWeatherRepo(
          forecast: weatherError == null ? buildTestMultanForecast() : null,
          error: weatherError,
        ),
      ),
      agentModelProvider.overrideWithValue(agentModel),
    ],
  );

  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Tariq Mahmood',
          cityId: 'multan',
          landAcres: 4.0,
          crops: const <String>['wheat', 'cotton'],
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
  return container;
}

void main() {
  late Map<String, Map<String, dynamic>> seeds;

  setUpAll(() {
    seeds = _loadSeeds();
  });

  group('TreatmentPlanOrchestrator', () {
    test('runs corrective round if cart addition was skipped and stays idempotent on re-run', () async {
      final treatment = await LocalAssetJsonLoaderHelper.firstProductIdFor(seeds, 'wheat_leaf_rust');

      final fakeAgent = FakeAgentModel(
        scriptedOutcomes: <Object>[
          // Round 1 skips add_to_cart intentionally after calling get_treatment + schedule_spray
          const AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(
                name: 'get_treatment',
                args: <String, Object?>{'diseaseId': 'wheat_leaf_rust'},
              ),
              AgentFunctionCallPart(
                name: 'schedule_spray',
                args: <String, Object?>{
                  'cropId': 'wheat',
                  'diseaseId': 'wheat_leaf_rust',
                  'reason': 'Wheat leaf rust treatment',
                },
              ),
            ],
          ),
          const AgentModelTurn(
            text: 'Scheduled spray for wheat leaf rust.',
          ),
          // Corrective round completes missing cart item
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(
                name: 'add_to_cart',
                args: <String, Object?>{
                  'productId': treatment,
                  'quantity': 1,
                  'diseaseId': 'wheat_leaf_rust',
                  'reason': 'Recommended fungicide',
                },
              ),
            ],
          ),
          const AgentModelTurn(
            text: 'Scheduled safe spray and added recommended medicine to your cart for review.',
          ),
          // Re-run attempt tries calling schedule_spray & add_to_cart again
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              const AgentFunctionCallPart(
                name: 'schedule_spray',
                args: <String, Object?>{
                  'cropId': 'wheat',
                  'diseaseId': 'wheat_leaf_rust',
                  'reason': 'Duplicate check',
                },
              ),
              AgentFunctionCallPart(
                name: 'add_to_cart',
                args: <String, Object?>{
                  'productId': treatment,
                  'quantity': 1,
                  'diseaseId': 'wheat_leaf_rust',
                  'reason': 'Duplicate check',
                },
              ),
            ],
          ),
          const AgentModelTurn(
            text: 'Plan already complete without duplicating items.',
          ),
        ],
      );

      final container = await _createOrchestratorContainer(
        seeds,
        agentModel: fakeAgent,
      );
      addTearDown(container.dispose);

      final initialScan = ScanRecord(
        id: 'scan_chem_1',
        cropId: 'wheat',
        outcome: DiagnosisOutcome.diseased,
        diseaseId: 'wheat_leaf_rust',
        label: 'wheat_leaf_rust',
        confidence: 0.9,
        severity: DiagnosisSeverity.high,
        createdAt: DateTime.utc(2026, 12, 17, 5),
        photoPath: '',
        planStatus: PlanStatus.partial,
      );

      final orchestrator = container.read(treatmentPlanOrchestratorProvider);
      final events1 = await orchestrator
          .runPlanForScan(scan: initialScan, localeCode: 'en')
          .toList();

      final completed1 = events1.whereType<PlanCompleted>().single;
      expect(completed1.verification.isComplete, isTrue);
      expect(completed1.scan.planStatus, PlanStatus.complete);
      expect(completed1.scan.sprayTaskId, isNotNull);
      expect(completed1.scan.cartProductIds, contains(treatment));
      expect(container.read(sprayTasksProvider).length, 1);
      expect(container.read(cartProvider).single.quantity, 1);
      expect(container.read(cartProvider).single.source, CartItemSource.agent);

      // Re-run must be strictly idempotent (zero duplicate tasks or cart qty bump).
      final events2 = await orchestrator
          .runPlanForScan(scan: completed1.scan, localeCode: 'en')
          .toList();
      final completed2 = events2.whereType<PlanCompleted>().single;
      expect(completed2.verification.isComplete, isTrue);
      expect(container.read(sprayTasksProvider).length, 1);
      expect(container.read(cartProvider).single.quantity, 1);
    });

    test('flags partial plan cleanly and supports user fallback actions marked doneByUser', () async {
      final fakeAgent = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          // Model only calls get_treatment, ignoring spray & cart in both rounds
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(
                name: 'get_treatment',
                args: <String, Object?>{'diseaseId': 'wheat_leaf_rust'},
              ),
            ],
          ),
          AgentModelTurn(text: 'Treatment lookup complete.'),
          AgentModelTurn(text: 'Still unable to schedule or add item.'),
        ],
      );

      final container = await _createOrchestratorContainer(
        seeds,
        agentModel: fakeAgent,
      );
      addTearDown(container.dispose);

      final scan = ScanRecord(
        id: 'scan_partial_1',
        cropId: 'wheat',
        outcome: DiagnosisOutcome.diseased,
        diseaseId: 'wheat_leaf_rust',
        label: 'wheat_leaf_rust',
        confidence: 0.85,
        severity: DiagnosisSeverity.medium,
        createdAt: DateTime.utc(2026, 12, 17, 5),
        photoPath: '',
        planStatus: PlanStatus.partial,
      );

      final orchestrator = container.read(treatmentPlanOrchestratorProvider);
      final events = await orchestrator
          .runPlanForScan(scan: scan, localeCode: 'en')
          .toList();
      final completed = events.whereType<PlanCompleted>().single;
      expect(completed.scan.planStatus, PlanStatus.partial);
      expect(
        completed.scan.missingSteps,
        containsAll(<PlanMissingStep>[
          PlanMissingStep.spraySchedule,
          PlanMissingStep.cartItem,
        ]),
      );

      // Farmer finishes missing steps manually
      final afterSpray = await orchestrator.completeSprayManually(completed.scan);
      expect(afterSpray.missingSteps, equals(<PlanMissingStep>[PlanMissingStep.cartItem]));
      expect(container.read(sprayTasksProvider).single.createdBy, SprayTaskSource.user);
      expect(
        afterSpray.steps.last.doneByUser,
        isTrue,
      );

      final afterCart = await orchestrator.addMedicineManually(afterSpray);
      expect(afterCart.planStatus, PlanStatus.complete);
      expect(afterCart.missingSteps, isEmpty);
      expect(container.read(cartProvider).single.source, CartItemSource.user);
      expect(afterCart.steps.last.doneByUser, isTrue);
    });

    test('non-chemical disease excludes schedule_spray & add_to_cart tools completely', () async {
      final fakeAgent = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(
                name: 'get_treatment',
                args: <String, Object?>{'diseaseId': 'cotton_leaf_curl_virus'},
              ),
            ],
          ),
          AgentModelTurn(
            text: 'No chemical spray cure exists. Remove infected plants and control whitefly vectors.',
          ),
        ],
      );

      final container = await _createOrchestratorContainer(
        seeds,
        agentModel: fakeAgent,
      );
      addTearDown(container.dispose);

      final scan = ScanRecord(
        id: 'scan_virus_1',
        cropId: 'cotton',
        outcome: DiagnosisOutcome.diseased,
        diseaseId: 'cotton_leaf_curl_virus',
        label: 'cotton_leaf_curl_virus',
        confidence: 0.87,
        severity: DiagnosisSeverity.high,
        createdAt: DateTime.utc(2026, 12, 17, 5),
        photoPath: '',
        planStatus: PlanStatus.partial,
      );

      final orchestrator = container.read(treatmentPlanOrchestratorProvider);
      final events = await orchestrator
          .runPlanForScan(scan: scan, localeCode: 'en')
          .toList();
      final completed = events.whereType<PlanCompleted>().single;

      expect(completed.scan.planStatus, PlanStatus.complete);
      expect(completed.scan.sprayTaskId, isNull);
      expect(completed.scan.cartProductIds, isEmpty);
      expect(container.read(sprayTasksProvider), isEmpty);
      expect(container.read(cartProvider), isEmpty);

      final offeredTools = fakeAgent.recordedCalls.first.tools
          .map((t) => t.name)
          .toSet();
      expect(offeredTools.contains('schedule_spray'), isFalse);
      expect(offeredTools.contains('add_to_cart'), isFalse);
    });

    test('weather unavailability marks partial without crashing and keeps treatment step', () async {
      final fakeAgent = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(
                name: 'get_treatment',
                args: <String, Object?>{'diseaseId': 'wheat_leaf_rust'},
              ),
              AgentFunctionCallPart(
                name: 'schedule_spray',
                args: <String, Object?>{
                  'cropId': 'wheat',
                  'diseaseId': 'wheat_leaf_rust',
                  'reason': 'Treat rust',
                },
              ),
            ],
          ),
          AgentModelTurn(
            text: 'Weather forecast unavailable to schedule spray right now.',
          ),
        ],
      );

      final container = await _createOrchestratorContainer(
        seeds,
        agentModel: fakeAgent,
        weatherError: const WeatherUnavailable(WeatherErrorReason.offline),
      );
      addTearDown(container.dispose);

      final scan = ScanRecord(
        id: 'scan_weather_off',
        cropId: 'wheat',
        outcome: DiagnosisOutcome.diseased,
        diseaseId: 'wheat_leaf_rust',
        label: 'wheat_leaf_rust',
        confidence: 0.9,
        severity: DiagnosisSeverity.medium,
        createdAt: DateTime.utc(2026, 12, 17, 5),
        photoPath: '',
        planStatus: PlanStatus.partial,
      );

      final events = await container
          .read(treatmentPlanOrchestratorProvider)
          .runPlanForScan(scan: scan, localeCode: 'en')
          .toList();
      final completed = events.whereType<PlanCompleted>().single;
      expect(completed.weatherUnavailable, isTrue);
      expect(completed.scan.planStatus, PlanStatus.partial);
      expect(
        completed.scan.missingSteps,
        contains(PlanMissingStep.spraySchedule),
      );
    });
  });
}

abstract final class LocalAssetJsonLoaderHelper {
  static Future<String> firstProductIdFor(
    Map<String, Map<String, dynamic>> seeds,
    String diseaseId,
  ) async {
    final list = (seeds['assets/data/treatments.json']!['items'] as List<dynamic>);
    for (final raw in list) {
      final map = raw as Map<String, dynamic>;
      if (map['diseaseId'] == diseaseId) {
        return (map['medicineProductIds'] as List<dynamic>).first as String;
      }
    }
    throw StateError('No treatment found for $diseaseId');
  }
}
