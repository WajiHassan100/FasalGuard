import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/app_version_service.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/core/theme/app_tokens.dart';
import 'package:fasalguard/features/account/presentation/account_screen.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/auth/domain/account_auth.dart';
import 'package:fasalguard/features/auth/domain/auth_session.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/auth/presentation/login_screen.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/cart/presentation/cart_screen.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_screen.dart';
import 'package:fasalguard/features/crop_doctor/presentation/diagnosis_result_screen.dart';
import 'package:fasalguard/features/home/presentation/home_dashboard_screen.dart';
import 'package:fasalguard/features/home/presentation/home_providers.dart';
import 'package:fasalguard/features/mandi/domain/mandi_market.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/mandi/domain/mandi_repository.dart';
import 'package:fasalguard/features/mandi/presentation/mandi_rates_screen.dart';
import 'package:fasalguard/features/mandi/presentation/sell_advisor_screen.dart';
import 'package:fasalguard/features/notifications/domain/notification_permission_state.dart';
import 'package:fasalguard/features/notifications/presentation/notification_center_screen.dart';
import 'package:fasalguard/features/notifications/presentation/notification_service_providers.dart';
import 'package:fasalguard/features/onboarding/presentation/language_screen.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/onboarding/presentation/splash_screen.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/orders/presentation/order_tracking_screen.dart';
import 'package:fasalguard/features/orders/presentation/orders_list_screen.dart';
import 'package:fasalguard/features/orders/presentation/orders_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/about_data_screen.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_setup_screen.dart';
import 'package:fasalguard/features/profile/presentation/profile_screen.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/scheduler/presentation/spray_scheduler_screen.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/store/domain/product_repository.dart';
import 'package:fasalguard/features/store/presentation/product_detail_screen.dart';
import 'package:fasalguard/features/store/presentation/store_screen.dart';
import 'package:fasalguard/features/voice/domain/speech_output.dart';
import 'package:fasalguard/features/voice/domain/voice_settings.dart';
import 'package:fasalguard/features/voice/presentation/voice_assistant_screen.dart';
import 'package:fasalguard/features/voice/presentation/voice_providers.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import '../agent/fake_agent_model.dart';
import '../auth/fakes/fake_auth_repository.dart';
import '../crop_doctor/fakes/fake_crop_doctor_fakes.dart';
import '../notifications/fakes/fake_notification_service.dart';
import '../voice/fake_voice_services.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async =>
      assets[assetPath]!;
}

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _FixedProfileNotifier extends FarmProfileNotifier {
  _FixedProfileNotifier(this.fixedProfile);
  final FarmProfile fixedProfile;

  @override
  FarmProfile? build() => fixedProfile;
}

class _FixedOrderTickerNotifier extends OrderTickerNotifier {
  _FixedOrderTickerNotifier(this.fixedNow);
  final DateTime fixedNow;

  @override
  DateTime build() => fixedNow;
}

class _FixedOrdersNotifier extends OrdersNotifier {
  _FixedOrdersNotifier(this.initialOrders);
  final List<Order> initialOrders;

  @override
  List<Order> build() => initialOrders;
}

class _FixedScanRecordsNotifier extends ScanRecordsNotifier {
  _FixedScanRecordsNotifier(this.initialScans);
  final List<ScanRecord> initialScans;

  @override
  Future<List<ScanRecord>> build() async => initialScans;
}

class _StubWeatherRepo implements WeatherRepository {
  const _StubWeatherRepo(this.forecast, {this.shouldThrow = false});

  final WeatherForecast? forecast;
  final bool shouldThrow;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    if (shouldThrow || forecast == null) {
      throw const WeatherUnavailable(WeatherErrorReason.offline);
    }
    return forecast!;
  }
}

class _UnavailableMandiRepo implements MandiRepository {
  @override
  Future<MandiRate> getCurrentPrice(
    String cropId,
    String cityId, {
    DateTime? asOf,
  }) async {
    throw DataUnavailable(
      DataUnavailable.noPriceRecordedReason,
      entity: 'mandi',
      id: '${cropId}_$cityId',
    );
  }

  @override
  Future<MandiHistory> getHistory(
    String cropId,
    String cityId, {
    int days = 7,
    DateTime? asOf,
  }) async {
    throw DataUnavailable(
      DataUnavailable.noPriceRecordedReason,
      entity: 'mandi',
      id: '${cropId}_$cityId',
    );
  }

  @override
  Future<List<MandiMarket>> getMarkets() async => const [];

  @override
  Future<List<MandiMarketComparison>> getNearestMarketComparisons(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  }) async =>
      const [];

  @override
  Future<List<NearestMandiMarket>> getNearestMarkets(
    String cityId, {
    int limit = 4,
  }) async =>
      const [];

  @override
  Future<List<MandiMarketRate>> getMarketRates(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  }) async =>
      const [];

  @override
  Future<List<MandiRate>> getRates({
    String? cropId,
    String? cityId,
    DateTime? asOf,
  }) async =>
      const [];
}

class _FailingProductRepo implements ProductRepository {
  @override
  Future<List<Product>> getAll({
    ProductCategory? category,
    String? cropId,
    bool sponsoredOnly = false,
    String? query,
  }) async {
    throw const DataUnavailable('Store unavailable', entity: 'product');
  }

  @override
  Future<Product> getById(String id) async {
    throw DataUnavailable('Missing product $id', entity: 'product', id: id);
  }

  @override
  Future<List<Product>> getRecommendedForDisease(String diseaseId) async =>
      const [];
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
    for (final path in paths)
      path: jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
  };
}

WeatherForecast _buildSweepForecast(DateTime anchorUtc) {
  final day0 = KarachiTime.karachiDay(anchorUtc);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];
  for (var d = 0; d < 7; d++) {
    final dayStart = day0.add(Duration(days: d)).subtract(KarachiTime.karachiOffset);
    daily.add(
      DailyForecast(
        date: dayStart,
        weatherCode: d == 3 ? 61 : 0,
        tempMaxC: 27,
        tempMinC: 14,
        precipitationProbabilityMax: d == 3 ? 75 : 5,
        precipitationSumMm: d == 3 ? 8 : 0,
        windSpeedMaxKmh: 8,
        sunrise: dayStart.add(const Duration(hours: 6)),
        sunset: dayStart.add(const Duration(hours: 17)),
      ),
    );
    for (var h = 0; h < 24; h++) {
      hourly.add(
        HourlyPoint(
          time: dayStart.add(Duration(hours: h)),
          temperatureC: 24,
          precipitationProbability: d == 3 ? 75 : 5,
          precipitationMm: d == 3 ? 2 : 0,
          windSpeedKmh: 7,
          weatherCode: d == 3 ? 61 : 0,
        ),
      );
    }
  }
  return WeatherForecast(
    cityId: 'multan',
    latitude: 30.1575,
    longitude: 71.5249,
    current: CurrentWeather(
      time: anchorUtc,
      temperatureC: 25,
      relativeHumidity: 44,
      weatherCode: 0,
      windSpeedKmh: 7,
      precipitationMm: 0,
    ),
    hourly: hourly,
    daily: daily,
    fetchedAt: anchorUtc,
    isFromCache: false,
  );
}

Set<String> _placeholdersIn(String value) {
  return RegExp(r'\{([a-zA-Z0-9_]+)\}')
      .allMatches(value)
      .map((m) => m.group(1)!)
      .toSet();
}

void _assertNoRawExceptionVisible(WidgetTester tester, String screenName) {
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
      .join('\n');
  expect(texts.trim(), isNotEmpty, reason: '$screenName rendered blank screen');
  const forbidden = <String>[
    'Exception:',
    'StateError:',
    'SocketException',
    'DataUnavailable(',
    'StackTrace',
    '#0 ',
  ];
  for (final token in forbidden) {
    expect(
      texts,
      isNot(contains(token)),
      reason: '$screenName leaked raw exception token "$token"',
    );
  }
}

void main() {
  late Map<String, Map<String, dynamic>> diskAssets;

  setUpAll(() {
    diskAssets = _loadSeeds();
  });

  group('M12 Quality 3.1 — Localization completeness across en, ur & ur_Latn', () {
    test('every ARB key exists in all 3 locales, is non-empty, and preserves placeholders', () {
      final enMap = jsonDecode(
        File('lib/core/l10n/arb/app_en.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final urMap = jsonDecode(
        File('lib/core/l10n/arb/app_ur.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final urLatnMap = jsonDecode(
        File('lib/core/l10n/arb/app_ur_Latn.arb').readAsStringSync(),
      ) as Map<String, dynamic>;

      final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();
      final urKeys = urMap.keys.where((k) => !k.startsWith('@')).toSet();
      final urLatnKeys = urLatnMap.keys.where((k) => !k.startsWith('@')).toSet();

      expect(urKeys.difference(enKeys), isEmpty, reason: 'Extra keys in app_ur.arb');
      expect(enKeys.difference(urKeys), isEmpty, reason: 'Missing keys in app_ur.arb');
      expect(
        urLatnKeys.difference(enKeys),
        isEmpty,
        reason: 'Extra keys in app_ur_Latn.arb',
      );
      expect(
        enKeys.difference(urLatnKeys),
        isEmpty,
        reason: 'Missing keys in app_ur_Latn.arb',
      );

      for (final key in enKeys) {
        final enVal = enMap[key] as String?;
        final urVal = urMap[key] as String?;
        final latnVal = urLatnMap[key] as String?;
        expect(enVal?.trim(), isNotEmpty, reason: 'Empty en value for $key');
        expect(urVal?.trim(), isNotEmpty, reason: 'Empty ur value for $key');
        expect(latnVal?.trim(), isNotEmpty, reason: 'Empty ur_Latn value for $key');

        final expectedPlaceholders = _placeholdersIn(enVal!);
        expect(
          _placeholdersIn(urVal!),
          expectedPlaceholders,
          reason: 'Placeholder mismatch in ur for $key',
        );
        expect(
          _placeholdersIn(latnVal!),
          expectedPlaceholders,
          reason: 'Placeholder mismatch in ur_Latn for $key',
        );
      }
    });
  });

  group('M12 Quality 3.2 — Multi-screen layout sweep in en, ur (RTL) & ur_Latn at 1.3x text scale', () {
    testWidgets('all main screens render cleanly at 360x800 and 1.3x text scale with zero overflows', (
      tester,
    ) async {
      final errors = <(String, FlutterErrorDetails)>[];
      var currentTag = 'setup';
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add((currentTag, details));
        oldHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final now = DateTime.utc(2026, 12, 18, 9);
      final forecast = _buildSweepForecast(now);
      final profile = FarmProfile(
        fullName: 'Tariq Mahmood',
        cityId: 'multan',
        landAcres: 4.5,
        crops: const ['wheat', 'cotton'],
        createdAt: now,
      );
      final sampleScan = ScanRecord(
        id: 'scan_sweep_1',
        cropId: 'wheat',
        diseaseId: 'wheat_leaf_rust',
        outcome: DiagnosisOutcome.diseased,
        label: 'wheat_leaf_rust',
        confidence: 0.88,
        severity: DiagnosisSeverity.medium,
        createdAt: now,
        photoPath: '',
        planStatus: PlanStatus.complete,
        agentSummaryText:
            'Rust spots spotted. Spray planned on safe morning window.',
        cartProductIds: const ['prod_propiconazole_25ec'],
      );
      final sampleOrder = Order(
        id: 'FG-SWEEP1',
        placedAt: now,
        items: const [
          OrderLineSnapshot(
            productId: 'prod_propiconazole_25ec',
            names: LocalizedText(
              en: 'Propiconazole 25% EC Fungicide',
              ur: 'پروپیکونازول 25% پھپھوندی کش دوا',
              urLatn: 'Propiconazole 25% Phaphoondi Dawa',
            ),
            unitPricePkr: 1450,
            quantity: 1,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 1450,
        deliveryFee: 150,
        total: 1600,
        paymentMethod: PaymentMethod.cashOnDelivery,
        deliveryAddress: 'Chak 45, Multan Road',
        city: 'multan',
        contactPhoneMasked: '+923***4567',
        isDemo: true,
      );

      final tempDir = Directory.systemTemp.createTempSync('fg_m12_sweep_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      for (final lang in AppLanguage.values) {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppStorageKeys.preferredLocale: lang.storageCode,
          AppStorageKeys.languageChosen: true,
          VoiceSettingsStore.keyVoiceConsent: true,
          AppStorageKeys.authSession: jsonEncode(
            AuthSession(
              phoneE164: '+923001234567',
              loggedIn: true,
              loggedInAt: now,
            ).toJson(),
          ),
        });
        final prefs = await SharedPreferences.getInstance();
        final fakeAuth = FakeAuthRepository(
          preferences: prefs,
          initialAccount: const AuthAccountState.anonymous(uid: 'sweep_uid'),
        );
        final fakeNotifs = FakeNotificationService(
          initialPermission: NotificationPermissionState.granted,
        );
        final recorder = FakeVoiceRecorder();
        final transcriber = FakeSpeechTranscriber();
        final speechOutput = FakeSpeechOutput(
          initialUrduAvailability: TtsLanguageAvailability.available,
        );

        final screenEntries = <(String, Widget)>[
          ('LanguageScreen', const LanguageScreen()),
          ('LoginScreen', const LoginScreen()),
          ('FarmProfileSetupScreen', const FarmProfileSetupScreen()),
          ('SplashScreen', const SplashScreen()),
          ('HomeDashboardScreen', const HomeDashboardScreen()),
          ('CropDoctorScreen', const CropDoctorScreen()),
          (
            'DiagnosisResultScreen',
            const DiagnosisResultScreen(scanId: 'scan_sweep_1'),
          ),
          ('MandiRatesScreen', const MandiRatesScreen()),
          ('SellAdvisorScreen', const SellAdvisorScreen()),
          ('StoreScreen', const StoreScreen()),
          (
            'ProductDetailScreen',
            const ProductDetailScreen(productId: 'prod_propiconazole_25ec'),
          ),
          ('CartScreen', const CartScreen()),
          ('OrdersListScreen', const OrdersListScreen()),
          ('OrderTrackingScreen', const OrderTrackingScreen(orderId: 'FG-SWEEP1')),
          ('SpraySchedulerScreen', const SpraySchedulerScreen()),
          ('VoiceAssistantScreen', const VoiceAssistantScreen()),
          ('NotificationCenterScreen', const NotificationCenterScreen()),
          ('ProfileScreen', const ProfileScreen()),
          ('AccountScreen', const AccountScreen()),
          ('AboutDataScreen', const AboutDataScreen()),
        ];

        for (final (screenName, widget) in screenEntries) {
          currentTag = '${lang.storageCode}/$screenName';
          final router = GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => widget,
              ),
              GoRoute(
                path: AppRoutes.home,
                name: 'home_alias',
                builder: (_, _) => const SizedBox.shrink(),
              ),
            ],
          );
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              firebaseFirestoreProvider.overrideWithValue(null),
              authRepositoryProvider.overrideWithValue(fakeAuth),
              currentUidProvider.overrideWithValue('sweep_uid'),
              firebaseStartupStatusProvider.overrideWithValue(
                const FirebaseStartupStatus(
                  isInitialized: true,
                  isAnonymousSignedIn: true,
                  uid: 'sweep_uid',
                ),
              ),
              splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
              farmProfileProvider.overrideWith(() => _FixedProfileNotifier(profile)),
              assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
              dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
              weatherRepositoryProvider.overrideWithValue(_StubWeatherRepo(forecast)),
              cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
              cropDoctorNowProvider.overrideWithValue(() => now),
              diagnosisModelProvider.overrideWithValue(FakeDiagnosisModel()),
              scanRecordsProvider.overrideWith(
                () => _FixedScanRecordsNotifier([sampleScan]),
              ),
              ordersProvider.overrideWith(() => _FixedOrdersNotifier([sampleOrder])),
              orderTickerProvider.overrideWith(() => _FixedOrderTickerNotifier(now)),
              notificationServiceProvider.overrideWithValue(fakeNotifs),
              notificationNowProvider.overrideWithValue(() => now),
              schedulerNowProvider.overrideWithValue(() => now),
              agentNowProvider.overrideWithValue(() => now),
              voiceNowProvider.overrideWithValue(() => now),
              agentModelProvider.overrideWithValue(FakeAgentModel()),
              voiceRecorderProvider.overrideWithValue(recorder),
              speechTranscriberProvider.overrideWithValue(transcriber),
              speechOutputProvider.overrideWithValue(speechOutput),
              appVersionProvider.overrideWith(
                (_) async => AppVersionInfo.fallback,
              ),
            ],
          );

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp.router(
                routerConfig: router,
                theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: lang.locale,
                builder: (_, child) => Directionality(
                  textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                  child: child!,
                ),
              ),
            ),
          );

          if (screenName == 'SplashScreen') {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 1300));
          } else {
            await tester.pumpAndSettle();
          }

          expect(
            Directionality.of(tester.element(find.byWidget(widget))),
            lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
            reason: '$screenName wrong TextDirection for ${lang.storageCode}',
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          router.dispose();
          container.dispose();
        }
        fakeAuth.dispose();
      }

      final overflowErrors = errors
          .where((e) => e.$2.exceptionAsString().contains('RenderFlex overflowed'))
          .toList();
      expect(
        overflowErrors,
        isEmpty,
        reason:
            'RenderFlex overflows detected: '
            '${overflowErrors.map((e) => '[${e.$1}] ${e.$2.exceptionAsString()}').join('\n')}',
      );
      expect(
        errors,
        isEmpty,
        reason: 'Errors: ${errors.map((e) => '[${e.$1}] ${e.$2.exceptionAsString()}').join('\n')}',
      );
    });
  });

  group('M12 Quality 3.3 — Empty / Error / Offline states show calm messages without raw dumps', () {
    testWidgets('async screens degrade cleanly when offline, empty, or failing', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 18, 9);
      final profile = FarmProfile(
        fullName: 'Tariq',
        cityId: 'multan',
        landAcres: 3,
        crops: const ['wheat'],
        createdAt: now,
      );
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'en',
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'err_uid'),
      );
      addTearDown(fakeAuth.dispose);

      final errorScreens = <(String, Widget)>[
        ('HomeDashboardScreen', const HomeDashboardScreen()),
        ('MandiRatesScreen', const MandiRatesScreen()),
        ('SellAdvisorScreen', const SellAdvisorScreen()),
        ('SpraySchedulerScreen', const SpraySchedulerScreen()),
        ('StoreScreen', const StoreScreen()),
        ('NotificationCenterScreen', const NotificationCenterScreen()),
        ('AboutDataScreen', const AboutDataScreen()),
        ('AccountScreen', const AccountScreen()),
      ];

      for (final (name, widget) in errorScreens) {
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(firestore),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            currentUidProvider.overrideWithValue('err_uid'),
            farmProfileProvider.overrideWith(() => _FixedProfileNotifier(profile)),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
            weatherRepositoryProvider.overrideWithValue(
              const _StubWeatherRepo(null, shouldThrow: true),
            ),
            mandiRepositoryProvider.overrideWithValue(_UnavailableMandiRepo()),
            productRepositoryProvider.overrideWithValue(_FailingProductRepo()),
            scanRecordsProvider.overrideWith(() => _FixedScanRecordsNotifier(const [])),
            ordersProvider.overrideWith(() => _FixedOrdersNotifier(const [])),
            notificationServiceProvider.overrideWithValue(FakeNotificationService()),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: AppLanguage.english.locale,
              home: widget,
            ),
          ),
        );
        await tester.pumpAndSettle();

        _assertNoRawExceptionVisible(tester, name);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
      }
    });
  });

  group('UI Upgrade Phase 1 — Redesigned Home + Pill Nav at 360x640 & 1.3x scale', () {
    testWidgets('Home and pill bottom nav render across en, ur RTL & ur_Latn with >= 48dp touch targets and zero overflow', (
      tester,
    ) async {
      final errors = <(String, FlutterErrorDetails)>[];
      var currentTag = 'setup';
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add((currentTag, details));
        oldHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldHandler);

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final now = DateTime.utc(2026, 12, 18, 4);
      final forecast = _buildSweepForecast(now);
      final profile = FarmProfile(
        fullName: 'Tariq Mahmood',
        cityId: 'multan',
        landAcres: 4.5,
        crops: const ['wheat', 'cotton', 'rice'],
        createdAt: now,
      );

      for (final lang in AppLanguage.values) {
        currentTag = '${lang.storageCode}/HomeShell360x640';
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppStorageKeys.preferredLocale: lang.storageCode,
          AppStorageKeys.languageChosen: true,
          AppStorageKeys.authSession: jsonEncode(
            AuthSession(
              phoneE164: '+923001234567',
              loggedIn: true,
              loggedInAt: now,
            ).toJson(),
          ),
        });
        final prefs = await SharedPreferences.getInstance();
        final fakeAuth = FakeAuthRepository(
          preferences: prefs,
          initialAccount: const AuthAccountState.anonymous(uid: 'home_sweep_uid'),
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(null),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            currentUidProvider.overrideWithValue('home_sweep_uid'),
            firebaseStartupStatusProvider.overrideWithValue(
              const FirebaseStartupStatus(
                isInitialized: true,
                isAnonymousSignedIn: true,
                uid: 'home_sweep_uid',
              ),
            ),
            splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
            farmProfileProvider.overrideWith(() => _FixedProfileNotifier(profile)),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
            weatherRepositoryProvider.overrideWithValue(_StubWeatherRepo(forecast)),
            homeNowProvider.overrideWithValue(() => now),
            notificationServiceProvider.overrideWithValue(FakeNotificationService()),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const FasalGuardApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeDashboardScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(HomeDashboardScreen))),
          lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
        );

        for (final key in const [
          ValueKey('home_notification_bell'),
          ValueKey('home_account_avatar_button'),
          ValueKey('home_avatar_anonymous_dot'),
          ValueKey('shell_voice_mic_fab'),
          ValueKey('home_todays_focus_card'),
          ValueKey('home_todays_focus_cta'),
          ValueKey('quick_scan_leaf'),
          ValueKey('quick_voice_assistant'),
          ValueKey('quick_mandi_rates'),
          ValueKey('quick_spray_schedule'),
          ValueKey('quick_store'),
        ]) {
          final size = tester.getSize(find.byKey(key));
          final minBound =
              key == const ValueKey('home_avatar_anonymous_dot') ? 8.0 : AppTokens.touchTargetMin;
          expect(
            size.height,
            greaterThanOrEqualTo(minBound),
            reason: '$key height ${size.height} < $minBound in ${lang.storageCode}',
          );
          expect(
            size.width,
            greaterThanOrEqualTo(minBound),
            reason: '$key width ${size.width} < $minBound in ${lang.storageCode}',
          );
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
        fakeAuth.dispose();
      }

      expect(
        errors,
        isEmpty,
        reason: 'Errors at 360x640 1.3x: ${errors.map((e) => '[${e.$1}] ${e.$2.exceptionAsString()}').join('\n')}',
      );
    });
  });
}
