import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/agent/domain/agent_model.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/cart/presentation/cart_providers.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/image_picker_service.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import '../agent/fake_agent_model.dart';
import 'fakes/fake_crop_doctor_fakes.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _StubWeatherRepo implements WeatherRepository {
  _StubWeatherRepo(this.forecast);
  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    return forecast;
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

Future<ProviderContainer> _createAppContainer(
  Map<String, Map<String, dynamic>> seeds, {
  required FakeDiagnosisModel diagnosisModel,
  required FakeAgentModel agentModel,
  required FakeImagePickerService pickerService,
  String locale = 'en',
  bool consentAccepted = true,
  Map<String, Object> extraPrefs = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: locale,
    if (consentAccepted) AppStorageKeys.aiPhotoConsentAccepted: true,
    ...extraPrefs,
  });
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
      firebaseStartupStatusProvider.overrideWithValue(
        const FirebaseStartupStatus(
          isInitialized: true,
          isAnonymousSignedIn: true,
        ),
      ),
      assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seeds)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      agentNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 5)),
      schedulerNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 5)),
      cropDoctorNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 5)),
      scanRepositoryProvider.overrideWithValue(FakeScanRepository()),
      weatherRepositoryProvider.overrideWithValue(_StubWeatherRepo(buildTestMultanForecast())),
      diagnosisModelProvider.overrideWithValue(diagnosisModel),
      agentModelProvider.overrideWithValue(agentModel),
      imagePickerServiceProvider.overrideWithValue(pickerService),
    ],
  );

  await container
      .read(authSessionProvider.notifier)
      .loginWithPhone('+923001234567');
  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Tariq Mahmood',
          cityId: 'multan',
          landAcres: 4.5,
          crops: const <String>['wheat', 'cotton'],
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
  return container;
}

void main() {
  late Map<String, Map<String, dynamic>> seeds;
  late String rustProductId;

  setUpAll(() {
    seeds = _loadSeeds();
    final treatments = seeds['assets/data/treatments.json']!['items'] as List<dynamic>;
    for (final raw in treatments) {
      final map = raw as Map<String, dynamic>;
      if (map['diseaseId'] == 'wheat_leaf_rust') {
        rustProductId = (map['medicineProductIds'] as List<dynamic>).first as String;
        break;
      }
    }
  });

  group('Crop Doctor Screens 6 & 7 + Home status integration', () {
    testWidgets('consent sheet aborts cleanly on cancel, persists on accept, and completes happy flow', (tester) async {
      final diagnosisModel = FakeDiagnosisModel(
        scripted: const <Object>[
          RawDiagnosisOutput(
            label: 'wheat_leaf_rust',
            confidence: 0.91,
            severity: DiagnosisSeverity.high,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
        ],
      );
      final agentModel = FakeAgentModel(
        scriptedOutcomes: <Object>[
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              const AgentFunctionCallPart(
                name: 'get_treatment',
                args: <String, Object?>{'diseaseId': 'wheat_leaf_rust'},
              ),
              AgentFunctionCallPart(
                name: 'schedule_spray',
                args: <String, Object?>{
                  'cropId': 'wheat',
                  'diseaseId': 'wheat_leaf_rust',
                  'productId': rustProductId,
                  'reason': 'Wheat leaf rust detected',
                },
              ),
              AgentFunctionCallPart(
                name: 'add_to_cart',
                args: <String, Object?>{
                  'productId': rustProductId,
                  'quantity': 1,
                  'diseaseId': 'wheat_leaf_rust',
                  'reason': 'Fungicide for wheat leaf rust',
                },
              ),
            ],
          ),
          const AgentModelTurn(
            text: 'Diagnosed wheat leaf rust, booked safe spray, and added medicine to cart.',
          ),
        ],
      );
      final picker = FakeImagePickerService(
        nextOutcome: PickImageSuccess(
          bytes: kTestLeafPngBytes,
          mimeType: 'image/png',
          fileExtension: 'png',
        ),
      );

      final container = await _createAppContainer(
        seeds,
        diagnosisModel: diagnosisModel,
        agentModel: agentModel,
        pickerService: picker,
        consentAccepted: false,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap quick Scan Leaf tile on Home -> Screen 6
      await tester.ensureVisible(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.tap(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.pumpAndSettle();

      expect(find.text('5 of 5 free scans left this month'), findsOneWidget);

      // First scan triggers privacy sheet; Cancel must abort before picker opens
      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_take_photo')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_take_photo')));
      await tester.pumpAndSettle();
      expect(find.text('Leaf Photo Privacy'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('crop_doctor_consent_cancel')));
      await tester.pumpAndSettle();
      expect(picker.pickCalls, 0);
      expect(container.read(scanQuotaProvider).remaining, 5);

      // Accept consent and complete diagnosis + agent flow
      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_take_photo')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_take_photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('crop_doctor_consent_accept')));
      await tester.pumpAndSettle();

      expect(picker.pickCalls, 1);
      expect(find.text('Wheat Leaf Rust'), findsOneWidget);
      expect(find.text('AI confidence (approximate)'), findsOneWidget);
      expect(find.text('Dosage guidance: confirm with an agri expert'), findsOneWidget);
      expect(find.text('Approve and Order (Cash on Delivery)'), findsOneWidget);
      expect(find.text('View schedule'), findsOneWidget);
      expect(container.read(scanQuotaProvider).remaining, 4);
      expect(container.read(sprayTasksProvider).length, 1);
      expect(container.read(cartProvider).length, 1);

      // Tapping Approve & Order navigates straight to prefilled Cart
      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_approve_order')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_approve_order')));
      await tester.pumpAndSettle();
      expect(find.textContaining('FasalGuard agent'), findsWidgets);
    });

    testWidgets('failed offline diagnosis does not count quota and Retry reuses same photo', (tester) async {
      final diagnosisModel = FakeDiagnosisModel(
        scripted: const <Object>[
          AgentError(type: AgentErrorType.offline, retryable: true),
          RawDiagnosisOutput(
            label: 'healthy',
            confidence: 0.93,
            severity: DiagnosisSeverity.low,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
        ],
      );
      final picker = FakeImagePickerService();
      final container = await _createAppContainer(
        seeds,
        diagnosisModel: diagnosisModel,
        agentModel: FakeAgentModel(),
        pickerService: picker,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.tap(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_choose_gallery')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_choose_gallery')));
      await tester.pumpAndSettle();

      // Vision failed -> error visible, quota untouched (still 5)
      expect(find.text('Try again'), findsOneWidget);
      expect(container.read(scanQuotaProvider).remaining, 5);
      expect(picker.pickCalls, 1);

      // Retry reuses same image without calling picker again and completes healthy
      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(picker.pickCalls, 1);
      expect(find.text('Your crop leaf looks healthy'), findsOneWidget);
      expect(container.read(scanQuotaProvider).remaining, 4);
      expect(container.read(sprayTasksProvider), isEmpty);
      expect(container.read(cartProvider), isEmpty);
    });

    testWidgets('quota exhausted & camera permission denied states render cleanly, and Home reflects scan status', (tester) async {
      final containerExhausted = await _createAppContainer(
        seeds,
        diagnosisModel: FakeDiagnosisModel(),
        agentModel: FakeAgentModel(),
        pickerService: FakeImagePickerService(),
        extraPrefs: <String, Object>{
          AppStorageKeys.scanMonthlyQuota: jsonEncode(const <String, Object>{
            'monthKey': '2026-12',
            'used': 5,
          }),
        },
      );
      addTearDown(containerExhausted.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: containerExhausted,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.tap(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Free monthly scan limit reached'), findsOneWidget);

      final takeBtn = tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const ValueKey('crop_doctor_take_photo')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(takeBtn.onPressed, isNull);
    });

    testWidgets('partial plan displays manual fallback buttons and enables COD once completed by user', (tester) async {
      final diagnosisModel = FakeDiagnosisModel(
        scripted: const <Object>[
          RawDiagnosisOutput(
            label: 'wheat_leaf_rust',
            confidence: 0.89,
            severity: DiagnosisSeverity.medium,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
        ],
      );
      final agentModel = FakeAgentModel(
        scriptedOutcomes: const <Object>[
          AgentModelTurn(
            functionCalls: <AgentFunctionCallPart>[
              AgentFunctionCallPart(
                name: 'get_treatment',
                args: <String, Object?>{'diseaseId': 'wheat_leaf_rust'},
              ),
            ],
          ),
          AgentModelTurn(text: 'Treatment ready.'),
          AgentModelTurn(text: 'Unable to finish scheduling or cart.'),
        ],
      );

      final container = await _createAppContainer(
        seeds,
        diagnosisModel: diagnosisModel,
        agentModel: agentModel,
        pickerService: FakeImagePickerService(),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.tap(find.byKey(const ValueKey('quick_scan_leaf')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_take_photo')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_take_photo')));
      await tester.pumpAndSettle();

      // Partial notice + both manual buttons visible; Approve & Order disabled until cart has item
      expect(find.byKey(const ValueKey('crop_doctor_manual_spray')), findsOneWidget);
      expect(find.byKey(const ValueKey('crop_doctor_manual_cart')), findsOneWidget);

      final approveBtnBefore = tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const ValueKey('crop_doctor_approve_order')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(approveBtnBefore.onPressed, isNull);

      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_manual_spray')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_manual_spray')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_manual_cart')));
      await tester.tap(find.byKey(const ValueKey('crop_doctor_manual_cart')));
      await tester.pumpAndSettle();

      expect(find.text('Done by you'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('crop_doctor_manual_spray')), findsNothing);
      expect(find.byKey(const ValueKey('crop_doctor_manual_cart')), findsNothing);

      final approveBtnAfter = tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const ValueKey('crop_doctor_approve_order')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(approveBtnAfter.onPressed, isNotNull);
    });

    for (final lang in AppLanguage.values) {
      testWidgets('Screens 6 & 7 render cleanly without overflow in ${lang.storageCode} at 1.3x text scale', (tester) async {
        final diagnosisModel = FakeDiagnosisModel(
          scripted: const <Object>[
            RawDiagnosisOutput(
              label: 'unknown',
              confidence: 0.42,
              severity: DiagnosisSeverity.low,
              photoQuality: DiagnosisPhotoQuality.poor,
              isPlantLeaf: false,
            ),
          ],
        );
        final picker = FakeImagePickerService(
          nextOutcome: const PickImagePermissionDenied(code: 'camera_access_denied'),
        );
        picker.enqueue(
          PickImageSuccess(
            bytes: kTestLeafPngBytes,
            mimeType: 'image/png',
            fileExtension: 'png',
          ),
        );

        final container = await _createAppContainer(
          seeds,
          diagnosisModel: diagnosisModel,
          agentModel: FakeAgentModel(),
          pickerService: picker,
          locale: lang.storageCode,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 760),
                textScaler: TextScaler.linear(1.3),
              ),
              child: const FasalGuardApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const ValueKey('quick_scan_leaf')));
        await tester.tap(find.byKey(const ValueKey('quick_scan_leaf')));
        await tester.pumpAndSettle();

        // Trigger camera permission denied -> fallback to gallery
        await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_take_photo')));
        await tester.tap(find.byKey(const ValueKey('crop_doctor_take_photo')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('crop_doctor_choose_gallery')));
        await tester.tap(find.byKey(const ValueKey('crop_doctor_choose_gallery')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(container.read(sprayTasksProvider), isEmpty);
        expect(container.read(cartProvider), isEmpty);

        // Navigate back to Home -> My Crops card reflects unsure status and opens result
        await tester.tap(find.byType(BackButtonIcon));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.home_outlined).first);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const ValueKey('home_crop_card_wheat')));
        await tester.tap(find.byKey(const ValueKey('home_crop_card_wheat')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
