import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../domain/reschedule_event.dart';
import '../domain/spray_task.dart';

/// Defensive Firestore mappers for [SprayTask] and [RescheduleEvent].
abstract final class SchedulerFirestoreMappers {
  SchedulerFirestoreMappers._();

  static String eventDocumentId(RescheduleEvent event) {
    final safeTaskId = event.taskId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 're_${event.at.toUtc().microsecondsSinceEpoch}_$safeTaskId';
  }

  static Map<String, dynamic> taskToFirestore(SprayTask task) {
    return <String, dynamic>{
      'id': task.id,
      'cropId': task.cropId,
      if (task.diseaseId != null) 'diseaseId': task.diseaseId,
      if (task.productId != null) 'productId': task.productId,
      if (task.medicine != null) 'medicine': task.medicine!.toJson(),
      if (task.dosage != null) 'dosage': task.dosage!.toJson(),
      'acres': task.acres,
      'scheduledDate': Timestamp.fromDate(task.scheduledDate.toUtc()),
      'window': task.window.name,
      'status': task.status.name,
      'originalDate': Timestamp.fromDate(task.originalDate.toUtc()),
      'rescheduleCount': task.rescheduleCount,
      if (task.lastRescheduleReason != null)
        'lastRescheduleReason': task.lastRescheduleReason!.name,
      'createdBy': task.createdBy.name,
      if (task.agentReason != null)
        'agentReason': FirestoreSyncHelper.boundedString(task.agentReason!, 500),
      'createdAt': Timestamp.fromDate(task.createdAt.toUtc()),
      if (task.completedAt != null)
        'completedAt': Timestamp.fromDate(task.completedAt!.toUtc()),
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static SprayTask? taskFromFirestore(
    Map<String, dynamic> raw, {
    String? documentId,
  }) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final id = (raw['id'] as String?) ?? documentId;
      final scheduled = FirestoreSyncHelper.parseDateTime(raw['scheduledDate']);
      final original = FirestoreSyncHelper.parseDateTime(raw['originalDate']);
      final createdAt = FirestoreSyncHelper.parseDateTime(raw['createdAt']);
      final completedAt = FirestoreSyncHelper.parseDateTime(raw['completedAt']);

      if (id == null ||
          id.trim().isEmpty ||
          scheduled == null ||
          original == null ||
          createdAt == null) {
        return null;
      }

      final normalized = <String, dynamic>{
        ...raw,
        'id': id.trim(),
        'scheduledDate': scheduled.toUtc().toIso8601String(),
        'originalDate': original.toUtc().toIso8601String(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (completedAt != null)
          'completedAt': completedAt.toUtc().toIso8601String(),
      };
      return SprayTask.fromJson(normalized);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt SprayTask: $e');
      }
      return null;
    }
  }

  static Map<String, dynamic> eventToFirestore(RescheduleEvent event) {
    return <String, dynamic>{
      'taskId': event.taskId,
      'cropId': event.cropId,
      'oldDate': Timestamp.fromDate(event.oldDate.toUtc()),
      'newDate': Timestamp.fromDate(event.newDate.toUtc()),
      'reason': event.reason.name,
      'at': Timestamp.fromDate(event.at.toUtc()),
      'isSimulated': event.isSimulated,
      'schemaVersion': FirestorePaths.schemaVersion,
    };
  }

  static RescheduleEvent? eventFromFirestore(Map<String, dynamic> raw) {
    try {
      if (!FirestoreSyncHelper.isSupportedSchema(raw)) return null;
      final oldDate = FirestoreSyncHelper.parseDateTime(raw['oldDate']);
      final newDate = FirestoreSyncHelper.parseDateTime(raw['newDate']);
      final at = FirestoreSyncHelper.parseDateTime(raw['at']);
      if (oldDate == null || newDate == null || at == null) return null;

      final normalized = <String, dynamic>{
        ...raw,
        'oldDate': oldDate.toUtc().toIso8601String(),
        'newDate': newDate.toUtc().toIso8601String(),
        'at': at.toUtc().toIso8601String(),
      };
      return RescheduleEvent.fromJson(normalized);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMapper] skipped corrupt RescheduleEvent: $e');
      }
      return null;
    }
  }
}
