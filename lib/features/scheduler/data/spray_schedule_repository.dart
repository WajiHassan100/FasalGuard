import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/reschedule_event.dart';
import '../domain/spray_task.dart';

/// Persistence contract for scheduled spray tasks and bounded reschedule log.
abstract interface class SprayScheduleRepository {
  Future<List<SprayTask>> getTasks();
  Future<void> saveTasks(List<SprayTask> tasks);
  Future<List<RescheduleEvent>> getRescheduleEvents();
  Future<void> saveRescheduleEvents(List<RescheduleEvent> events);
}

/// [SharedPreferences] JSON-backed implementation of [SprayScheduleRepository].
class SharedPreferencesSprayScheduleRepository
    implements SprayScheduleRepository {
  SharedPreferencesSprayScheduleRepository(
    this._prefs, {
    this.tasksStorageKey = AppStorageKeys.sprayTasks,
    this.eventsStorageKey = AppStorageKeys.sprayRescheduleLog,
  });

  final SharedPreferences? _prefs;
  final String tasksStorageKey;
  final String eventsStorageKey;
  List<SprayTask> _memoryTasks = const [];
  List<RescheduleEvent> _memoryEvents = const [];

  static int _compareTasks(SprayTask a, SprayTask b) {
    final dateCmp = a.scheduledDate.compareTo(b.scheduledDate);
    if (dateCmp != 0) return dateCmp;
    final winCmp = a.window.index.compareTo(b.window.index);
    if (winCmp != 0) return winCmp;
    return b.createdAt.compareTo(a.createdAt);
  }

  /// Synchronously reads cached tasks when [SharedPreferences] is preloaded.
  List<SprayTask> readTasksSync() {
    final prefs = _prefs;
    if (prefs == null) return _memoryTasks;

    final raw = prefs.getString(tasksStorageKey);
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      final tasks = <SprayTask>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          tasks.add(SprayTask.fromJson(item));
        }
      }
      tasks.sort(_compareTasks);
      return List<SprayTask>.unmodifiable(tasks);
    } catch (_) {
      return const [];
    }
  }

  /// Synchronously reads bounded reschedule events when prefs is preloaded.
  List<RescheduleEvent> readEventsSync() {
    final prefs = _prefs;
    if (prefs == null) return _memoryEvents;

    final raw = prefs.getString(eventsStorageKey);
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      final events = <RescheduleEvent>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          events.add(RescheduleEvent.fromJson(item));
        }
      }
      events.sort((a, b) => b.at.compareTo(a.at));
      return List<RescheduleEvent>.unmodifiable(
        events.take(RescheduleEvent.maxLogEntries),
      );
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<SprayTask>> getTasks() async => readTasksSync();

  @override
  Future<void> saveTasks(List<SprayTask> tasks) async {
    final sorted = List<SprayTask>.of(tasks)..sort(_compareTasks);
    final unmodifiable = List<SprayTask>.unmodifiable(sorted);
    _memoryTasks = unmodifiable;

    final prefs = _prefs;
    if (prefs == null) return;
    final payload = jsonEncode(unmodifiable.map((t) => t.toJson()).toList());
    await prefs.setString(tasksStorageKey, payload);
  }

  @override
  Future<List<RescheduleEvent>> getRescheduleEvents() async =>
      readEventsSync();

  @override
  Future<void> saveRescheduleEvents(List<RescheduleEvent> events) async {
    final sorted = List<RescheduleEvent>.of(events)
      ..sort((a, b) => b.at.compareTo(a.at));
    final bounded = List<RescheduleEvent>.unmodifiable(
      sorted.take(RescheduleEvent.maxLogEntries),
    );
    _memoryEvents = bounded;

    final prefs = _prefs;
    if (prefs == null) return;
    final payload = jsonEncode(bounded.map((e) => e.toJson()).toList());
    await prefs.setString(eventsStorageKey, payload);
  }
}
