import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/catalog_origin_provider.dart';
import 'package:fasalguard/core/data/data_origin.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/admin/presentation/admin_tools_screen.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/crop_doctor/presentation/diagnosis_result_screen.dart';
import 'package:fasalguard/features/diseases/data/disease_firestore_mapper.dart';
import 'package:fasalguard/features/diseases/data/treatment_firestore_mapper.dart';
import 'package:fasalguard/features/diseases/domain/disease.dart';
import 'package:fasalguard/features/diseases/domain/treatment.dart';
import 'package:fasalguard/features/mandi/data/firestore_mandi_repository.dart';
import 'package:fasalguard/features/mandi/data/mandi_price_firestore_mapper.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/mandi/presentation/mandi_rates_screen.dart';
import 'package:fasalguard/features/mandi/presentation/sell_advisor_screen.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/store/data/product_firestore_mapper.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/store/presentation/product_detail_screen.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:fasalguard/shared/widgets/shared_widgets.dart';

import '../agent/fake_agent_model.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _FixedWeatherRepo implements WeatherRepository {
  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    final now = DateTime.utc(2026, 12, 18, 6);
    return WeatherForecast(
      cityId: city.id,
      latitude: city.latitude,
      longitude: city.longitude,
      current: CurrentWeather(
        time: now,
        temperatureC: 25,
        relativeHumidity: 44,
        weatherCode: 0,
        windSpeedKmh: 8,
        precipitationMm: 0,
      ),
      hourly: const [],
      daily: const [],
      fetchedAt: now,
      isFromCache: false,
    );
  }
}

Map<String, Map<String, dynamic>> _loadSeedAssetsFromDisk() {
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

Future<void> _putMandiDoc(
  FakeFirebaseFirestore firestore, {
  required String cropId,
  required String cityId,
  required String date,
  required int pricePkr,
  MandiPriceSource source = MandiPriceSource.adminManual,
}) async {
  final entry = MandiPriceEntry(
    cropId: cropId,
    cityId: cityId,
    date: date,
    pricePerMaund: pricePkr,
    source: source,
    sourceNote: source == MandiPriceSource.adminManual ? 'Admin entry' : null,
    isDemo: source == MandiPriceSource.demoGenerator,
    enteredAt: DateTime.utc(2026, 12, 18, 6),
  );
  await firestore
      .doc(FirestorePaths.mandiPriceDoc(cropId, cityId, date))
      .set(MandiPriceFirestoreMapper.toFirestore(entry));
}

Widget _wrapScreen(
  ProviderContainer container,
  Widget child, {
  AppLanguage lang = AppLanguage.english,
  double textScale = 1.0,
}) {
  final locale = switch (lang) {
    AppLanguage.english => const Locale('en'),
    AppLanguage.urdu => const Locale('ur'),
    AppLanguage.romanUrdu => const Locale.fromSubtags(
        languageCode: 'ur',
        scriptCode: 'Latn',
      ),
  };
  return UncontrolledProviderScope(
    container: container,
    child: MediaQuery(
      data: MediaQueryData(
        size: const Size(380, 780),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: AppTheme.light(
          useUrduArabicFont: lang == AppLanguage.urdu,
        ),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    ),
  );
}

Future<void> _scrollTo(
  WidgetTester tester,
  Finder target, {
  Finder? scrollable,
  double delta = 250,
}) async {
  final scroll = scrollable ?? find.byType(Scrollable).first;
  await tester.scrollUntilVisible(target, delta, scrollable: scroll);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<ProviderContainer> _createLiveFirestoreContainer(
  Map<String, Map<String, dynamic>> seedAssets,
  FakeFirebaseFirestore firestore, {
  required String uid,
  DateTime? fixedNow,
  AppLanguage lang = AppLanguage.english,
}) async {
  final localeStr = switch (lang) {
    AppLanguage.english => 'en',
    AppLanguage.urdu => 'ur',
    AppLanguage.romanUrdu => 'ur_Latn',
  };
  SharedPreferences.setMockInitialValues({
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: localeStr,
  });
  final prefs = await SharedPreferences.getInstance();
  final anchor = fixedNow ?? DateTime.utc(2026, 12, 18, 6);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      firebaseFirestoreProvider.overrideWithValue(firestore),
      currentUidProvider.overrideWithValue(uid),
      firebaseStartupStatusProvider.overrideWithValue(
        FirebaseStartupStatus(
          isInitialized: true,
          isAnonymousSignedIn: true,
          uid: uid,
        ),
      ),
      splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
      assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(seedAssets)),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
      agentModelProvider.overrideWithValue(FakeAgentModel()),
      weatherRepositoryProvider.overrideWithValue(_FixedWeatherRepo()),
      mandiRepositoryProvider.overrideWith(
        (ref) => FirestoreMandiRepository(
          firestore: firestore,
          loader: _DiskAssetJsonLoader(seedAssets),
          preferences: prefs,
          readDemoEvents: () => ref.read(demoEventControllerProvider),
          onOriginResolved: ref.read(mandiOriginProvider.notifier).setOrigin,
          now: () => anchor,
        ),
      ),
    ],
  );

  await container
      .read(authSessionProvider.notifier)
      .loginWithPhone('+923001234567');
  await container.read(farmProfileProvider.notifier).saveProfile(
        FarmProfile(
          fullName: 'Aslam Khan',
          cityId: 'multan',
          landAcres: 4.0,
          crops: const ['wheat'],
          createdAt: anchor,
        ),
      );
  return container;
}

void main() {
  late Map<String, Map<String, dynamic>> seedAssets;

  setUpAll(() {
    seedAssets = _loadSeedAssetsFromDisk();
  });

  group('DataOriginBadge & Honesty UI (Mandi, Advisor, Store, Diagnosis)', () {
    testWidgets('DataOriginBadge renders live, cached, and bundled variants cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _wrapScreen(
          container,
          Scaffold(
            body: Column(
              children: [
                DataOriginBadge(
                  origin: DataOrigin(
                    type: DataOriginType.live,
                    updatedAt: DateTime.utc(2026, 12, 18, 9, 30),
                  ),
                ),
                DataOriginBadge(
                  origin: DataOrigin(
                    type: DataOriginType.cached,
                    updatedAt: DateTime.utc(2026, 12, 18, 4, 15),
                  ),
                ),
                const DataOriginBadge(origin: DataOrigin.bundled()),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Live'), findsOneWidget);
      expect(find.textContaining('Offline copy'), findsOneWidget);
      expect(find.text('Local catalogue'), findsOneWidget);
    });

    testWidgets('MandiRatesScreen displays live source, demo history note, missing nearby rate, stale warning, and No price recorded cleanly', (tester) async {
      final firestore = FakeFirebaseFirestore();
      // Multan has fresh Dec 18 admin_manual + Dec 15 demo_generator (includesDemo=true)
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-15',
        pricePkr: 3650,
        source: MandiPriceSource.demoGenerator,
      );
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-18',
        pricePkr: 3920,
        source: MandiPriceSource.adminManual,
      );
      // Cotton Multan is 5 days old (stale)
      await _putMandiDoc(
        firestore,
        cropId: 'cotton',
        cityId: 'multan',
        date: '2026-12-13',
        pricePkr: 7600,
        source: MandiPriceSource.adminManual,
      );

      final container = await _createLiveFirestoreContainer(
        seedAssets,
        firestore,
        uid: 'farmer-1',
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(_wrapScreen(container, const MandiRatesScreen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('mandi_data_origin_badge')), findsOneWidget);
      expect(find.byKey(const ValueKey('mandi_source_line')), findsOneWidget);
      expect(find.textContaining('Admin entry'), findsOneWidget);
      expect(find.byKey(const ValueKey('mandi_chart_includes_demo')), findsOneWidget);
      expect(find.byType(DemoDataLabel), findsNothing);
      expect(find.textContaining('Demo'), findsNothing);
      expect(find.textContaining('demo'), findsNothing);
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('nearest_mandi_no_price_sahiwal')),
      );
      expect(find.byKey(const ValueKey('nearest_mandi_no_price_sahiwal')), findsOneWidget);

      // Scroll back up to crop chips
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('mandi_crop_chip_cotton')),
        delta: -300,
      );
      // Switch to cotton -> stale warning banner visible at top of ListView
      await tester.tap(find.byKey(const ValueKey('mandi_crop_chip_cotton')));
      await tester.pumpAndSettle();
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('mandi_stale_banner')),
        delta: -300,
      );
      expect(find.byKey(const ValueKey('mandi_stale_banner')), findsOneWidget);

      // Switch to rice (no price recorded) -> keeps selectors and shows No price recorded
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('mandi_crop_chip_rice')),
        delta: 150,
      );
      await tester.tap(find.byKey(const ValueKey('mandi_crop_chip_rice')));
      await tester.pumpAndSettle();
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('mandi_no_price_card')),
        delta: 200,
      );
      expect(find.byKey(const ValueKey('mandi_no_price_card')), findsOneWidget);
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('mandi_city_dropdown')),
        delta: -200,
      );
      expect(find.byKey(const ValueKey('mandi_city_dropdown')), findsOneWidget);
    });

    testWidgets('SellAdvisorScreen shows stale noConclusion & missing No price recorded without throwing', (tester) async {
      final firestore = FakeFirebaseFirestore();
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-10',
        pricePkr: 3800,
      );

      final container = await _createLiveFirestoreContainer(
        seedAssets,
        firestore,
        uid: 'farmer-1',
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _wrapScreen(
          container,
          const SellAdvisorScreen(
            initialCropId: 'wheat',
            initialCityId: 'multan',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('mandi_stale_banner')), findsOneWidget);
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('sell_decision_card')),
      );
      expect(find.byKey(const ValueKey('sell_decision_card')), findsOneWidget);
      expect(find.textContaining('more than 3 days old'), findsOneWidget);

      // Scroll back up to switch dropdown to rice (no price recorded)
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('advisor_crop_dropdown')),
        delta: -300,
      );
      await tester.tap(find.byKey(const ValueKey('advisor_crop_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Rice').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('advisor_no_price_card')), findsOneWidget);
    });

    testWidgets('DiagnosisResultScreen shows Verified by badge when verified, and ProductDetailScreen hides Demo strip on live non-demo product', (tester) async {
      final firestore = FakeFirebaseFirestore();
      const disease = Disease(
        id: 'wheat_leaf_rust',
        cropId: 'wheat',
        aiLabel: 'wheat_leaf_rust',
        names: LocalizedText(
          en: 'Wheat Leaf Rust',
          ur: 'گندم کا پتوں کا زنگ',
          urLatn: 'Wheat Leaf Rust',
        ),
        symptoms: [
          LocalizedText(
            en: 'Orange pustules',
            ur: 'نارنجی دھبے',
            urLatn: 'Narangi dhabbay',
          ),
        ],
        severityLevels: ['low', 'medium', 'high'],
        hasChemicalControl: true,
        isDemo: false,
      );
      final verifiedTreatment = Treatment(
        id: 'tr_wheat_leaf_rust',
        diseaseId: 'wheat_leaf_rust',
        medicineProductIds: const ['prod_live'],
        activeIngredient: 'Propiconazole',
        dosagePerAcre: const Dosage(amount: 200, unit: 'ml'),
        waterPerAcreLitres: 120,
        applicationIntervalDays: 14,
        maxApplications: 2,
        preHarvestIntervalDays: 21,
        bestSprayConditions: const LocalizedText(
          en: 'Calm morning',
          ur: 'پرسکون صبح',
          urLatn: 'Pur-sukoon subah',
        ),
        safetyNotes: const LocalizedText(
          en: 'Gloves',
          ur: 'دستانے',
          urLatn: 'Dastanay',
        ),
        culturalAdvice: const LocalizedText(
          en: 'Monitor field',
          ur: 'نگرانی کریں',
          urLatn: 'Nigrani karein',
        ),
        verified: true,
        verifiedBy: 'Dr. Ahmad',
        verifiedAt: DateTime.utc(2026, 12, 17, 10),
        sourceNote: 'Verified by Dr. Ahmad',
        isDemo: false,
      );
      const liveProduct = Product(
        id: 'prod_live',
        names: LocalizedText(
          en: 'Propiconazole Verified',
          ur: 'پروپیکونازول',
          urLatn: 'Propiconazole',
        ),
        category: ProductCategory.fungicide,
        activeIngredient: 'Propiconazole',
        packSize: 250,
        unit: 'ml',
        pricePkr: 1500,
        rating: 4.7,
        reviewCount: 12,
        brandName: 'AgriPro',
        sponsored: false,
        partnerLabel: null,
        inStock: true,
        deliveryDays: 2,
        relatedDiseaseIds: ['wheat_leaf_rust'],
        relatedCropIds: ['wheat'],
        iconKey: 'fungicide',
        isDemo: false,
      );

      await firestore
          .doc(FirestorePaths.catalogDiseaseDoc('wheat_leaf_rust'))
          .set(DiseaseFirestoreMapper.toFirestore(disease));
      await firestore
          .doc(FirestorePaths.catalogTreatmentDoc('wheat_leaf_rust'))
          .set(TreatmentFirestoreMapper.toFirestore(verifiedTreatment));
      await firestore
          .doc(FirestorePaths.catalogProductDoc('prod_live'))
          .set(ProductFirestoreMapper.toFirestore(liveProduct));

      final container = await _createLiveFirestoreContainer(
        seedAssets,
        firestore,
        uid: 'farmer-1',
      );
      addTearDown(container.dispose);

      // Save a fake scan record linking to wheat_leaf_rust
      final scan = ScanRecord(
        id: 'scan_1',
        cropId: 'wheat',
        outcome: DiagnosisOutcome.diseased,
        diseaseId: 'wheat_leaf_rust',
        label: 'wheat_leaf_rust',
        confidence: 0.92,
        severity: DiagnosisSeverity.medium,
        photoPath: '',
        createdAt: DateTime.utc(2026, 12, 18, 6),
        planStatus: PlanStatus.complete,
        steps: const [],
      );
      await container.read(scanRecordsProvider.notifier).saveRecord(scan);

      await tester.pumpWidget(
        _wrapScreen(container, const DiagnosisResultScreen(scanId: 'scan_1')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('diagnosis_data_origin_badge')), findsOneWidget);
      expect(find.byKey(const ValueKey('treatment_verified_banner')), findsOneWidget);
      expect(find.textContaining('Verified by Dr. Ahmad'), findsOneWidget);
      expect(find.text('Dosage guidance: confirm with an agri expert'), findsNothing);

      // Product detail with live non-demo product shows Live badge and no Demo strip
      await tester.pumpWidget(
        _wrapScreen(container, const ProductDetailScreen(productId: 'prod_live')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('product_detail_origin_badge')), findsOneWidget);
      expect(find.textContaining('demo'), findsNothing);
      expect(find.textContaining('Demo'), findsNothing);
    });
  });

  group('Admin access control, Home gating, Debug UID copy & Admin screen workflows', () {
    testWidgets('non-admin never sees Admin tile, sees locked /admin, and Debug screen copies UID without printing it', (tester) async {
      final firestore = FakeFirebaseFirestore();
      const uid = 'secret-non-admin-uid-999';
      String? copiedClipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedClipboard = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final container = await _createLiveFirestoreContainer(
        seedAssets,
        firestore,
        uid: uid,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('home_admin_tools_tile')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('home_account_avatar_button')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_about_data_tile')),
        250,
      );
      expect(find.byKey(const ValueKey('profile_admin_tools_tile')), findsNothing);

      // Navigate to Debug Data screen and verify Admin: no & UID copy without printing UID
      container.read(appRouterProvider).push(AppRoutes.debugData);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('debug_admin_status')), findsOneWidget);
      expect(find.text('Admin: no'), findsOneWidget);
      expect(find.textContaining(uid), findsNothing);

      await tester.tap(find.byKey(const ValueKey('debug_copy_uid_button')));
      await tester.pump();
      expect(copiedClipboard, uid);

      // Attempting direct navigation to /admin shows access denied and zero admin write buttons
      container.read(appRouterProvider).push(AppRoutes.admin);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('admin_access_denied')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin_save_prices_button')), findsNothing);
    });

    testWidgets('admin sees Admin row on Profile only and completes daily price >30% confirmation, backfill, seed, verify and unverify', (tester) async {
      final firestore = FakeFirebaseFirestore();
      const adminUid = 'admin-owner-1';
      await firestore
          .doc(FirestorePaths.adminDoc(adminUid))
          .set({'role': 'admin'});
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-17',
        pricePkr: 3000,
      );

      final container = await _createLiveFirestoreContainer(
        seedAssets,
        firestore,
        uid: adminUid,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('home_admin_tools_tile')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home_account_avatar_button')));
      await tester.pumpAndSettle();

      final profileAdminTile = find.byKey(const ValueKey('profile_admin_tools_tile'));
      await tester.scrollUntilVisible(profileAdminTile, 200);
      await Scrollable.ensureVisible(
        tester.element(profileAdminTile),
        alignment: 0.25,
      );
      await tester.pumpAndSettle();
      expect(profileAdminTile, findsOneWidget);

      await tester.tap(profileAdminTile);
      await tester.pumpAndSettle();

      final adminScrollable = find
          .descendant(
            of: find.byType(AdminToolsScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      // Enter 4500 for wheat (>30% above 3000 -> confirmation dialog)
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('admin_price_input_wheat')),
        scrollable: adminScrollable,
      );
      await tester.enterText(
        find.byKey(const ValueKey('admin_price_input_wheat')),
        '4500',
      );
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('admin_save_prices_button')),
        scrollable: adminScrollable,
        delta: 180,
      );
      await tester.tap(find.byKey(const ValueKey('admin_save_prices_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('admin_large_jump_dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('admin_confirm_jump_save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved 1 mandi price entries'), findsOneWidget);

      // Backfill demo history
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('admin_backfill_button')),
        scrollable: adminScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('admin_backfill_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('admin_confirm_backfill')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('admin_backfill_inline_feedback')),
          matching: find.textContaining('Backfill complete:'),
        ),
        findsOneWidget,
      );

      // Seed catalogue cleanly (and test overwrite confirmation dialog)
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('admin_seed_button')),
        scrollable: adminScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('admin_seed_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Seed complete'), findsOneWidget);

      await _scrollTo(
        tester,
        find.byKey(const ValueKey('admin_seed_overwrite_switch')),
        scrollable: adminScrollable,
        delta: -150,
      );
      await tester.tap(find.byKey(const ValueKey('admin_seed_overwrite_switch')));
      await tester.pump();
      await _scrollTo(
        tester,
        find.byKey(const ValueKey('admin_seed_button')),
        scrollable: adminScrollable,
        delta: 150,
      );
      await tester.tap(find.byKey(const ValueKey('admin_seed_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin_seed_overwrite_dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('admin_confirm_seed_overwrite')));
      await tester.pumpAndSettle();

      // Verify treatment and then unverify
      final verifyBtn = find.byKey(const ValueKey('admin_verify_btn_wheat_leaf_rust'));
      await _scrollTo(
        tester,
        verifyBtn,
        scrollable: adminScrollable,
      );
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('admin_verifier_name_input')),
        'Dr. Bilal',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('admin_verify_dialog_confirm')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Verified by Dr. Bilal'), findsWidgets);

      final unverifyBtn = find.byKey(
        const ValueKey('admin_unverify_btn_wheat_leaf_rust'),
      );
      await _scrollTo(
        tester,
        unverifyBtn,
        scrollable: adminScrollable,
      );
      await tester.tap(unverifyBtn);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('admin_verify_btn_wheat_leaf_rust')),
        findsOneWidget,
      );
    });

    testWidgets('Urdu RTL with 1.3x text scale renders MandiRatesScreen, SellAdvisorScreen, and AdminToolsScreen without overflow', (tester) async {
      final firestore = FakeFirebaseFirestore();
      const adminUid = 'admin-rtl';
      await firestore.doc(FirestorePaths.adminDoc(adminUid)).set({'role': 'admin'});
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-12',
        pricePkr: 3700,
        source: MandiPriceSource.demoGenerator,
      );

      final container = await _createLiveFirestoreContainer(
        seedAssets,
        firestore,
        uid: adminUid,
        lang: AppLanguage.urdu,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _wrapScreen(
          container,
          const MandiRatesScreen(),
          lang: AppLanguage.urdu,
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapScreen(
          container,
          const SellAdvisorScreen(
            initialCropId: 'wheat',
            initialCityId: 'multan',
          ),
          lang: AppLanguage.urdu,
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapScreen(
          container,
          const AdminToolsScreen(),
          lang: AppLanguage.urdu,
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
