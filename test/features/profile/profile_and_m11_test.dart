import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
import 'package:fasalguard/core/services/app_version_service.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/admin/presentation/admin_providers.dart';
import 'package:fasalguard/features/admin/presentation/admin_tools_screen.dart';
import 'package:fasalguard/features/auth/domain/account_auth.dart';
import 'package:fasalguard/features/auth/domain/auth_session.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_quota.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_providers.dart';
import 'package:fasalguard/features/crop_doctor/presentation/crop_doctor_screen.dart';
import 'package:fasalguard/features/diseases/domain/treatment.dart';
import 'package:fasalguard/features/mandi/data/firestore_mandi_repository.dart';
import 'package:fasalguard/features/mandi/data/mandi_price_firestore_mapper.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/notifications/domain/notification_inbox_item.dart';
import 'package:fasalguard/features/notifications/presentation/notification_inbox_provider.dart';
import 'package:fasalguard/features/notifications/presentation/notification_service_providers.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/orders/presentation/order_tracking_screen.dart';
import 'package:fasalguard/features/orders/presentation/orders_providers.dart';
import 'package:fasalguard/features/profile/data/profile_firestore_mapper.dart';
import 'package:fasalguard/features/profile/data/profile_repository.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/about_data_screen.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/profile/presentation/plan_providers.dart';
import 'package:fasalguard/features/profile/presentation/profile_screen.dart';
import 'package:fasalguard/features/profile/presentation/widgets/edit_farm_profile_sheet.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/voice/domain/voice_settings.dart';
import 'package:fasalguard/features/voice/presentation/voice_providers.dart';
import 'package:fasalguard/features/weather/domain/demo_weather_controller.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/domain/weather_unavailable.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import '../auth/fakes/fake_auth_repository.dart';
import '../notifications/fakes/fake_notification_service.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async =>
      assets[assetPath]!;
}

class _StubWeatherRepo implements WeatherRepository {
  _StubWeatherRepo(this.forecast, {this.shouldThrow = false});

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

class _ThrowingProfileRepo implements ProfileRepository {
  @override
  FarmProfile? loadProfile() => null;

  @override
  Future<void> saveProfile(FarmProfile profile) async {
    throw StateError('Simulated save failure');
  }

  @override
  Future<void> clearProfile() async {}
}

Map<String, Map<String, dynamic>> _loadSeedAssets() {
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

WeatherForecast _sampleWeekForecast({bool isFromCache = false}) {
  final day0 = DateTime.utc(2026, 12, 17);
  final daily = <DailyForecast>[];
  final hourly = <HourlyPoint>[];
  for (var d = 0; d < 7; d++) {
    final dayStart = day0.add(Duration(days: d)).subtract(KarachiTime.karachiOffset);
    daily.add(
      DailyForecast(
        date: dayStart,
        weatherCode: 0,
        tempMaxC: 26,
        tempMinC: 14,
        precipitationProbabilityMax: 10,
        precipitationSumMm: 0,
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
          precipitationProbability: 5,
          precipitationMm: 0,
          windSpeedKmh: 7,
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
      time: DateTime.utc(2026, 12, 18, 9),
      temperatureC: 25,
      relativeHumidity: 42,
      weatherCode: 0,
      windSpeedKmh: 7,
      precipitationMm: 0,
    ),
    hourly: hourly,
    daily: daily,
    fetchedAt: DateTime.utc(2026, 12, 18, 9),
    isFromCache: isFromCache,
  );
}

Finder _mainListScrollable() => find
    .descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  late Map<String, Map<String, dynamic>> diskAssets;

  setUpAll(() {
    diskAssets = _loadSeedAssets();
  });

  group('Module 11 — Plan providers & Demo Pro lifecycle', () {
    test('DemoProController persists per UID and clearForUid resets Demo Pro and scan display count', () async {
      const uidA = 'user_a';
      const uidB = 'user_b';
      SharedPreferences.setMockInitialValues(<String, Object>{
        DemoProController.storageKeyForUid(uidA): true,
        DemoProController.quotaStorageKeyForUid(uidA): jsonEncode({
          'monthKey': '2026-12',
          'used': 7,
        }),
        DemoProController.storageKeyForUid(uidB): true,
        DemoProController.quotaStorageKeyForUid(uidB): jsonEncode({
          'monthKey': '2026-12',
          'used': 9,
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUidProvider.overrideWithValue(uidA),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(demoProProvider), isTrue);
      expect(container.read(effectiveUserPlanProvider).isDemoProActive, isTrue);

      await container.read(demoProProvider.notifier).clearForUid(uidA);
      expect(container.read(demoProProvider), isFalse);
      expect(prefs.getBool(DemoProController.storageKeyForUid(uidA)), isNull);
      expect(prefs.getString(DemoProController.quotaStorageKeyForUid(uidA)), isNull);

      // Account B remains untouched.
      expect(prefs.getBool(DemoProController.storageKeyForUid(uidB)), isTrue);
      expect(prefs.getString(DemoProController.quotaStorageKeyForUid(uidB)), isNotNull);
    });
  });

  group('Module 11 — Profile screen, editing, Demo Pro & About Data', () {
    testWidgets('Profile hides phone/email, shows empty/edit states, validates input, and surfaces save errors cleanly', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'en',
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.authSession: jsonEncode(
          AuthSession(
            phoneE164: '+923001234567',
            loggedIn: true,
            loggedInAt: DateTime.utc(2026, 12, 18),
          ).toJson(),
        ),
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState(
          status: AccountLinkStatus.google,
          uid: 'farmer_u1',
          maskedEmail: 'f***@gmail.com',
        ),
      );
      addTearDown(fakeAuth.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            currentUidProvider.overrideWithValue('farmer_u1'),
            profileRepositoryProvider.overrideWithValue(_ThrowingProfileRepo()),
            appVersionProvider.overrideWith(
              (_) async => const AppVersionInfo(versionName: '1.2.3', buildNumber: '42'),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: AppLanguage.english.locale,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Privacy guarantee: phone & email never render on ProfileScreen.
      expect(find.textContaining('3001234567'), findsNothing);
      expect(find.textContaining('@gmail.com'), findsNothing);
      expect(find.text('Farmer'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_farm_empty_card')), findsOneWidget);

      // Version footer loaded from appVersionProvider.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_version_footer')),
        200,
      );
      expect(find.text('Version 1.2.3 (Build 42)'), findsOneWidget);

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Open Edit/Add Farm Profile sheet -> validation blocks invalid submission.
      final addFarmBtn = find.byKey(const ValueKey('profile_add_farm_btn'));
      await tester.scrollUntilVisible(
        addFarmBtn,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(addFarmBtn);
      await tester.pumpAndSettle();
      await tester.tap(addFarmBtn);
      await tester.pumpAndSettle();
      expect(find.byType(EditFarmProfileSheet), findsOneWidget);

      final saveBtnFinder = find.byKey(const ValueKey('profile_edit_save_button'));
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();
      expect(find.text('Select at least one crop'), findsOneWidget);

      // Fill valid fields, save against throwing repo -> shows honest error banner.
      await tester.ensureVisible(find.byKey(const ValueKey('farm_name_field')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('farm_name_field')), 'Hamza Ali');
      await tester.ensureVisible(find.byKey(const ValueKey('farm_city_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('farm_city_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multan').last);
      await tester.pumpAndSettle();
      final wheatChip = find.byKey(const ValueKey('farm_crop_chip_wheat'));
      await tester.ensureVisible(wheatChip);
      await tester.pumpAndSettle();
      await tester.tap(wheatChip);
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('profile_save_error_banner')), findsOneWidget);
      expect(find.byType(EditFarmProfileSheet), findsOneWidget);
    });

    testWidgets('Saving farm profile persists and toggling Demo Pro updates Profile and CropDoctor', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.utc(2026, 12, 18, 9);
      final initialProfile = FarmProfile(
        fullName: 'Tariq',
        cityId: 'multan',
        landAcres: 4,
        crops: const ['wheat'],
        createdAt: now,
      );
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'en',
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.farmProfile: jsonEncode(initialProfile.toJson()),
        AppStorageKeys.scanMonthlyQuota: jsonEncode({'monthKey': '2026-12', 'used': 5}),
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeAuth = FakeAuthRepository(
        preferences: prefs,
        initialAccount: const AuthAccountState.anonymous(uid: 'farmer_demo_pro'),
      );
      addTearDown(fakeAuth.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            currentUidProvider.overrideWithValue('farmer_demo_pro'),
            profileRepositoryProvider.overrideWithValue(
              SharedPreferencesProfileRepository(prefs),
            ),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            cropDoctorNowProvider.overrideWithValue(() => now),
            cloudUserPlanProvider.overrideWith(_FreeCloudPlanNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: AppLanguage.english.locale,
            home: const _ProfileAndCropDoctorHarness(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Edit profile name & add cotton crop -> updates UI cleanly.
      final editBtn = find.byKey(const ValueKey('profile_edit_farm_btn'));
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();
      expect(find.byType(EditFarmProfileSheet), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('farm_name_field')), 'Bilal Khan');
      final cottonChip = find.byKey(const ValueKey('farm_crop_chip_cotton'));
      await tester.ensureVisible(cottonChip);
      await tester.pumpAndSettle();
      await tester.tap(cottonChip);
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const ValueKey('profile_edit_save_button'));
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();
      expect(find.byType(EditFarmProfileSheet), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_header_card')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bilal Khan'), findsOneWidget);
      expect(find.text('Cotton'), findsOneWidget);

      // Plan card starts at Free (5 of 5 used, Rs 299 planned).
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_plan_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('5 of 5 scans used'), findsOneWidget);
      expect(find.text('Rs 299 per month (planned)'), findsOneWidget);

      // Open Pro sheet: shows JazzCash/EasyPaisa upgrade options + local Demo Pro toggle.
      final manageBtn = find.byKey(const ValueKey('profile_plan_manage_button'));
      await tester.scrollUntilVisible(
        manageBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(manageBtn);
      await tester.pumpAndSettle();
      await tester.tap(manageBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pro_payment_option_jazzcash')), findsOneWidget);
      expect(find.byKey(const ValueKey('pro_payment_option_easypaisa')), findsOneWidget);
      expect(find.byKey(const ValueKey('demo_pro_honesty_banner')), findsOneWidget);
      final demoTurnOnBtn = find.byKey(const ValueKey('demo_pro_turn_on_button'));
      await tester.ensureVisible(demoTurnOnBtn);
      await tester.pumpAndSettle();
      await tester.tap(demoTurnOnBtn);
      await tester.pumpAndSettle();

      expect(find.text('Pro (demo, no payment)'), findsWidgets);

      // Crop Doctor tab now allows unlimited Demo Pro scans without limit block.
      await tester.tap(find.byKey(const ValueKey('harness_switch_doctor')));
      await tester.pumpAndSettle();
      expect(
        find.text('Pro (demo, no payment): Unlimited scans'),
        findsOneWidget,
      );
      expect(find.byType(CropDoctorScreen), findsOneWidget);
    });

    testWidgets('AboutDataScreen dynamically displays live vs unavailable vs demo state', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 18, 9);
      // Case 1: Live weather, real Admin mandi entry, 1 of 2 verified treatments, Google + Demo Pro.
      const todayIso = '2026-12-18';

      final aboutProfile = FarmProfile(
        fullName: 'Sana',
        cityId: 'multan',
        landAcres: 3,
        crops: const ['wheat'],
        createdAt: now,
      );
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'en',
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.farmProfile: jsonEncode(aboutProfile.toJson()),
      });
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();

      // Seed one real admin mandi entry matching fixed `now` (2026-12-18 PKT).
      await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', todayIso))
          .set(
            MandiPriceFirestoreMapper.toFirestore(
              MandiPriceEntry(
                cropId: 'wheat',
                cityId: 'multan',
                date: todayIso,
                pricePerMaund: 3400,
                source: MandiPriceSource.adminManual,
                sourceNote: 'Admin entry',
                isDemo: false,
                enteredAt: now,
              ),
            ),
          );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(firestore),
            currentUidProvider.overrideWithValue('uid_about_1'),
            farmProfileProvider.overrideWith(() => _FixedProfileNotifier(aboutProfile)),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
            mandiRepositoryProvider.overrideWith(
              (ref) => FirestoreMandiRepository(
                firestore: firestore,
                loader: _DiskAssetJsonLoader(diskAssets),
                preferences: prefs,
                readDemoEvents: () => ref.read(demoEventControllerProvider),
                onOriginResolved: ref.read(mandiOriginProvider.notifier).setOrigin,
                now: () => now,
              ),
            ),
            weatherRepositoryProvider.overrideWithValue(
              _StubWeatherRepo(_sampleWeekForecast(isFromCache: false)),
            ),
            catalogOriginProvider.overrideWith(_LiveCatalogOriginNotifier.new),
            catalogTreatmentsProvider.overrideWith(
              (_) async => const <Treatment>[
                Treatment(
                  id: 'tr_1',
                  diseaseId: 'd1',
                  medicineProductIds: ['prod_1'],
                  activeIngredient: 'propiconazole',
                  dosagePerAcre: Dosage(amount: 200, unit: 'ml'),
                  waterPerAcreLitres: 100,
                  applicationIntervalDays: 14,
                  maxApplications: 2,
                  preHarvestIntervalDays: 21,
                  bestSprayConditions: LocalizedText(en: 'Calm', ur: 'صاف', urLatn: 'Saaf'),
                  safetyNotes: LocalizedText(en: 'Gloves', ur: 'دستانے', urLatn: 'Dastane'),
                  culturalAdvice: LocalizedText(en: 'Rotate', ur: 'تبدیل', urLatn: 'Tabdeel'),
                  verified: true,
                  verifiedBy: 'Dr. Ali',
                  sourceNote: 'Verified',
                  isDemo: false,
                ),
                Treatment(
                  id: 'tr_2',
                  diseaseId: 'd2',
                  medicineProductIds: ['prod_2'],
                  activeIngredient: 'mancozeb',
                  dosagePerAcre: Dosage(amount: 500, unit: 'g'),
                  waterPerAcreLitres: 100,
                  applicationIntervalDays: 10,
                  maxApplications: 2,
                  preHarvestIntervalDays: 14,
                  bestSprayConditions: LocalizedText(en: 'Calm', ur: 'صاف', urLatn: 'Saaf'),
                  safetyNotes: LocalizedText(en: 'Gloves', ur: 'دستانے', urLatn: 'Dastane'),
                  culturalAdvice: LocalizedText(en: 'Rotate', ur: 'تبدیل', urLatn: 'Tabdeel'),
                  verified: false,
                  sourceNote: 'Demo dosage',
                  isDemo: true,
                ),
              ],
            ),
            authAccountStateProvider.overrideWithValue(
              const AuthAccountState(
                status: AccountLinkStatus.google,
                uid: 'uid_about_1',
                maskedEmail: 's***@gmail.com',
              ),
            ),
            effectiveUserPlanProvider.overrideWithValue(
              const EffectiveUserPlan(
                cloudPlan: SubscriptionPlan.free,
                isDemoPro: true,
              ),
            ),
            voiceSettingsProvider.overrideWith(_BetterVoiceSettingsNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: AppLanguage.english.locale,
            home: const AboutDataScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Live from Open-Meteo'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Source: Admin entry'),
        200,
        scrollable: _mainListScrollable(),
      );
      expect(find.textContaining('Source: Admin entry'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Expert-verified treatments: 1 of 2'),
        200,
        scrollable: _mainListScrollable(),
      );
      expect(find.text('Expert-verified treatments: 1 of 2'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('about_data_plan_line')),
        250,
        scrollable: _mainListScrollable(),
      );
      expect(find.text('Account backup: Google account linked'), findsOneWidget);
      expect(
        find.text('Current plan: Pro (demo, no payment)'),
        findsOneWidget,
      );

      // Unmount Case 1 ProviderScope cleanly before mounting Case 2 with different overrides.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // Case 2: Weather offline/unavailable & No price recorded & Anonymous + Free.
      final emptyFirestore = FakeFirebaseFirestore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(emptyFirestore),
            currentUidProvider.overrideWithValue('uid_about_2'),
            farmProfileProvider.overrideWith(() => _FixedProfileNotifier(aboutProfile)),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
            mandiRepositoryProvider.overrideWith(
              (ref) => FirestoreMandiRepository(
                firestore: emptyFirestore,
                loader: _DiskAssetJsonLoader(diskAssets),
                preferences: prefs,
                readDemoEvents: () => ref.read(demoEventControllerProvider),
                onOriginResolved: ref.read(mandiOriginProvider.notifier).setOrigin,
                now: () => now,
              ),
            ),
            weatherRepositoryProvider.overrideWithValue(
              _StubWeatherRepo(null, shouldThrow: true),
            ),
            authAccountStateProvider.overrideWithValue(
              const AuthAccountState.anonymous(uid: 'uid_about_2'),
            ),
            effectiveUserPlanProvider.overrideWithValue(
              const EffectiveUserPlan(
                cloudPlan: SubscriptionPlan.free,
                isDemoPro: false,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: AppLanguage.english.locale,
            home: const AboutDataScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Weather unavailable right now'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('No price recorded'),
        200,
        scrollable: _mainListScrollable(),
      );
      expect(find.textContaining('No price recorded'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('about_data_plan_line')),
        250,
        scrollable: _mainListScrollable(),
      );
      expect(
        find.text('Account backup: Temporary session on this phone only'),
        findsOneWidget,
      );
      expect(find.textContaining('Free (0 of 5 scans used)'), findsOneWidget);
    });

    testWidgets('Admin-only controls: AdminToolsScreen exposes Demo controls and Order skip requires isAdmin', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 18, 9);
      final ownerProfile = FarmProfile(
        fullName: 'Owner',
        cityId: 'multan',
        landAcres: 5,
        crops: const ['wheat'],
        createdAt: now,
      );
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppStorageKeys.preferredLocale: 'en',
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.farmProfile: jsonEncode(ownerProfile.toJson()),
      });
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      await firestore.doc(FirestorePaths.adminDoc('admin_u1')).set({'role': 'owner'});
      final fakeNotifs = FakeNotificationService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(firestore),
            currentUidProvider.overrideWithValue('admin_u1'),
            farmProfileProvider.overrideWith(() => _FixedProfileNotifier(ownerProfile)),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            weatherRepositoryProvider.overrideWithValue(
              _StubWeatherRepo(_sampleWeekForecast()),
            ),
            notificationServiceProvider.overrideWithValue(fakeNotifs),
            notificationNowProvider.overrideWithValue(() => now),
            schedulerNowProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: AppLanguage.english.locale,
            home: const AdminToolsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Admin sees Demo controls section and can trigger rain, price spike, and test notification.
      final sectionFinder = find.byKey(const ValueKey('admin_demo_controls_section'));
      await tester.scrollUntilVisible(
        sectionFinder,
        350,
        scrollable: _mainListScrollable(),
      );
      expect(sectionFinder, findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(AdminToolsScreen)),
      );

      // Rain simulation in /admin
      final rainBtn = find.byKey(const ValueKey('scheduler_sim_rain_button'));
      await tester.scrollUntilVisible(
        rainBtn,
        250,
        scrollable: _mainListScrollable(),
      );
      await tester.ensureVisible(rainBtn);
      await tester.pumpAndSettle();
      await tester.tap(rainBtn);
      await tester.pumpAndSettle();
      expect(container.read(demoWeatherControllerProvider).isActive, isTrue);

      // Price hit simulation in /admin
      final priceBtn = find.byKey(const ValueKey('simulate_price_hit_button'));
      await tester.scrollUntilVisible(
        priceBtn,
        250,
        scrollable: _mainListScrollable(),
      );
      await tester.ensureVisible(priceBtn);
      await tester.pumpAndSettle();
      await tester.tap(priceBtn);
      await tester.pumpAndSettle();
      expect(container.read(hasActivePriceSimulationProvider), isTrue);

      // Test notification in /admin
      final testNotifBtn = find.byKey(const ValueKey('notifications_send_test_button'));
      await tester.scrollUntilVisible(
        testNotifBtn,
        250,
        scrollable: _mainListScrollable(),
      );
      await tester.ensureVisible(testNotifBtn);
      await tester.pumpAndSettle();
      await tester.tap(testNotifBtn);
      await tester.pumpAndSettle();
      expect(fakeNotifs.shown, hasLength(1));
      final inbox = container.read(notificationInboxProvider).asData!.value;
      expect(inbox.first.type, NotificationInboxType.test);

      // OrderTrackingScreen skip button shows when isAdmin == true and advances to Packed.
      final demoOrder = Order(
        id: 'FG-123456',
        placedAt: now,
        items: const [
          OrderLineSnapshot(
            productId: 'prod_rust_01',
            names: LocalizedText(en: 'Fungicide', ur: 'دوا', urLatn: 'Dawa'),
            unitPricePkr: 1200,
            quantity: 1,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 1200,
        deliveryFee: 150,
        total: 1350,
        paymentMethod: PaymentMethod.cashOnDelivery,
        deliveryAddress: 'Chak 45',
        city: 'multan',
        contactPhoneMasked: '+923***4567',
        manualAdvanceSteps: 0,
        isDemo: true,
      );
      await firestore.doc(FirestorePaths.userDoc('admin_u1')).set({'plan': 'free'});
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentUidProvider.overrideWithValue('admin_u1'),
            isAdminProvider.overrideWith((_) async => true),
            ordersProvider.overrideWith(() => _FixedOrdersNotifier(demoOrder)),
            orderTickerProvider.overrideWith(() => _FixedOrderTickerNotifier(now)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: AppLanguage.english.locale,
            home: const OrderTrackingScreen(orderId: 'FG-123456'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final skipBtn = find.byKey(const ValueKey('order_skip_demo_button'));
      expect(skipBtn, findsOneWidget);
      await tester.ensureVisible(skipBtn);
      await tester.tap(skipBtn);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('order_current_status_label'))).data,
        'Packed',
      );
    });

    testWidgets('ProfileScreen, DemoProSheet, EditFarmProfileSheet & AboutDataScreen render cleanly in en, ur RTL & ur_Latn at 1.3x text scale', (
      tester,
    ) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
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
      final profile = FarmProfile(
        fullName: 'Tariq',
        cityId: 'multan',
        landAcres: 4,
        crops: const ['wheat', 'cotton'],
        createdAt: now,
      );
      final tempDir = Directory.systemTemp.createTempSync('fg_m11_rtl_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      for (final lang in AppLanguage.values) {
        final firestore = FakeFirebaseFirestore();
        final payload = ProfileFirestoreMapper.profileToFirestore(
          profile,
          updatedAt: now,
        )..['plan'] = 'free';
        await firestore.doc(FirestorePaths.userDoc('rtl_uid')).set(payload);

        SharedPreferences.setMockInitialValues(<String, Object>{
          AppStorageKeys.preferredLocale: lang.storageCode,
          AppStorageKeys.languageChosen: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final fakeAuth = FakeAuthRepository(
          preferences: prefs,
          initialAccount: const AuthAccountState.anonymous(uid: 'rtl_uid'),
        );
        addTearDown(fakeAuth.dispose);

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseFirestoreProvider.overrideWithValue(firestore),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            currentUidProvider.overrideWithValue('rtl_uid'),
            farmProfileProvider.overrideWith(() => _FixedProfileNotifier(profile)),
            cropDoctorDocumentsDirProvider.overrideWithValue(() async => tempDir),
            assetJsonLoaderProvider.overrideWithValue(_DiskAssetJsonLoader(diskAssets)),
            weatherRepositoryProvider.overrideWithValue(
              _StubWeatherRepo(_sampleWeekForecast()),
            ),
            appVersionProvider.overrideWith(
              (_) async => AppVersionInfo.fallback,
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: lang.locale,
              builder: (_, child) => Directionality(
                textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              ),
              home: const ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          Directionality.of(tester.element(find.byType(ProfileScreen))),
          lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
        );

        // Open Edit sheet briefly at 1.3x scale & close cleanly.
        final rtlEditBtn = find.byKey(const ValueKey('profile_edit_farm_btn'));
        await tester.scrollUntilVisible(
          rtlEditBtn,
          150,
          scrollable: _mainListScrollable(),
        );
        await tester.ensureVisible(rtlEditBtn);
        await tester.pumpAndSettle();
        await tester.tap(rtlEditBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('profile_edit_close_button')));
        await tester.pumpAndSettle();

        // Open Demo Pro sheet at 1.3x scale & close cleanly.
        final rtlPlanBtn = find.byKey(const ValueKey('profile_plan_manage_button'));
        await tester.scrollUntilVisible(
          rtlPlanBtn,
          200,
          scrollable: _mainListScrollable(),
        );
        await tester.ensureVisible(rtlPlanBtn);
        await tester.pumpAndSettle();
        await tester.tap(rtlPlanBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('demo_pro_sheet_close')));
        await tester.pumpAndSettle();

        // Render AboutDataScreen in the same locale & 1.3x scale cleanly.
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(useUrduArabicFont: lang.isUrduArabic),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: lang.locale,
              builder: (_, child) => Directionality(
                textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              ),
              home: const AboutDataScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AboutDataScreen), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(AboutDataScreen))),
          lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
      }

      final overflowErrors = errors
          .where((e) => e.exceptionAsString().contains('RenderFlex overflowed'))
          .toList();
      expect(overflowErrors, isEmpty);
    });
  });
}

class _FreeCloudPlanNotifier extends CloudUserPlanNotifier {
  @override
  SubscriptionPlan build() => SubscriptionPlan.free;
}

class _FixedProfileNotifier extends FarmProfileNotifier {
  _FixedProfileNotifier(this.fixedProfile);
  final FarmProfile fixedProfile;

  @override
  FarmProfile? build() => fixedProfile;
}

class _LiveCatalogOriginNotifier extends CatalogOriginNotifier {
  @override
  CatalogOriginState build() => CatalogOriginState(
        products: DataOrigin(type: DataOriginType.live, updatedAt: DateTime.utc(2026, 12, 18, 9)),
        diseases: DataOrigin(type: DataOriginType.live, updatedAt: DateTime.utc(2026, 12, 18, 9)),
        treatments: DataOrigin(type: DataOriginType.live, updatedAt: DateTime.utc(2026, 12, 18, 9)),
      );
}

class _BetterVoiceSettingsNotifier extends VoiceSettingsNotifier {
  @override
  VoiceSettings build() =>
      const VoiceSettings(voiceQuality: VoiceQualityOption.betterOnline);
}

class _FixedOrderTickerNotifier extends OrderTickerNotifier {
  _FixedOrderTickerNotifier(this.fixedNow);
  final DateTime fixedNow;

  @override
  DateTime build() => fixedNow;
}

class _FixedOrdersNotifier extends OrdersNotifier {
  _FixedOrdersNotifier(this.initialOrder);
  final Order initialOrder;
  int _steps = 0;

  @override
  List<Order> build() => [initialOrder.copyWith(manualAdvanceSteps: _steps)];

  @override
  Future<void> skipToNextStep(String orderId) async {
    _steps += 1;
    state = [initialOrder.copyWith(manualAdvanceSteps: _steps)];
  }
}

class _ProfileAndCropDoctorHarness extends StatefulWidget {
  const _ProfileAndCropDoctorHarness();

  @override
  State<_ProfileAndCropDoctorHarness> createState() =>
      _ProfileAndCropDoctorHarnessState();
}

class _ProfileAndCropDoctorHarnessState
    extends State<_ProfileAndCropDoctorHarness> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _index == 0 ? const ProfileScreen() : const CropDoctorScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          NavigationDestination(
            key: ValueKey('harness_switch_doctor'),
            icon: Icon(Icons.medical_services),
            label: 'Doctor',
          ),
        ],
      ),
    );
  }
}
