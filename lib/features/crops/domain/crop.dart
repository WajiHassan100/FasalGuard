import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';

/// Reference record for a supported agricultural crop.
@immutable
class Crop {
  const Crop({
    required this.id,
    required this.names,
    required this.typicalSeason,
    required this.mandiUnit,
    required this.mandiUnitKg,
    required this.iconKey,
    required this.isDemo,
  });

  factory Crop.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const DataUnavailable('Missing crop id', entity: 'crop');
    }

    final names = LocalizedText.fromJson(
      json['names'],
      entity: 'crop',
      id: id,
      fieldName: 'names',
    );
    final typicalSeason = LocalizedText.fromJson(
      json['typicalSeason'],
      entity: 'crop',
      id: id,
      fieldName: 'typicalSeason',
    );

    final mandiUnit = json['mandiUnit'];
    final mandiUnitKg = json['mandiUnitKg'];
    final iconKey = json['iconKey'];
    final isDemo = json['isDemo'];

    if (mandiUnit is! String || mandiUnit.trim().isEmpty) {
      throw DataUnavailable('Missing mandiUnit', entity: 'crop', id: id);
    }
    if (mandiUnitKg is! int || mandiUnitKg <= 0) {
      throw DataUnavailable('Invalid mandiUnitKg', entity: 'crop', id: id);
    }
    if (iconKey is! String || iconKey.trim().isEmpty) {
      throw DataUnavailable('Missing iconKey', entity: 'crop', id: id);
    }
    if (isDemo != true) {
      throw DataUnavailable('Crop must mark isDemo: true', entity: 'crop', id: id);
    }

    return Crop(
      id: id.trim(),
      names: names,
      typicalSeason: typicalSeason,
      mandiUnit: mandiUnit.trim(),
      mandiUnitKg: mandiUnitKg,
      iconKey: iconKey.trim(),
      isDemo: true,
    );
  }

  final String id;
  final LocalizedText names;
  final LocalizedText typicalSeason;
  final String mandiUnit;
  final int mandiUnitKg;
  final String iconKey;
  final bool isDemo;
}
