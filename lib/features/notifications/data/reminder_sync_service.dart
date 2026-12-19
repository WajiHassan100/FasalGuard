import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../scheduler/domain/spray_task.dart';
import '../domain/notification_channel_spec.dart';
import '../domain/notification_inbox_item.dart';
import '../domain/notification_service.dart';
import '../domain/notification_settings.dart';
import '../domain/reminder_planner.dart';
import 'shared_preferences_notification_inbox_repository.dart';

/// Synchronizes planned spray task reminders with [NotificationService],
/// logs fired reminders into the in-app inbox once, and isolates per-account
/// schedules across UID changes.
class ReminderSyncService {
  ReminderSyncService({
    required this.notificationService,
    required this.preferences,
    required this.addInboxItem,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final NotificationService notificationService;
  final SharedPreferences? preferences;
  final Future<bool> Function(NotificationInboxItem item) addInboxItem;
  final DateTime Function() _now;

  String? _activeScopeKey;
  Future<void> _serialQueue = Future<void>.value();

  static String _storageKey(String scopeKey) =>
      '${AppStorageKeys.scheduledRemindersPrefix}$scopeKey';

  /// Serializes sync runs so rapid task/language/account updates never race.
  Future<void> sync({
    required String? uid,
    required List<SprayTask> tasks,
    required NotificationSettings settings,
    required AppLanguage language,
  }) {
    final completerFuture = _serialQueue.then(
      (_) => _runSync(
        uid: uid,
        tasks: tasks,
        settings: settings,
        language: language,
      ),
    );
    _serialQueue = completerFuture.catchError((_) {});
    return completerFuture;
  }

  Future<void> _runSync({
    required String? uid,
    required List<SprayTask> tasks,
    required NotificationSettings settings,
    required AppLanguage language,
  }) async {
    await notificationService.initialize();

    final l10n = lookupAppLocalizations(language.locale);
    final channels = buildNotificationChannelConfigs(l10n);
    await notificationService.syncChannels(channels);

    final nextScope =
        SharedPreferencesNotificationInboxRepository.scopeKeyForUid(uid);
    final currentTime = _now().toUtc();

    if (_activeScopeKey != null && _activeScopeKey != nextScope) {
      await notificationService.cancelAll();
    }
    _activeScopeKey = nextScope;

    final previousTracked = loadTrackedSync(nextScope);
    await _recordNewlyFiredReminders(
      previousTracked: previousTracked,
      nowUtc: currentTime,
    );

    final planned = ReminderPlanner.planForTasks(
      tasks: tasks,
      settings: settings,
      now: currentTime,
      language: language,
      l10n: l10n,
    );

    final desiredIds = planned.map((p) => p.id).toSet();
    for (final prev in previousTracked) {
      if (!desiredIds.contains(prev.id)) {
        await notificationService.cancel(prev.id);
      }
    }

    final sprayChannel = channels.firstWhere(
      (c) => c.id == NotificationChannelIds.sprayReminders,
    );

    for (final item in planned) {
      await notificationService.scheduleInexactAt(
        NotificationDispatchRequest(
          id: item.id,
          channelId: sprayChannel.id,
          channelName: sprayChannel.name,
          channelDescription: sprayChannel.description,
          title: item.title,
          body: item.body,
          payload: item.payload,
          highImportance: false,
        ),
        scheduledAt: item.scheduledAtUtc,
      );
    }

    final nextTracked = planned
        .map(
          (item) => TrackedScheduledReminder.fromPlanned(
            item,
            recordedAt: currentTime,
          ),
        )
        .toList(growable: false);
    await _saveTracked(nextScope, nextTracked);
  }

  /// Writes previously-scheduled reminders into the inbox once their fire time
  /// has arrived without backfilling tasks that were already in the past.
  Future<void> _recordNewlyFiredReminders({
    required List<TrackedScheduledReminder> previousTracked,
    required DateTime nowUtc,
  }) async {
    for (final entry in previousTracked) {
      final wasFutureWhenScheduled = !entry.fireAtUtc.isBefore(
        entry.recordedAtUtc,
      );
      final hasFired = !entry.fireAtUtc.isAfter(nowUtc);
      if (!wasFutureWhenScheduled || !hasFired) continue;

      await addInboxItem(
        NotificationInboxItem(
          id: entry.inboxDedupeKey,
          dedupeKey: entry.inboxDedupeKey,
          type: NotificationInboxType.sprayReminder,
          title: entry.title,
          body: entry.body,
          payload: entry.payload,
          createdAt: entry.fireAtUtc,
        ),
      );
    }
  }

  List<TrackedScheduledReminder> loadTrackedSync(String scopeKey) {
    final prefs = preferences;
    if (prefs == null) return const [];
    final raw = prefs.getString(_storageKey(scopeKey));
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final out = <TrackedScheduledReminder>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          try {
            out.add(TrackedScheduledReminder.fromJson(item));
          } catch (_) {
            // Skip malformed entry cleanly.
          }
        }
      }
      return List<TrackedScheduledReminder>.unmodifiable(out);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveTracked(
    String scopeKey,
    List<TrackedScheduledReminder> items,
  ) async {
    final prefs = preferences;
    if (prefs == null) return;
    if (items.isEmpty) {
      await prefs.remove(_storageKey(scopeKey));
      return;
    }
    final payload = items.map((e) => e.toJson()).toList(growable: false);
    await prefs.setString(_storageKey(scopeKey), jsonEncode(payload));
  }

  /// Clears tracked reminder state for [uid] (e.g. on sign-out).
  Future<void> clearForUid(String? uid) async {
    final scope = SharedPreferencesNotificationInboxRepository.scopeKeyForUid(
      uid,
    );
    await preferences?.remove(_storageKey(scope));
  }
}
