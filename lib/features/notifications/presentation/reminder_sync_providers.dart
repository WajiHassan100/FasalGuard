import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../scheduler/domain/spray_task.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../data/reminder_sync_service.dart';
import '../data/shared_preferences_notification_inbox_repository.dart';
import '../domain/notification_settings.dart';
import '../domain/reminder_planner.dart';
import 'notification_inbox_provider.dart';
import 'notification_service_providers.dart';
import 'notification_settings_provider.dart';

final reminderSyncServiceProvider = Provider<ReminderSyncService>((ref) {
  return ReminderSyncService(
    notificationService: ref.watch(notificationServiceProvider),
    preferences: ref.watch(sharedPreferencesProvider),
    addInboxItem: (item) =>
        ref.read(notificationInboxProvider.notifier).addItem(item),
    now: ref.watch(notificationNowProvider),
  );
});

/// App-wide coordinator keeping spray reminders synchronized across task edits,
/// scheduler/agent/voice creation, language switches, and account switches.
class ReminderSyncCoordinator {
  ReminderSyncCoordinator(this._ref);

  final Ref _ref;
  bool _started = false;

  void start() {
    if (!_started) {
      _started = true;
    }
    unawaited(syncNow());
  }

  Future<void> syncNow() async {
    if (!_ref.mounted) return;
    final uid = _ref.read(currentUidProvider);
    final tasks = _ref.read(sprayTasksProvider);
    final settings = _ref.read(notificationSettingsProvider);
    final language = _ref.read(localeControllerProvider);
    await _ref.read(reminderSyncServiceProvider).sync(
          uid: uid,
          tasks: tasks,
          settings: settings,
          language: language,
        );
  }

  List<TrackedScheduledReminder> trackedForCurrentUser() {
    final uid = _ref.read(currentUidProvider);
    final scope =
        SharedPreferencesNotificationInboxRepository.scopeKeyForUid(uid);
    return _ref.read(reminderSyncServiceProvider).loadTrackedSync(scope);
  }
}

final reminderSyncCoordinatorProvider = Provider<ReminderSyncCoordinator>((
  ref,
) {
  final coordinator = ReminderSyncCoordinator(ref);
  ref.listen<List<SprayTask>>(sprayTasksProvider, (_, _) {
    unawaited(coordinator.syncNow());
  });
  ref.listen<NotificationSettings>(notificationSettingsProvider, (_, _) {
    unawaited(coordinator.syncNow());
  });
  ref.listen<AppLanguage>(localeControllerProvider, (_, _) {
    unawaited(coordinator.syncNow());
  });
  ref.listen<String?>(currentUidProvider, (_, _) {
    unawaited(coordinator.syncNow());
  });
  return coordinator;
});
