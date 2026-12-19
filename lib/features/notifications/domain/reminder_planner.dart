import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../scheduler/domain/spray_task.dart';
import '../../weather/domain/karachi_time.dart';
import 'notification_settings.dart';

/// Timing variant for a spray task reminder.
enum SprayReminderKind {
  eveningBefore,
  windowOpening;

  static SprayReminderKind fromName(String raw) {
    return switch (raw) {
      'eveningBefore' => SprayReminderKind.eveningBefore,
      'windowOpening' => SprayReminderKind.windowOpening,
      _ => throw DataUnavailable(
        'Unknown SprayReminderKind: $raw',
        entity: 'spray_reminder',
      ),
    };
  }
}

/// Immutable planned OS reminder computed from a [SprayTask].
@immutable
class PlannedSprayReminder {
  const PlannedSprayReminder({
    required this.id,
    required this.taskId,
    required this.kind,
    required this.scheduledAtUtc,
    required this.dayKey,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String taskId;
  final SprayReminderKind kind;
  final DateTime scheduledAtUtc;
  final String dayKey;
  final String title;
  final String body;
  final String payload;

  String get inboxDedupeKey =>
      'spray_reminder_${taskId}_${kind.name}_$dayKey';
}

/// Local registry record persisted per account to support idempotent cancel/resync
/// and recording fired reminders in the Notification Center once.
@immutable
class TrackedScheduledReminder {
  const TrackedScheduledReminder({
    required this.id,
    required this.taskId,
    required this.kind,
    required this.fireAtUtc,
    required this.recordedAtUtc,
    required this.dayKey,
    required this.title,
    required this.body,
    required this.payload,
  });

  factory TrackedScheduledReminder.fromPlanned(
    PlannedSprayReminder planned, {
    required DateTime recordedAt,
  }) {
    return TrackedScheduledReminder(
      id: planned.id,
      taskId: planned.taskId,
      kind: planned.kind,
      fireAtUtc: planned.scheduledAtUtc.toUtc(),
      recordedAtUtc: recordedAt.toUtc(),
      dayKey: planned.dayKey,
      title: planned.title,
      body: planned.body,
      payload: planned.payload,
    );
  }

  factory TrackedScheduledReminder.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final taskId = json['taskId'];
    final kindRaw = json['kind'];
    final fireRaw = json['fireAtUtc'];
    final recordedRaw = json['recordedAtUtc'];
    final dayKey = json['dayKey'];
    final title = json['title'];
    final body = json['body'];
    final payload = json['payload'];

    if (id is! int ||
        taskId is! String ||
        kindRaw is! String ||
        fireRaw is! String ||
        recordedRaw is! String ||
        dayKey is! String ||
        title is! String ||
        body is! String ||
        payload is! String) {
      throw const DataUnavailable(
        'Malformed tracked reminder record',
        entity: 'spray_reminder',
      );
    }

    final fireAt = DateTime.tryParse(fireRaw);
    final recordedAt = DateTime.tryParse(recordedRaw);
    if (fireAt == null || recordedAt == null) {
      throw const DataUnavailable(
        'Invalid timestamps in tracked reminder record',
        entity: 'spray_reminder',
      );
    }

    return TrackedScheduledReminder(
      id: id,
      taskId: taskId,
      kind: SprayReminderKind.fromName(kindRaw),
      fireAtUtc: fireAt.toUtc(),
      recordedAtUtc: recordedAt.toUtc(),
      dayKey: dayKey,
      title: title,
      body: body,
      payload: payload,
    );
  }

  final int id;
  final String taskId;
  final SprayReminderKind kind;
  final DateTime fireAtUtc;
  final DateTime recordedAtUtc;
  final String dayKey;
  final String title;
  final String body;
  final String payload;

  String get inboxDedupeKey =>
      'spray_reminder_${taskId}_${kind.name}_$dayKey';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'taskId': taskId,
        'kind': kind.name,
        'fireAtUtc': fireAtUtc.toUtc().toIso8601String(),
        'recordedAtUtc': recordedAtUtc.toUtc().toIso8601String(),
        'dayKey': dayKey,
        'title': title,
        'body': body,
        'payload': payload,
      };
}

/// Pure, rule-based planner converting active [SprayTask]s into scheduled local
/// reminders anchored to `Asia/Karachi`. Never includes dosage figures.
abstract final class ReminderPlanner {
  static const int minId = 100000;
  static const int _idMask = 0x3FFFFFFF;

  /// Computes a stable positive 31-bit notification ID per `(taskId, kind)`.
  static int stableNotificationId(String taskId, SprayReminderKind kind) {
    final input = 'spray_reminder:$taskId:${kind.name}';
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return minId + (hash & _idMask);
  }

  static List<PlannedSprayReminder> planForTasks({
    required List<SprayTask> tasks,
    required NotificationSettings settings,
    required DateTime now,
    required AppLanguage language,
    required AppLocalizations l10n,
  }) {
    if (!settings.effectiveSprayRemindersEnabled) {
      return const [];
    }

    final nowUtc = now.toUtc();
    final plans = <PlannedSprayReminder>[];

    for (final task in tasks) {
      if (!_isEligibleStatus(task.status)) continue;

      final dayWall = KarachiTime.wallClock(task.scheduledDate);
      final dayKey =
          '${dayWall.year.toString().padLeft(4, '0')}-'
          '${dayWall.month.toString().padLeft(2, '0')}-'
          '${dayWall.day.toString().padLeft(2, '0')}';

      final subject = _subjectForTask(task, language, l10n);
      final payload = AppRoutes.schedulerPath(taskId: task.id);

      // Reminder A: evening before at 18:00 Asia/Karachi.
      if (settings.sprayReminderTiming ==
          SprayReminderTiming.eveningAndMorning) {
        final prevDayWall = dayWall.subtract(const Duration(days: 1));
        final eveningFireAt = KarachiTime.tzWallDateTime(
          prevDayWall.year,
          prevDayWall.month,
          prevDayWall.day,
          18,
          0,
        ).toUtc();

        if (eveningFireAt.isAfter(nowUtc)) {
          final windowLabel = task.window == SprayWindowSlot.morning
              ? l10n.notificationsWindowMorning
              : l10n.notificationsWindowEvening;
          plans.add(
            PlannedSprayReminder(
              id: stableNotificationId(
                task.id,
                SprayReminderKind.eveningBefore,
              ),
              taskId: task.id,
              kind: SprayReminderKind.eveningBefore,
              scheduledAtUtc: eveningFireAt,
              dayKey: dayKey,
              title: l10n.notificationsReminderEveningTitle(subject),
              body: l10n.notificationsReminderEveningBody(windowLabel),
              payload: payload,
            ),
          );
        }
      }

      // Reminder B: 30 minutes before window opens on D.
      final windowOpenTz = KarachiTime.tzWallDateTime(
        dayWall.year,
        dayWall.month,
        dayWall.day,
        task.window.startHour,
        0,
      );
      final openingReminderAt =
          windowOpenTz.subtract(const Duration(minutes: 30)).toUtc();
      if (openingReminderAt.isAfter(nowUtc)) {
        final timeText = KarachiTime.formatWallClock12h(windowOpenTz.toUtc());
        plans.add(
          PlannedSprayReminder(
            id: stableNotificationId(task.id, SprayReminderKind.windowOpening),
            taskId: task.id,
            kind: SprayReminderKind.windowOpening,
            scheduledAtUtc: openingReminderAt,
            dayKey: dayKey,
            title: l10n.notificationsReminderTodayTitle(timeText),
            body: l10n.notificationsReminderTodayBody(subject),
            payload: payload,
          ),
        );
      }
    }

    plans.sort((a, b) => a.scheduledAtUtc.compareTo(b.scheduledAtUtc));
    return List<PlannedSprayReminder>.unmodifiable(plans);
  }

  static bool _isEligibleStatus(SprayTaskStatus status) =>
      status == SprayTaskStatus.scheduled ||
      status == SprayTaskStatus.rescheduled;

  static String _subjectForTask(
    SprayTask task,
    AppLanguage language,
    AppLocalizations l10n,
  ) {
    final cropName = MandiFormatters.fallbackCropName(
      task.cropId,
      l10n,
      language,
    );
    final productName = task.medicine?.productName?.resolve(language).trim();
    if (productName != null && productName.isNotEmpty) {
      return '$productName ($cropName)';
    }
    final ingredient = task.medicine?.activeIngredient?.trim();
    if (ingredient != null && ingredient.isNotEmpty) {
      return '$ingredient ($cropName)';
    }
    return cropName;
  }
}
