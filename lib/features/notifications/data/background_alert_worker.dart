import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/firebase_startup_service.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../presentation/alert_notification_providers.dart';
import '../presentation/notification_inbox_provider.dart';
import '../presentation/notification_settings_provider.dart';
import '../presentation/reminder_sync_providers.dart';

/// WorkManager task identifiers and periodic schedule settings.
abstract final class BackgroundAlertTasks {
  static const String periodicUniqueName =
      'fasalguard_periodic_background_check';
  static const String periodicTaskName = 'fasalguardPeriodicAlertCheck';
  static const Duration periodicFrequency = Duration(hours: 6);
  static const Duration workerTimeout = Duration(seconds: 40);
}

/// Top-level background entrypoint executed in Android WorkManager's
/// headless Flutter isolate.
@pragma('vm:entry-point')
void fasalGuardWorkmanagerDispatcher() {
  Workmanager().executeTask((taskName, inputData) {
    return runBackgroundAlertCheck(taskName: taskName);
  });
}

/// Runs the periodic weather-reschedule and price-alert check in a cold
/// isolate by reloading persisted preferences and reusing the shared app
/// repositories, evaluators, and notification dispatchers.
Future<bool> runBackgroundAlertCheck({required String taskName}) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('ur');

    final status = await initializeFirebaseForBackgroundWorker();
    final uid = status.uid;
    if (!status.isInitialized ||
        !status.isAnonymousSignedIn ||
        uid == null ||
        uid.trim().isEmpty) {
      if (kDebugMode) {
        debugPrint('[BackgroundCheck] exited: no signed-in user ($taskName)');
      }
      return true;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final languageChosen =
        prefs.getBool(AppStorageKeys.languageChosen) ?? false;
    if (!languageChosen) {
      if (kDebugMode) {
        debugPrint('[BackgroundCheck] exited: language not chosen');
      }
      return true;
    }

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseStartupStatusProvider.overrideWithValue(status),
      ],
    );

    try {
      await _runWithContainer(container).timeout(
        BackgroundAlertTasks.workerTimeout,
      );
      if (kDebugMode) {
        debugPrint('[BackgroundCheck] completed task=$taskName');
      }
      return true;
    } finally {
      container.dispose();
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[BackgroundCheck] skipped (${e.runtimeType})');
    }
    // Return true so offline/transient failures wait for the next periodic slot
    // instead of spinning background retry loops.
    return true;
  }
}

Future<void> _runWithContainer(ProviderContainer container) async {
  final session = container.read(authSessionProvider);
  if (!session.loggedIn) return;

  await container.read(farmProfileProvider.notifier).reload();
  final profile = container.read(farmProfileProvider);
  if (profile == null || !profile.isComplete) return;

  final settings = container.read(notificationSettingsProvider);
  if (!settings.masterEnabled) return;

  await container.read(sprayTasksProvider.notifier).reload();
  await container.read(rescheduleEventsProvider.notifier).reload();
  await container.read(priceAlertsProvider.notifier).reload();
  await container.read(notificationInboxProvider.future);

  final alertCoordinator = container.read(alertNotificationCoordinatorProvider);
  alertCoordinator.start();
  await alertCoordinator.evaluateOnAppActive();
  await alertCoordinator.flushDispatches();

  await container.read(reminderSyncCoordinatorProvider).syncNow();
}

/// Initializes Android WorkManager and registers the ~6h network-connected check.
abstract final class BackgroundCheckScheduler {
  static bool _initialized = false;

  static Future<void> initializeAndRegisterPeriodic() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      if (!_initialized) {
        await Workmanager().initialize(fasalGuardWorkmanagerDispatcher);
        _initialized = true;
      }
      await Workmanager().registerPeriodicTask(
        BackgroundAlertTasks.periodicUniqueName,
        BackgroundAlertTasks.periodicTaskName,
        frequency: BackgroundAlertTasks.periodicFrequency,
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[BackgroundCheck] schedule skipped (${e.runtimeType})');
      }
    }
  }

  /// Registers a short-delay one-off debug task (debug builds only).
  static Future<void> triggerDebugOneOffCheck() async {
    if (!kDebugMode || kIsWeb || !Platform.isAndroid) return;
    await initializeAndRegisterPeriodic();
    await Workmanager().registerOneOffTask(
      'fasalguard_debug_check_${DateTime.now().millisecondsSinceEpoch}',
      BackgroundAlertTasks.periodicTaskName,
      initialDelay: const Duration(seconds: 5),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }
}
