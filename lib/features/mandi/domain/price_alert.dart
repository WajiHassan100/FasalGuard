import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import 'sell_rules.dart';

/// Lifecycle states of a farmer's target mandi price alert.
///
/// Trigger direction is always sell-when `currentPrice >= targetPrice`.
enum PriceAlertStatus {
  active,
  triggered,
  cancelled;

  static PriceAlertStatus fromName(String raw) {
    return switch (raw) {
      'active' => PriceAlertStatus.active,
      'triggered' => PriceAlertStatus.triggered,
      'cancelled' => PriceAlertStatus.cancelled,
      _ => throw DataUnavailable(
        'Unknown PriceAlertStatus: $raw',
        entity: 'price_alert',
      ),
    };
  }
}

/// Validation failure reasons when creating a price alert.
enum PriceAlertValidationError {
  nonPositiveTarget,
  outOfRange,
  maxActiveReached,
}

/// Result returned when creating a price alert.
sealed class CreatePriceAlertResult {
  const CreatePriceAlertResult();
}

final class CreatePriceAlertSuccess extends CreatePriceAlertResult {
  const CreatePriceAlertSuccess(this.alert);

  final PriceAlert alert;
}

final class CreatePriceAlertFailure extends CreatePriceAlertResult {
  const CreatePriceAlertFailure(
    this.error, {
    this.minAllowed,
    this.maxAllowed,
  });

  final PriceAlertValidationError error;
  final int? minAllowed;
  final int? maxAllowed;
}

/// Target price alert saved locally on device (`SharedPreferences`).
@immutable
class PriceAlert {
  const PriceAlert({
    required this.id,
    required this.cropId,
    required this.cityId,
    required this.targetPrice,
    required this.createdAt,
    required this.status,
    this.triggeredAt,
    this.triggeredPrice,
  });

  factory PriceAlert.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final cropId = json['cropId'];
    final cityId = json['cityId'];
    final targetPrice = json['targetPrice'];
    final createdAtRaw = json['createdAt'];
    final statusRaw = json['status'];

    if (id is! String ||
        id.isEmpty ||
        cropId is! String ||
        cropId.isEmpty ||
        cityId is! String ||
        cityId.isEmpty ||
        targetPrice is! num ||
        createdAtRaw is! String ||
        statusRaw is! String) {
      throw const DataUnavailable(
        'Malformed price alert record',
        entity: 'price_alert',
      );
    }

    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw DataUnavailable(
        'Invalid createdAt on price alert $id',
        entity: 'price_alert',
        id: id,
      );
    }

    final triggeredAtRaw = json['triggeredAt'];
    final triggeredAt = triggeredAtRaw is String
        ? DateTime.tryParse(triggeredAtRaw)
        : null;
    final triggeredPriceRaw = json['triggeredPrice'];
    final triggeredPrice =
        triggeredPriceRaw is num ? triggeredPriceRaw.round() : null;

    return PriceAlert(
      id: id,
      cropId: cropId,
      cityId: cityId,
      targetPrice: targetPrice.round(),
      createdAt: createdAt,
      status: PriceAlertStatus.fromName(statusRaw),
      triggeredAt: triggeredAt,
      triggeredPrice: triggeredPrice,
    );
  }

  final String id;
  final String cropId;
  final String cityId;
  final int targetPrice;
  final DateTime createdAt;
  final PriceAlertStatus status;
  final DateTime? triggeredAt;
  final int? triggeredPrice;

  PriceAlert copyWith({
    PriceAlertStatus? status,
    DateTime? triggeredAt,
    int? triggeredPrice,
  }) {
    return PriceAlert(
      id: id,
      cropId: cropId,
      cityId: cityId,
      targetPrice: targetPrice,
      createdAt: createdAt,
      status: status ?? this.status,
      triggeredAt: triggeredAt ?? this.triggeredAt,
      triggeredPrice: triggeredPrice ?? this.triggeredPrice,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'cropId': cropId,
      'cityId': cityId,
      'targetPrice': targetPrice,
      'createdAt': createdAt.toIso8601String(),
      'status': status.name,
      if (triggeredAt != null) 'triggeredAt': triggeredAt!.toIso8601String(),
      if (triggeredPrice != null) 'triggeredPrice': triggeredPrice,
    };
  }
}

/// Pure validation helper for price alert creation rules.
abstract final class PriceAlertValidator {
  static (int minTarget, int maxTarget) allowedTargetRange(int currentPrice) {
    final minTarget = (currentPrice * SellRules.alertMinRatio).ceil();
    final maxTarget = (currentPrice * SellRules.alertMaxRatio).floor();
    return (minTarget < 1 ? 1 : minTarget, maxTarget < 1 ? 1 : maxTarget);
  }

  static CreatePriceAlertFailure? validateCreate({
    required int targetPrice,
    required int currentPrice,
    required List<PriceAlert> existingAlerts,
  }) {
    if (targetPrice <= 0) {
      return const CreatePriceAlertFailure(
        PriceAlertValidationError.nonPositiveTarget,
      );
    }

    if (currentPrice > 0) {
      final (minAllowed, maxAllowed) = allowedTargetRange(currentPrice);
      if (targetPrice < minAllowed || targetPrice > maxAllowed) {
        return CreatePriceAlertFailure(
          PriceAlertValidationError.outOfRange,
          minAllowed: minAllowed,
          maxAllowed: maxAllowed,
        );
      }
    }

    final activeCount = existingAlerts
        .where((a) => a.status == PriceAlertStatus.active)
        .length;
    if (activeCount >= SellRules.maxActiveAlerts) {
      return const CreatePriceAlertFailure(
        PriceAlertValidationError.maxActiveReached,
      );
    }

    return null;
  }
}
