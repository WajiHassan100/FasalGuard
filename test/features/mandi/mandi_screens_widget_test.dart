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
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/mandi/presentation/mandi_rates_screen.dart';
import 'package:fasalguard/features/mandi/presentation/sell_advisor_screen.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';
import 'package:fasalguard/shared/widgets/price_line_chart.dart';

class _FileAssetJsonLoader implements AssetJsonLoader {
  const _FileAssetJsonLoader(this.assets);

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

class _InstantWeatherRepo implements WeatherRepository {
  _InstantWeatherRepo(this.forecast);

  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    return forecast;
  }
}

Future<ProviderContainer> _createCompletedContainer({
  required WeatherForecast sampleForecast,
  required AssetJsonLoader assetLoader,
  String localeCode = 'en',
  Map<String, Object> extraPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    AppStorageKeys.languageChosen: true,
    AppStorageKeys.preferredLocale: localeCode,
    ...extraPrefs,
  });
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      assetJsonLoaderProvider.overrideWithValue(assetLoader),
      splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
      firebaseStartupStatusProvider.overrideWithValue(
        const FirebaseStartupStatus(
          isInitialized: true,
          isAnonymousSignedIn: true,
        ),
      ),
      weatherRepositoryProvider.overrideWithValue(
        _InstantWeatherRepo(sampleForecast),
      ),
      dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
    ],
  );

  await container
      .read(authSessionProvider.notifier)
      .loginWithPhone('+923001234567');
  await container
      .read(farmProfileProvider.notifier)
      .saveProfile(
        FarmProfile(
          fullName: 'Muhammad Ali',
          cityId: 'multan',
          landAcres: 5.0,
          crops: const ['wheat', 'cotton'],
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      );
  return container;
}

void main() {
  late WeatherForecast sampleForecast;
  late AssetJsonLoader assetLoader;

  setUpAll(() async {
    final raw =
        await File('test/fixtures/open_meteo_sample.json').readAsString();
    sampleForecast = WeatherForecast.fromOpenMeteoJson(
      jsonDecode(raw) as Map<String, dynamic>,
      cityId: 'multan',
      fetchedAt: DateTime.utc(2026, 12, 17, 7, 30),
    );

    final assetPaths = [
      'assets/data/crops.json',
      'assets/data/diseases.json',
      'assets/data/treatments.json',
      'assets/data/products.json',
      'assets/data/mandi_seed.json',
      'assets/data/mandi_markets.json',
    ];
    final preloaded = <String, Map<String, dynamic>>{};
    for (final path in assetPaths) {
      preloaded[path] =
          jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
    }
    assetLoader = _FileAssetJsonLoader(preloaded);
  });

  testWidgets('PriceLineChart handles flat series and touch-scrub tooltip', (
    tester,
  ) async {
    final start = DateTime.utc(2026, 12, 10);
    final flatPoints = [
      for (var i = 0; i < 7; i++)
        PriceChartPoint(
          date: start.add(Duration(days: i)),
          value: 3500,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: PriceLineChart(
              points: flatPoints,
              formatValue: (v) => 'Rs. ${v.round()}',
              formatAxisDate: (d) => '${d.day}/${d.month}',
              formatScrubDate: (d) => '${d.day}/${d.month}',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Chart date row remains strictly left-to-right even in Urdu RTL context
    final axisDir = tester.widget<Directionality>(
      find.ancestor(
        of: find.byKey(const ValueKey('price_chart_canvas_box')),
        matching: find.byType(Directionality),
      ).first,
    );
    expect(axisDir.textDirection, TextDirection.ltr);

    // Tap/scrub shows tooltip with date and value
    await tester.tapAt(
      tester.getCenter(find.byKey(const ValueKey('price_chart_canvas_box'))),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('price_chart_tooltip')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('price_chart_tooltip')),
        matching: find.textContaining('Rs. 3500'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('MandiRatesScreen switching, Advisor decisions, alert creation, and Demo simulation flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = await _createCompletedContainer(
      sampleForecast: sampleForecast,
      assetLoader: assetLoader,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Go to Mandi Rates tab via Home quick action
    container.read(appRouterProvider).go(AppRoutes.mandi);
    await tester.pumpAndSettle();
    expect(find.byType(MandiRatesScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('mandi_hero_price')), findsOneWidget);

    // Switch to 30 Days chart & tap Rice crop chip
    await tester.tap(find.byKey(const ValueKey('mandi_range_30d')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mandi_crop_chip_rice')));
    await tester.pumpAndSettle();
    expect(find.text('Rice'), findsWidgets);

    // Open Sell-Time Advisor from Mandi primary CTA
    final advisorBtn = find.byKey(const ValueKey('mandi_open_advisor_button'));
    await tester.scrollUntilVisible(
      advisorBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(advisorBtn),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(advisorBtn);
    await tester.pumpAndSettle();
    expect(find.byType(SellAdvisorScreen), findsOneWidget);
    // Voice FAB is hidden on pushed child screen /mandi/advisor while bottom bar stays
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Default target (~108% of current) produces HOLD
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const ValueKey('sell_decision_card'))),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    expect(find.text('HOLD'), findsOneWidget);

    // Out-of-range target validation error when trying to save
    final inputFinder = find.byKey(const ValueKey('target_price_input'));
    await Scrollable.ensureVisible(
      tester.element(inputFinder),
      alignment: 0.3,
    );
    await tester.pumpAndSettle();
    await tester.enterText(inputFinder, '100');
    await tester.pumpAndSettle();
    final saveBtn = find.byKey(const ValueKey('save_price_alert_button'));
    await tester.scrollUntilVisible(
      saveBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(saveBtn), alignment: 0.4);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('target_validation_error')),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('target_validation_error')), findsOneWidget);

    // Set a valid target above current price and save alert
    await tester.enterText(inputFinder, '4500');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      saveBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(saveBtn), alignment: 0.4);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    expect(container.read(priceAlertsProvider).length, 1);
    expect(
      container.read(priceAlertsProvider).first.status,
      PriceAlertStatus.active,
    );

    // Farmer SellAdvisorScreen never exposes demo simulation buttons
    expect(find.byKey(const ValueKey('simulate_price_hit_button')), findsNothing);
    expect(find.byKey(const ValueKey('reset_simulation_button')), findsNothing);

    // Admin-triggered simulated price hit still flips decision to SELL NOW,
    // shows the Simulated badge cleanly, and triggers alert.
    final savedAlert = container.read(priceAlertsProvider).first;
    container.read(demoEventControllerProvider.notifier).simulatePriceHit(
          cropId: savedAlert.cropId,
          cityId: savedAlert.cityId,
          targetPrice: savedAlert.targetPrice,
        );
    await container.read(priceAlertEvaluatorProvider).evaluateAll();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('sell_decision_card')),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('SELL NOW'), findsOneWidget);
    expect(find.byKey(const ValueKey('simulated_event_badge')), findsWidgets);
    expect(
      container.read(priceAlertsProvider).first.status,
      PriceAlertStatus.triggered,
    );
    expect(container.read(triggeredAlertsProvider).length, 1);

    // Clearing simulation clears the simulated event badge
    container.read(demoEventControllerProvider.notifier).clear();
    await container.read(priceAlertEvaluatorProvider).evaluateAll();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('simulated_event_badge')), findsNothing);
  });

  testWidgets('Home Dashboard displays triggered price alert and View navigates to Advisor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final leadTriggeredAlert = PriceAlert(
      id: 'pa_demo_lead',
      cropId: 'rice',
      cityId: 'lahore',
      targetPrice: 4200,
      createdAt: DateTime.utc(2026, 12, 16, 12),
      status: PriceAlertStatus.triggered,
      triggeredAt: DateTime.utc(2026, 12, 17, 10),
      triggeredPrice: 4250,
    );
    final triggeredAlert = PriceAlert(
      id: 'pa_demo_1',
      cropId: 'wheat',
      cityId: 'multan',
      targetPrice: 3800,
      createdAt: DateTime.utc(2026, 12, 16, 10),
      status: PriceAlertStatus.triggered,
      triggeredAt: DateTime.utc(2026, 12, 17, 8),
      triggeredPrice: 3876,
    );

    final container = await _createCompletedContainer(
      sampleForecast: sampleForecast,
      assetLoader: assetLoader,
      extraPrefs: {
        AppStorageKeys.priceAlerts: jsonEncode([
          leadTriggeredAlert.toJson(),
          triggeredAlert.toJson(),
        ]),
      },
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Since Today's focus highlights the first triggered alert (pa_demo_lead)
    // and deduplicates it from Home Alerts, pa_demo_1 appears in Alerts.
    final alertFinder = find.byKey(const ValueKey('home_price_alert_pa_demo_1'));
    await tester.ensureVisible(alertFinder);
    expect(alertFinder, findsOneWidget);
    expect(find.textContaining('3,876'), findsOneWidget);

    final viewBtn = find.byKey(const ValueKey('home_price_alert_view_pa_demo_1'));
    await tester.ensureVisible(viewBtn);
    await tester.tap(viewBtn);
    await tester.pumpAndSettle();

    expect(find.byType(SellAdvisorScreen), findsOneWidget);
  });

  group('Mandi & Advisor 3-language RTL and 1.3x font scale smoke tests', () {
    for (final (localeCode, expectedDir) in [
      ('en', TextDirection.ltr),
      ('ur_Latn', TextDirection.ltr),
      ('ur', TextDirection.rtl),
    ]) {
      testWidgets(
        'Mandi & Advisor render without overflow in $localeCode at 1.3x scale',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final container = await _createCompletedContainer(
            sampleForecast: sampleForecast,
            assetLoader: assetLoader,
            localeCode: localeCode,
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 800),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: const FasalGuardApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final dir = Directionality.of(
            tester.element(find.byType(Scaffold).first),
          );
          expect(dir, expectedDir);

          container.read(appRouterProvider).go(AppRoutes.mandi);
          await tester.pumpAndSettle();
          expect(find.byType(MandiRatesScreen), findsOneWidget);
          expect(tester.takeException(), isNull);

          container.read(appRouterProvider).push(AppRoutes.mandiAdvisor);
          await tester.pumpAndSettle();
          expect(find.byType(SellAdvisorScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
