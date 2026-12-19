import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/data/cloud_sync_service.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/data/background_alert_worker.dart';
import 'features/notifications/presentation/alert_notification_providers.dart';
import 'features/notifications/presentation/notification_service_providers.dart';
import 'features/notifications/presentation/notification_tap_coordinator.dart';
import 'features/notifications/presentation/reminder_sync_providers.dart';
import 'features/scheduler/domain/spray_scheduler_service.dart';
import 'features/weather/domain/weather_forecast.dart';
import 'features/weather/presentation/weather_providers.dart';

/// Root application widget wired to Riverpod state, GoRouter, and l10n.
class FasalGuardApp extends ConsumerStatefulWidget {
  const FasalGuardApp({super.key});

  @override
  ConsumerState<FasalGuardApp> createState() => _FasalGuardAppState();
}

class _FasalGuardAppState extends ConsumerState<FasalGuardApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(notificationTapCoordinatorProvider).start());
    ref.read(reminderSyncCoordinatorProvider).start();
    ref.read(alertNotificationCoordinatorProvider).start();
    unawaited(BackgroundCheckScheduler.initializeAndRegisterPeriodic());
    Future.microtask(() async {
      await ref.read(cloudSyncControllerProvider.notifier).syncForCurrentUser();
      await _evaluateAlerts();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(notificationPermissionProvider.notifier).refresh());
      unawaited(ref.read(reminderSyncCoordinatorProvider).syncNow());
      unawaited(_evaluateAlerts());
    }
  }

  Future<void> _evaluateAlerts() async {
    if (!mounted) return;
    await ref.read(alertNotificationCoordinatorProvider).evaluateOnAppActive();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final appLanguage = ref.watch(localeControllerProvider);
    ref.watch(cloudSyncControllerProvider);
    ref.watch(notificationTapCoordinatorProvider);
    ref.watch(reminderSyncCoordinatorProvider);
    ref.watch(alertNotificationCoordinatorProvider);
    ref.listen<AsyncValue<WeatherForecast>>(
      effectiveWeatherForecastProvider,
      (_, next) {
        if (next.hasValue) {
          ref.read(spraySchedulerServiceProvider).evaluateReschedules();
        }
      },
    );

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: appLanguage.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(useUrduArabicFont: appLanguage.isUrduArabic),
      builder: (context, child) {
        // Explicit Directionality ensures Roman Urdu (ur_Latn) remains LTR
        // while Arabic-script Urdu (ur) flips cleanly to RTL.
        return Directionality(
          textDirection: appLanguage.isRtl
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
