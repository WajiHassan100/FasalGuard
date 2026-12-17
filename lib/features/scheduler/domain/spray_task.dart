import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/domain/spray_advisor.dart';
import '../../weather/domain/spray_rules.dart';

/// Daily spray time slot matching [SprayAdvisor] windows.
enum SprayWindowSlot {
  morning(
    startHour: SprayRules.morningStartHour,
    endHour: SprayRules.morningEndHour,
  ),
  evening(
    startHour: SprayRules.eveningStartHour,
    endHour: SprayRules.eveningEndHour,
  );

  const SprayWindowSlot({
    required this.startHour,
    required this.endHour,
  });

  final int startHour;
  final int endHour;

  SprayWindow toSprayWindow() =>
      SprayWindow(startHour: startHour, endHour: endHour);

  static SprayWindowSlot fromSprayWindow(SprayWindow? window) {
    if (window != null && !window.isMorning) {
      return SprayWindowSlot.evening;
    }
    return SprayWindowSlot.morning;
  }

  static SprayWindowSlot fromName(String raw) {
    return switch (raw) {
      'morning' => SprayWindowSlot.morning,
      'evening' => SprayWindowSlot.evening,
      _ => throw DataUnavailable(
        'Unknown SprayWindowSlot: $raw',
        entity: 'spray_task',
      ),
    };
  }
}

/// Stored lifecycle state of a planned spray task.
///
/// Overdue is derived dynamically when a non-completed/non-cancelled task's
/// [SprayTask.scheduledDate] precedes today's Asia/Karachi calendar day.
enum SprayTaskStatus {
  scheduled,
  rescheduled,
  completed,
  cancelled,
  needsAttention;

  static SprayTaskStatus fromName(String raw) {
    return switch (raw) {
      'scheduled' => SprayTaskStatus.scheduled,
      'rescheduled' => SprayTaskStatus.rescheduled,
      'completed' => SprayTaskStatus.completed,
      'cancelled' => SprayTaskStatus.cancelled,
      'needsAttention' => SprayTaskStatus.needsAttention,
      _ => throw DataUnavailable(
        'Unknown SprayTaskStatus: $raw',
        entity: 'spray_task',
      ),
    };
  }
}

/// Cause recorded whenever a task is moved or flagged as needing attention.
enum RescheduleReason {
  rain,
  wind,
  heat,
  noData,
  manual,
  noSafeDayInForecast;

  static RescheduleReason fromName(String raw) {
    return switch (raw) {
      'rain' => RescheduleReason.rain,
      'wind' => RescheduleReason.wind,
      'heat' => RescheduleReason.heat,
      'noData' => RescheduleReason.noData,
      'manual' => RescheduleReason.manual,
      'noSafeDayInForecast' => RescheduleReason.noSafeDayInForecast,
      _ => throw DataUnavailable(
        'Unknown RescheduleReason: $raw',
        entity: 'spray_task',
      ),
    };
  }
}

/// Creator origin of a planned spray task.
enum SprayTaskSource {
  user,
  agent;

  static SprayTaskSource fromName(String raw) {
    return switch (raw) {
      'user' => SprayTaskSource.user,
      'agent' => SprayTaskSource.agent,
      _ => throw DataUnavailable(
        'Unknown SprayTaskSource: $raw',
        entity: 'spray_task',
      ),
    };
  }
}

/// Medicine metadata snapshotted onto a [SprayTask] at creation time.
@immutable
class SprayMedicineSnapshot {
  const SprayMedicineSnapshot({
    this.activeIngredient,
    this.productName,
  });

  factory SprayMedicineSnapshot.fromJson(Map<String, dynamic> json) {
    final activeRaw = json['activeIngredient'];
    final productRaw = json['productName'];
    return SprayMedicineSnapshot(
      activeIngredient: activeRaw is String && activeRaw.trim().isNotEmpty
          ? activeRaw.trim()
          : null,
      productName: productRaw is Map<String, dynamic>
          ? LocalizedText.fromJson(
              productRaw,
              entity: 'spray_task',
              fieldName: 'productName',
            )
          : null,
    );
  }

  final String? activeIngredient;
  final LocalizedText? productName;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (activeIngredient != null) 'activeIngredient': activeIngredient,
        if (productName != null) 'productName': productName!.toJson(),
      };
}

/// Per-acre dosage values snapshotted from demo seed Treatment at creation.
@immutable
class SprayDosageSnapshot {
  const SprayDosageSnapshot({
    required this.amountPerAcre,
    required this.unit,
    this.waterPerAcreLitres,
    this.applicationIntervalDays,
  });

  factory SprayDosageSnapshot.fromJson(Map<String, dynamic> json) {
    final amount = json['amountPerAcre'];
    final unit = json['unit'];
    if (amount is! num || amount <= 0 || unit is! String || unit.trim().isEmpty) {
      throw const DataUnavailable(
        'Invalid dosage snapshot on spray task',
        entity: 'spray_task',
      );
    }
    final water = json['waterPerAcreLitres'];
    final interval = json['applicationIntervalDays'];
    return SprayDosageSnapshot(
      amountPerAcre: amount.toDouble(),
      unit: unit.trim(),
      waterPerAcreLitres: water is num ? water.toInt() : null,
      applicationIntervalDays: interval is num ? interval.toInt() : null,
    );
  }

  final double amountPerAcre;
  final String unit;
  final int? waterPerAcreLitres;
  final int? applicationIntervalDays;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'amountPerAcre': amountPerAcre,
        'unit': unit,
        if (waterPerAcreLitres != null)
          'waterPerAcreLitres': waterPerAcreLitres,
        if (applicationIntervalDays != null)
          'applicationIntervalDays': applicationIntervalDays,
      };
}

/// Persisted farmer spray plan item with weather-aware reschedule history.
@immutable
class SprayTask {
  const SprayTask({
    required this.id,
    required this.cropId,
    this.diseaseId,
    this.productId,
    this.medicine,
    this.dosage,
    required this.acres,
    required this.scheduledDate,
    required this.window,
    required this.status,
    required this.originalDate,
    this.rescheduleCount = 0,
    this.lastRescheduleReason,
    required this.createdBy,
    this.agentReason,
    required this.createdAt,
    this.completedAt,
  });

  factory SprayTask.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final cropId = json['cropId'];
    final acres = json['acres'];
    final scheduledRaw = json['scheduledDate'];
    final windowRaw = json['window'];
    final statusRaw = json['status'];
    final originalRaw = json['originalDate'];
    final rescheduleCountRaw = json['rescheduleCount'];
    final createdByRaw = json['createdBy'];
    final createdAtRaw = json['createdAt'];

    if (id is! String ||
        id.isEmpty ||
        cropId is! String ||
        cropId.isEmpty ||
        acres is! num ||
        acres <= 0 ||
        scheduledRaw is! String ||
        windowRaw is! String ||
        statusRaw is! String ||
        originalRaw is! String ||
        rescheduleCountRaw is! num ||
        createdByRaw is! String ||
        createdAtRaw is! String) {
      throw const DataUnavailable(
        'Malformed spray task record',
        entity: 'spray_task',
      );
    }

    final scheduled = DateTime.tryParse(scheduledRaw);
    final original = DateTime.tryParse(originalRaw);
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (scheduled == null || original == null || createdAt == null) {
      throw DataUnavailable(
        'Invalid date on spray task $id',
        entity: 'spray_task',
        id: id,
      );
    }

    final medicineRaw = json['medicine'];
    final dosageRaw = json['dosage'];
    final reasonRaw = json['lastRescheduleReason'];
    final completedRaw = json['completedAt'];

    return SprayTask(
      id: id,
      cropId: cropId,
      diseaseId: json['diseaseId'] as String?,
      productId: json['productId'] as String?,
      medicine: medicineRaw is Map<String, dynamic>
          ? SprayMedicineSnapshot.fromJson(medicineRaw)
          : null,
      dosage: dosageRaw is Map<String, dynamic>
          ? SprayDosageSnapshot.fromJson(dosageRaw)
          : null,
      acres: acres.toDouble(),
      scheduledDate: scheduled.toUtc(),
      window: SprayWindowSlot.fromName(windowRaw),
      status: SprayTaskStatus.fromName(statusRaw),
      originalDate: original.toUtc(),
      rescheduleCount: rescheduleCountRaw.toInt(),
      lastRescheduleReason: reasonRaw is String
          ? RescheduleReason.fromName(reasonRaw)
          : null,
      createdBy: SprayTaskSource.fromName(createdByRaw),
      agentReason: json['agentReason'] as String?,
      createdAt: createdAt.toUtc(),
      completedAt: completedRaw is String
          ? DateTime.tryParse(completedRaw)?.toUtc()
          : null,
    );
  }

  final String id;
  final String cropId;
  final String? diseaseId;
  final String? productId;
  final SprayMedicineSnapshot? medicine;
  final SprayDosageSnapshot? dosage;
  final double acres;

  /// Asia/Karachi calendar day normalized via [KarachiTime.karachiDay].
  final DateTime scheduledDate;
  final SprayWindowSlot window;
  final SprayTaskStatus status;

  /// First scheduled date before any auto/manual reschedules.
  final DateTime originalDate;
  final int rescheduleCount;
  final RescheduleReason? lastRescheduleReason;
  final SprayTaskSource createdBy;
  final String? agentReason;
  final DateTime createdAt;
  final DateTime? completedAt;

  bool get isActiveForAutoReschedule =>
      status == SprayTaskStatus.scheduled ||
      status == SprayTaskStatus.rescheduled;

  bool isOverdue(DateTime now) {
    if (status == SprayTaskStatus.completed ||
        status == SprayTaskStatus.cancelled) {
      return false;
    }
    return KarachiTime.karachiDay(scheduledDate).isBefore(
      KarachiTime.karachiDay(now),
    );
  }

  SprayTask copyWith({
    DateTime? scheduledDate,
    SprayWindowSlot? window,
    SprayTaskStatus? status,
    int? rescheduleCount,
    RescheduleReason? lastRescheduleReason,
    DateTime? completedAt,
  }) {
    return SprayTask(
      id: id,
      cropId: cropId,
      diseaseId: diseaseId,
      productId: productId,
      medicine: medicine,
      dosage: dosage,
      acres: acres,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      window: window ?? this.window,
      status: status ?? this.status,
      originalDate: originalDate,
      rescheduleCount: rescheduleCount ?? this.rescheduleCount,
      lastRescheduleReason: lastRescheduleReason ?? this.lastRescheduleReason,
      createdBy: createdBy,
      agentReason: agentReason,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'cropId': cropId,
        if (diseaseId != null) 'diseaseId': diseaseId,
        if (productId != null) 'productId': productId,
        if (medicine != null) 'medicine': medicine!.toJson(),
        if (dosage != null) 'dosage': dosage!.toJson(),
        'acres': acres,
        'scheduledDate': scheduledDate.toUtc().toIso8601String(),
        'window': window.name,
        'status': status.name,
        'originalDate': originalDate.toUtc().toIso8601String(),
        'rescheduleCount': rescheduleCount,
        if (lastRescheduleReason != null)
          'lastRescheduleReason': lastRescheduleReason!.name,
        'createdBy': createdBy.name,
        if (agentReason != null) 'agentReason': agentReason,
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (completedAt != null) 'completedAt': completedAt!.toUtc().toIso8601String(),
      };
}
