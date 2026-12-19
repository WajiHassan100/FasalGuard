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
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/notifications/domain/notification_inbox_item.dart';
import 'package:fasalguard/features/notifications/domain/notification_permission_state.dart';
import 'package:fasalguard/features/notifications/domain/notification_settings.dart';
import 'package:fasalguard/features/notifications/presentation/notification_center_screen.dart';
import 'package:fasalguard/features/notifications/presentation/notification_inbox_provider.dart';
import 'package:fasalguard/features/notifications/presentation/notification_service_providers.dart';
import 'package:fasalguard/features/notifications/presentation/notification_settings_provider.dart';
import 'package:fasalguard/features/notifications/presentation/notification_settings_sheet.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

import 'fakes/fake_notification_service.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

class _FileAssetJsonLoader implements AssetJsonLoader {
  const _FileAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _FixedWeatherRepo implements WeatherRepository {
  const _FixedWeatherRepo(this.forecast);
  final WeatherForecast forecast;

  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async => forecast;
}

Future<Widget> _buildTestWidget({
  required SharedPreferences prefs,
  required FakeNotificationService fakeNotifs,
  required Widget home,
  AppLanguage language = AppLanguage.english,
  String? uid = 'test_uid',
  double textScale = 1.0,
}) async {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      currentUidProvider.overrideWithValue(uid),
      notificationServiceProvider.overrideWithValue(fakeNotifs),
      notificationNowProvider.overrideWithValue(
        () => DateTime.utc(2026, 12, 19, 8, 0),
      ),
    ],
    child: MaterialApp(
      locale: language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(useUrduArabicFont: language.isUrduArabic),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: language.isRtl
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child!,
          ),
        );
      },
      home: home,
    ),
  );
}

NotificationInboxItem _inboxItem(String id, {bool isSimulated = false}) {
  return NotificationInboxItem(
    id: id,
    type: NotificationInboxType.weatherAlert,
    title: 'Weather alert $id',
    body: 'Wheat spray moved from 20 Dec to 21 Dec (rain).',
    payload: AppRoutes.schedulerPath(taskId: 't1'),
    createdAt: DateTime.utc(2026, 12, 19, 7, 30),
    isSimulated: isSimulated,
  );
}

void main() {
  testWidgets(
    'NotificationCenterScreen handles empty state, denied permission card, mark all read, and clear all',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeNotifs = FakeNotificationService(
        initialPermission: NotificationPermissionState.denied,
      );

      await tester.pumpWidget(
        await _buildTestWidget(
          prefs: prefs,
          fakeNotifs: fakeNotifs,
          home: const NotificationCenterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Denied permission shows calm card + Open settings link + empty state.
      expect(
        find.byKey(const ValueKey('notification_permission_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('notification_request_permission_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('notification_denied_open_settings_link')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('notifications_empty_state')),
        findsOneWidget,
      );

      // Even when denied, inbox items appear in the Notification Center.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(NotificationCenterScreen)),
      );
      await container
          .read(notificationInboxProvider.notifier)
          .addItem(_inboxItem('w1', isSimulated: true));
      await tester.pumpAndSettle();

      expect(find.text('Weather alert w1'), findsOneWidget);
      expect(find.text('Simulated'), findsOneWidget);
      expect(container.read(unreadNotificationCountProvider), 1);

      // Mark all read clears unread count.
      await tester.tap(
        find.byKey(const ValueKey('notifications_mark_all_read')),
      );
      await tester.pumpAndSettle();
      expect(container.read(unreadNotificationCountProvider), 0);

      // Clear all opens confirmation dialog and empties inbox.
      await tester.tap(find.byKey(const ValueKey('notifications_clear_all')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('notifications_confirm_clear')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('notifications_empty_state')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'NotificationCenterScreen shows permanentlyDenied Open settings button and Settings sheet works end-to-end',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeNotifs = FakeNotificationService(
        initialPermission: NotificationPermissionState.permanentlyDenied,
      );
      var appSettingsOpened = false;

      await tester.pumpWidget(
        await _buildTestWidget(
          prefs: prefs,
          fakeNotifs: fakeNotifs,
          home: Scaffold(
            body: NotificationSettingsSheet(
              onOpenAppSettings: () async {
                appSettingsOpened = true;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('notification_open_settings_button')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('notification_open_settings_button')),
      );
      await tester.pumpAndSettle();
      expect(fakeNotifs.openSettingsCalls, 1);

      // Open ColorOS battery app settings button.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('notifications_open_app_settings')),
        200,
      );
      await tester.tap(
        find.byKey(const ValueKey('notifications_open_app_settings')),
      );
      await tester.pumpAndSettle();
      expect(appSettingsOpened, isTrue);

      // Send a test notification sends OS popup & inserts inbox test item.
      await tester.ensureVisible(
        find.byKey(const ValueKey('notifications_send_test_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('notifications_send_test_button')),
      );
      await tester.pumpAndSettle();
      expect(fakeNotifs.shown, hasLength(1));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(NotificationSettingsSheet)),
      );
      final inbox = container.read(notificationInboxProvider).asData!.value;
      expect(inbox.first.type, NotificationInboxType.test);

      // Toggle spray timing & master switch cleanly.
      await tester.tap(
        find.byKey(const ValueKey('notifications_timing_morning')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(notificationSettingsProvider).sprayReminderTiming,
        SprayReminderTiming.morningOnly,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('notifications_master_switch')),
      );
      await tester.tap(
        find.byKey(const ValueKey('notifications_master_switch')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(notificationSettingsProvider).masterEnabled,
        isFalse,
      );
    },
  );

  testWidgets(
    'Home bell displays unread badge, opens Notification Center, and tapping an item marks read and navigates to target route',
    (tester) async {
      final raw = File(
        'test/fixtures/open_meteo_sample.json',
      ).readAsStringSync();
      final forecast = WeatherForecast.fromOpenMeteoJson(
        jsonDecode(raw) as Map<String, dynamic>,
        cityId: 'multan',
        fetchedAt: DateTime.utc(2026, 12, 19, 8, 0),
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
        final content = File(path).readAsStringSync();
        preloaded[path] = jsonDecode(content) as Map<String, dynamic>;
      }

      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
        AppStorageKeys.preferredLocale: 'en',
      });
      final prefs = await SharedPreferences.getInstance();
      final fakeNotifs = FakeNotificationService();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          assetJsonLoaderProvider.overrideWithValue(
            _FileAssetJsonLoader(preloaded),
          ),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
          weatherRepositoryProvider.overrideWithValue(
            _FixedWeatherRepo(forecast),
          ),
          notificationServiceProvider.overrideWithValue(fakeNotifs),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      await container
          .read(farmProfileProvider.notifier)
          .saveProfile(
            FarmProfile(
              fullName: 'Tariq Mahmood',
              cityId: 'multan',
              landAcres: 4.0,
              crops: const ['wheat'],
              createdAt: DateTime.utc(2026, 1, 1),
            ),
          );

      await container
          .read(notificationInboxProvider.notifier)
          .addItem(
            NotificationInboxItem(
              id: 'bell_item_1',
              type: NotificationInboxType.priceAlert,
              title: 'Wheat price target reached',
              body: 'Wheat in Multan reached Rs. 4,000 / 40 kg (Admin entry)',
              payload: AppRoutes.mandiAdvisorPath(
                cropId: 'wheat',
                cityId: 'multan',
              ),
              createdAt: DateTime.utc(2026, 12, 19, 8, 0),
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Badge on Home bell shows 1 unread notification.
      expect(
        find.byKey(const ValueKey('home_notification_unread_badge')),
        findsOneWidget,
      );
      expect(find.text('1'), findsWidgets);

      // Tap Home bell -> opens NotificationCenterScreen.
      await tester.tap(find.byKey(const ValueKey('home_notification_bell')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationCenterScreen), findsOneWidget);
      expect(find.text('Wheat price target reached'), findsOneWidget);

      // Tap the inbox card -> marks read and pushes SellAdvisorScreen route.
      await tester.tap(find.text('Wheat price target reached'));
      await tester.pumpAndSettle();
      expect(container.read(unreadNotificationCountProvider), 0);
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        AppRoutes.mandiAdvisor,
      );
    },
  );

  for (final lang in [
    AppLanguage.english,
    AppLanguage.urdu,
    AppLanguage.romanUrdu,
  ]) {
    testWidgets(
      'NotificationCenterScreen & NotificationSettingsSheet render cleanly in ${lang.name} at 1.3x scale without overflow',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) => errors.add(details);
        addTearDown(() => FlutterError.onError = prevOnError);

        SharedPreferences.setMockInitialValues({
          AppStorageKeys.preferredLocale: lang.storageCode,
        });
        final prefs = await SharedPreferences.getInstance();
        final fakeNotifs = FakeNotificationService(
          initialPermission: NotificationPermissionState.denied,
        );

        await tester.pumpWidget(
          await _buildTestWidget(
            prefs: prefs,
            fakeNotifs: fakeNotifs,
            language: lang,
            textScale: 1.3,
            home: const NotificationCenterScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(NotificationCenterScreen)),
        );
        await container
            .read(notificationInboxProvider.notifier)
            .addItem(_inboxItem('rtl_1', isSimulated: true));
        await tester.pumpAndSettle();

        // Open settings bottom sheet at 1.3x text scale.
        await tester.tap(
          find.byKey(const ValueKey('notifications_settings_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(NotificationSettingsSheet), findsOneWidget);

        expect(errors, isEmpty);
      },
    );
  }
}
