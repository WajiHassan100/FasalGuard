import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../domain/reschedule_event.dart';
import '../domain/spray_task.dart';
import 'scheduler_firestore_mappers.dart';
import 'spray_schedule_repository.dart';

/// Cloud Firestore implementation of [SprayScheduleRepository] under `users/{uid}`.
///
/// Updates cached state optimistically, caps reschedule logs at 20 entries with
/// server/cache cleanup, and executes Firestore writes without blocking offline UI.
class FirestoreSprayScheduleRepository implements SprayScheduleRepository {
  FirestoreSprayScheduleRepository({
    required this.firestore,
    required this.readUid,
  });

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final UidScopeTracker _uidScope = UidScopeTracker();

  List<SprayTask> _cachedTasks = const <SprayTask>[];
  List<RescheduleEvent> _cachedEvents = const <RescheduleEvent>[];
  final Set<String> _knownTaskIds = <String>{};
  final Set<String> _knownEventIds = <String>{};
  int _tasksEpoch = 0;
  int _eventsEpoch = 0;
  int _inFlightTaskWrites = 0;
  int _inFlightEventWrites = 0;

  void resetCache() {
    _tasksEpoch += 1;
    _eventsEpoch += 1;
    _inFlightTaskWrites = 0;
    _inFlightEventWrites = 0;
    _cachedTasks = const <SprayTask>[];
    _cachedEvents = const <RescheduleEvent>[];
    _knownTaskIds.clear();
    _knownEventIds.clear();
  }

  void _syncScope() {
    if (_uidScope.didChange(readUid())) {
      resetCache();
    }
  }

  static int compareTasks(SprayTask a, SprayTask b) {
    final dateCmp = a.scheduledDate.compareTo(b.scheduledDate);
    if (dateCmp != 0) return dateCmp;
    final winCmp = a.window.index.compareTo(b.window.index);
    if (winCmp != 0) return winCmp;
    return b.createdAt.compareTo(a.createdAt);
  }

  String _requireUid(String operation) {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      throw NotSignedIn(operation);
    }
    return uid;
  }

  @override
  Future<List<SprayTask>> getTasks() async {
    _syncScope();
    final uid = _requireUid('scheduler.getTasks');
    if (_inFlightTaskWrites > 0) {
      return _cachedTasks;
    }

    final startEpoch = _tasksEpoch;
    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore.collection(FirestorePaths.sprayTasks(uid)),
    );

    if (startEpoch != _tasksEpoch) {
      return _cachedTasks;
    }

    final loaded = <SprayTask>[];
    final seenIds = <String>{};
    for (final doc in snap.docs) {
      seenIds.add(doc.id);
      final parsed = SchedulerFirestoreMappers.taskFromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null) {
        loaded.add(parsed);
      }
    }
    loaded.sort(compareTasks);

    _knownTaskIds
      ..clear()
      ..addAll(seenIds);
    _cachedTasks = List<SprayTask>.unmodifiable(loaded);
    return _cachedTasks;
  }

  @override
  Future<void> saveTasks(List<SprayTask> tasks) async {
    final uid = _requireUid('scheduler.saveTasks');
    _tasksEpoch += 1;

    final sorted = List<SprayTask>.of(tasks)..sort(compareTasks);
    final unmodifiable = List<SprayTask>.unmodifiable(sorted);
    final nextIds = unmodifiable.map((t) => t.id).toSet();
    final idsToDelete = _knownTaskIds.difference(nextIds).toList(growable: false);

    _cachedTasks = unmodifiable;
    _knownTaskIds
      ..clear()
      ..addAll(nextIds);

    _inFlightTaskWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await _commitTaskDiffs(
            uid: uid,
            tasks: unmodifiable,
            idsToDelete: idsToDelete,
          );
        } finally {
          _inFlightTaskWrites =
              _inFlightTaskWrites > 0 ? _inFlightTaskWrites - 1 : 0;
        }
      },
      label: 'scheduler.saveTasks',
    );
  }

  Future<void> _commitTaskDiffs({
    required String uid,
    required List<SprayTask> tasks,
    required List<String> idsToDelete,
  }) async {
    final collection = firestore.collection(FirestorePaths.sprayTasks(uid));
    final operations = <void Function(WriteBatch batch)>[
      for (final task in tasks)
        (batch) => batch.set(
          collection.doc(task.id),
          SchedulerFirestoreMappers.taskToFirestore(task),
        ),
      for (final id in idsToDelete)
        (batch) => batch.delete(collection.doc(id)),
    ];

    for (var i = 0; i < operations.length; i += 450) {
      final batch = firestore.batch();
      final end =
          (i + 450 < operations.length) ? i + 450 : operations.length;
      for (var j = i; j < end; j++) {
        operations[j](batch);
      }
      await batch.commit();
    }
  }

  @override
  Future<List<RescheduleEvent>> getRescheduleEvents() async {
    _syncScope();
    final uid = _requireUid('scheduler.getRescheduleEvents');
    if (_inFlightEventWrites > 0) {
      return _cachedEvents;
    }

    final startEpoch = _eventsEpoch;
    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore.collection(FirestorePaths.rescheduleEvents(uid)),
    );

    if (startEpoch != _eventsEpoch) {
      return _cachedEvents;
    }

    final loaded = <RescheduleEvent>[];
    final seenIds = <String>{};
    for (final doc in snap.docs) {
      seenIds.add(doc.id);
      final parsed = SchedulerFirestoreMappers.eventFromFirestore(doc.data());
      if (parsed != null) {
        loaded.add(parsed);
      }
    }
    loaded.sort((a, b) => b.at.compareTo(a.at));

    _knownEventIds
      ..clear()
      ..addAll(seenIds);
    _cachedEvents = List<RescheduleEvent>.unmodifiable(
      loaded.take(RescheduleEvent.maxLogEntries),
    );
    return _cachedEvents;
  }

  @override
  Future<void> saveRescheduleEvents(List<RescheduleEvent> events) async {
    final uid = _requireUid('scheduler.saveRescheduleEvents');
    _eventsEpoch += 1;

    final sorted = List<RescheduleEvent>.of(events)
      ..sort((a, b) => b.at.compareTo(a.at));
    final bounded = List<RescheduleEvent>.unmodifiable(
      sorted.take(RescheduleEvent.maxLogEntries),
    );

    final nextById = <String, RescheduleEvent>{
      for (final event in bounded)
        SchedulerFirestoreMappers.eventDocumentId(event): event,
    };
    final idsToDelete = _knownEventIds
        .where((id) => !nextById.containsKey(id))
        .toList(growable: false);

    _cachedEvents = bounded;
    _knownEventIds
      ..clear()
      ..addAll(nextById.keys);

    _inFlightEventWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          final col = firestore.collection(FirestorePaths.rescheduleEvents(uid));
          final batch = firestore.batch();
          for (final entry in nextById.entries) {
            batch.set(
              col.doc(entry.key),
              SchedulerFirestoreMappers.eventToFirestore(entry.value),
            );
          }
          for (final id in idsToDelete) {
            batch.delete(col.doc(id));
          }
          await batch.commit();
        } finally {
          _inFlightEventWrites =
              _inFlightEventWrites > 0 ? _inFlightEventWrites - 1 : 0;
        }
      },
      label: 'scheduler.saveRescheduleEvents',
    );
  }
}
