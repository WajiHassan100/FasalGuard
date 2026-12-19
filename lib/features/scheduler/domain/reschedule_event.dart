import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import 'spray_task.dart';

/// Persisted log entry emitted whenever a spray task is rescheduled.
@immutable
class RescheduleEvent {
  const RescheduleEvent({
    required this.taskId,
    required this.cropId,
    required this.oldDate,
    required this.newDate,
    required this.reason,
    required this.at,
    this.isSimulated = false,
  });

  static const int maxLogEntries = 20;

  factory RescheduleEvent.fromJson(Map<String, dynamic> json) {
    final taskId = json['taskId'];
    final cropId = json['cropId'];
    final oldRaw = json['oldDate'];
    final newRaw = json['newDate'];
    final reasonRaw = json['reason'];
    final atRaw = json['at'];

    if (taskId is! String ||
        taskId.isEmpty ||
        cropId is! String ||
        cropId.isEmpty ||
        oldRaw is! String ||
        newRaw is! String ||
        reasonRaw is! String ||
        atRaw is! String) {
      throw const DataUnavailable(
        'Malformed reschedule event entry',
        entity: 'reschedule_event',
      );
    }

    final oldDate = DateTime.tryParse(oldRaw);
    final newDate = DateTime.tryParse(newRaw);
    final at = DateTime.tryParse(atRaw);
    if (oldDate == null || newDate == null || at == null) {
      throw const DataUnavailable(
        'Invalid date on reschedule event',
        entity: 'reschedule_event',
      );
    }

    return RescheduleEvent(
      taskId: taskId,
      cropId: cropId,
      oldDate: oldDate.toUtc(),
      newDate: newDate.toUtc(),
      reason: RescheduleReason.fromName(reasonRaw),
      at: at.toUtc(),
      isSimulated: json['isSimulated'] == true,
    );
  }

  final String taskId;
  final String cropId;
  final DateTime oldDate;
  final DateTime newDate;
  final RescheduleReason reason;
  final DateTime at;
  final bool isSimulated;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'taskId': taskId,
        'cropId': cropId,
        'oldDate': oldDate.toUtc().toIso8601String(),
        'newDate': newDate.toUtc().toIso8601String(),
        'reason': reason.name,
        'at': at.toUtc().toIso8601String(),
        'isSimulated': isSimulated,
      };
}

/// Emitted when an active spray task can no longer auto-reschedule cleanly
/// (max auto-reschedules reached or no safe day in the forecast).
@immutable
class SprayNeedsAttentionEvent {
  const SprayNeedsAttentionEvent({
    required this.taskId,
    required this.cropId,
    required this.scheduledDate,
    required this.reason,
    required this.at,
    this.isSimulated = false,
  });

  final String taskId;
  final String cropId;
  final DateTime scheduledDate;
  final RescheduleReason reason;
  final DateTime at;
  final bool isSimulated;
}
