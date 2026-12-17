import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/spray_task.dart';

/// Persistence contract for scheduled spray tasks.
abstract interface class SprayScheduleRepository {
  Future<List<SprayTask>> getTasks();
  Future<void> saveTasks(List<SprayTask> tasks);
}

/// [SharedPreferences] JSON-backed implementation of [SprayScheduleRepository].
class SharedPreferencesSprayScheduleRepository
    implements SprayScheduleRepository {
  SharedPreferencesSprayScheduleRepository(
    this._prefs, {
    this.tasksStorageKey = AppStorageKeys.sprayTasks,
  });

  final SharedPreferences? _prefs;
  final String tasksStorageKey;
  List<SprayTask> _memoryTasks = const [];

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
}
