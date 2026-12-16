import 'package:flutter/foundation.dart';

import 'pakistan_cities.dart';

/// Farmer profile persisted locally and reused across weather, mandi, and agent features.
@immutable
class FarmProfile {
  const FarmProfile({
    required this.fullName,
    required this.cityId,
    required this.landAcres,
    required this.crops,
    required this.createdAt,
  });

  factory FarmProfile.fromJson(Map<String, dynamic> json) {
    final cropsRaw = json['crops'];
    final cropsList = cropsRaw is List
        ? cropsRaw.whereType<String>().toList(growable: false)
        : const <String>[];
    final createdAtRaw = json['createdAt'] as String?;

    return FarmProfile(
      fullName: json['fullName'] as String? ?? '',
      cityId: json['cityId'] as String? ?? '',
      landAcres: (json['landAcres'] as num?)?.toDouble() ?? minLandAcres,
      crops: cropsList,
      createdAt: (createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static const int minNameLength = 2;
  static const int maxNameLength = 60;
  static const double minLandAcres = 0.5;
  static const double maxLandAcres = 500.0;
  static const double landAcresStep = 0.5;

  final String fullName;
  final String cityId;
  final double landAcres;
  final List<String> crops;
  final DateTime createdAt;

  static bool isValidName(String value) {
    final trimmed = value.trim();
    return trimmed.length >= minNameLength && trimmed.length <= maxNameLength;
  }

  static bool isValidLandAcres(double value) {
    return !value.isNaN && value >= minLandAcres && value <= maxLandAcres;
  }

  bool get isComplete =>
      isValidName(fullName) &&
      PakistanCities.findById(cityId) != null &&
      isValidLandAcres(landAcres) &&
      crops.isNotEmpty;

  FarmProfile copyWith({
    String? fullName,
    String? cityId,
    double? landAcres,
    List<String>? crops,
    DateTime? createdAt,
  }) {
    return FarmProfile(
      fullName: fullName ?? this.fullName,
      cityId: cityId ?? this.cityId,
      landAcres: landAcres ?? this.landAcres,
      crops: crops ?? this.crops,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fullName': fullName,
      'cityId': cityId,
      'landAcres': landAcres,
      'crops': crops,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
