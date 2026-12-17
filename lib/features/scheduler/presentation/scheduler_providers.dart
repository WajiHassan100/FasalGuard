import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../../weather/domain/karachi_time.dart';
import '../data/spray_schedule_repository.dart';
import '../domain/spray_task.dart';

final sprayScheduleRepositoryProvider = Provider<SprayScheduleRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesSprayScheduleRepository(prefs);
});

/// Manages planned spray tasks (create, complete, cancel, delete, reschedule).
class SpraySchedulerNotifier extends Notifier<List<SprayTask>> {
  @override
  List<SprayTask> build() {
    final repo = ref.watch(sprayScheduleRepositoryProvider);
    if (repo is SharedPreferencesSprayScheduleRepository) {
      return repo.readTasksSync();
    }
    Future.microtask(reload);
    return const [];
  }

  Future<void> reload() async {
    final repo = ref.read(sprayScheduleRepositoryProvider);
    final loaded = await repo.getTasks();
    if (!ref.mounted) return;
    state = loaded;
  }

  Future<void> addTask(SprayTask task) async {
    final next = List<SprayTask>.unmodifiable([task, ...state]);
    await replaceAll(next);
  }

  Future<void> markCompleted(String id, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    var changed = false;
    final next = state
        .map((task) {
          if (task.id == id && task.status != SprayTaskStatus.completed) {
            changed = true;
            return task.copyWith(
              status: SprayTaskStatus.completed,
              completedAt: timestamp,
            );
          }
          return task;
        })
        .toList(growable: false);
    if (!changed) return;
    await replaceAll(next);
  }

  Future<void> cancelTask(String id) async {
    var changed = false;
    final next = state
        .map((task) {
          if (task.id == id && task.status != SprayTaskStatus.cancelled) {
            changed = true;
            return task.copyWith(status: SprayTaskStatus.cancelled);
          }
          return task;
        })
        .toList(growable: false);
    if (!changed) return;
    await replaceAll(next);
  }

  Future<void> deleteTask(String id) async {
    final next = state.where((t) => t.id != id).toList(growable: false);
    if (next.length == state.length) return;
    await replaceAll(next);
  }

  Future<void> restoreTask(SprayTask task) async {
    if (state.any((t) => t.id == task.id)) {
      final next = state
          .map((t) => t.id == task.id ? task : t)
          .toList(growable: false);
      await replaceAll(next);
      return;
    }
    await addTask(task);
  }

  Future<void> manualReschedule(
    String id, {
    required DateTime newDate,
    required SprayWindowSlot window,
  }) async {
    final targetDay = KarachiTime.karachiDay(newDate);
    var changed = false;
    final next = state
        .map((task) {
          if (task.id == id) {
            changed = true;
            return task.copyWith(
              scheduledDate: targetDay,
              window: window,
              status: SprayTaskStatus.rescheduled,
              lastRescheduleReason: RescheduleReason.manual,
            );
          }
          return task;
        })
        .toList(growable: false);
    if (!changed) return;
    await replaceAll(next);
  }

  Future<void> replaceAll(List<SprayTask> tasks) async {
    final sorted = List<SprayTask>.of(tasks)
      ..sort((a, b) {
        final dateCmp = a.scheduledDate.compareTo(b.scheduledDate);
        if (dateCmp != 0) return dateCmp;
        final winCmp = a.window.index.compareTo(b.window.index);
        if (winCmp != 0) return winCmp;
        return b.createdAt.compareTo(a.createdAt);
      });
    final unmodifiable = List<SprayTask>.unmodifiable(sorted);
    state = unmodifiable;
    await ref.read(sprayScheduleRepositoryProvider).saveTasks(unmodifiable);
  }
}

final sprayTasksProvider =
    NotifierProvider<SpraySchedulerNotifier, List<SprayTask>>(
      SpraySchedulerNotifier.new,
    );
