import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../weather/domain/karachi_time.dart';
import '../data/firestore_spray_schedule_repository.dart';
import '../data/spray_schedule_repository.dart';
import '../domain/reschedule_event.dart';
import '../domain/spray_task.dart';

/// Injectable clock helper for scheduler & 48h alert freshness checks.
final schedulerNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final sprayScheduleRepositoryProvider = Provider<SprayScheduleRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  if (firestore != null) {
    return FirestoreSprayScheduleRepository(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
    );
  }
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesSprayScheduleRepository(prefs);
});

/// Manages planned spray tasks (create, complete, cancel, delete, reschedule).
class SpraySchedulerNotifier extends Notifier<List<SprayTask>> {
  @override
  List<SprayTask> build() {
    final repo = ref.watch(sprayScheduleRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is SharedPreferencesSprayScheduleRepository) {
      return repo.readTasksSync();
    }
    if (uid != null && uid.isNotEmpty) {
      Future.microtask(reload);
    }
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

/// Broadcasts newly recorded [RescheduleEvent] batches (used by M10 alerts).
class RescheduleEventBus {
  final StreamController<List<RescheduleEvent>> _controller =
      StreamController<List<RescheduleEvent>>.broadcast();
  bool _disposed = false;

  Stream<List<RescheduleEvent>> get stream => _controller.stream;

  void emit(List<RescheduleEvent> events) {
    if (_disposed || _controller.isClosed || events.isEmpty) return;
    _controller.add(List<RescheduleEvent>.unmodifiable(events));
  }

  void dispose() {
    _disposed = true;
    _controller.close();
  }
}

final rescheduleEventBusProvider = Provider<RescheduleEventBus>((ref) {
  final bus = RescheduleEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// Stream of auto-rescheduled event batches exposed for M10 notifications.
final rescheduleEventsStreamProvider = Provider<Stream<List<RescheduleEvent>>>(
  (ref) => ref.watch(rescheduleEventBusProvider).stream,
);

/// Broadcasts newly recorded [SprayNeedsAttentionEvent] batches (used by M10).
class SprayNeedsAttentionBus {
  final StreamController<List<SprayNeedsAttentionEvent>> _controller =
      StreamController<List<SprayNeedsAttentionEvent>>.broadcast();
  bool _disposed = false;

  Stream<List<SprayNeedsAttentionEvent>> get stream => _controller.stream;

  void emit(List<SprayNeedsAttentionEvent> events) {
    if (_disposed || _controller.isClosed || events.isEmpty) return;
    _controller.add(List<SprayNeedsAttentionEvent>.unmodifiable(events));
  }

  void dispose() {
    _disposed = true;
    _controller.close();
  }
}

final sprayNeedsAttentionBusProvider = Provider<SprayNeedsAttentionBus>((ref) {
  final bus = SprayNeedsAttentionBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// Stream of sprays that need user attention (max moves or no safe window).
final sprayNeedsAttentionStreamProvider =
    Provider<Stream<List<SprayNeedsAttentionEvent>>>(
      (ref) => ref.watch(sprayNeedsAttentionBusProvider).stream,
    );

/// Manages bounded persistent log of recent spray reschedule events (max 20).
class RescheduleEventsNotifier extends Notifier<List<RescheduleEvent>> {
  @override
  List<RescheduleEvent> build() {
    final repo = ref.watch(sprayScheduleRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is SharedPreferencesSprayScheduleRepository) {
      return repo.readEventsSync();
    }
    if (uid != null && uid.isNotEmpty) {
      Future.microtask(reload);
    }
    return const [];
  }

  Future<void> reload() async {
    final repo = ref.read(sprayScheduleRepositoryProvider);
    final loaded = await repo.getRescheduleEvents();
    if (!ref.mounted) return;
    state = loaded;
  }

  Future<void> appendEvents(List<RescheduleEvent> added) async {
    if (added.isEmpty) return;
    final merged = [...added, ...state]
      ..sort((a, b) => b.at.compareTo(a.at));
    final bounded = List<RescheduleEvent>.unmodifiable(
      merged.take(RescheduleEvent.maxLogEntries),
    );
    state = bounded;
    await ref.read(sprayScheduleRepositoryProvider).saveRescheduleEvents(bounded);
    ref.read(rescheduleEventBusProvider).emit(added);
  }
}

final rescheduleEventsProvider =
    NotifierProvider<RescheduleEventsNotifier, List<RescheduleEvent>>(
      RescheduleEventsNotifier.new,
    );

/// Weather-triggered reschedule events from the last 48 hours for Home alerts.
final recentRescheduleEventsProvider = Provider<List<RescheduleEvent>>((ref) {
  final events = ref.watch(rescheduleEventsProvider);
  final now = ref.watch(schedulerNowProvider)().toUtc();
  final cutoff = now.subtract(const Duration(hours: 48));
  return List<RescheduleEvent>.unmodifiable(
    events.where(
      (e) =>
          e.reason != RescheduleReason.manual && !e.at.toUtc().isBefore(cutoff),
    ),
  );
});
