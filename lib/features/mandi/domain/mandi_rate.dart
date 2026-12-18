import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../profile/domain/pakistan_cities.dart';

/// Seed configuration per crop used by the deterministic mandi price generator.
@immutable
class MandiSeedItem {
  const MandiSeedItem({
    required this.cropId,
    required this.basePricePkr,
    required this.volatility,
    required this.trendBias,
    required this.cityMultipliers,
    required this.isDemo,
  });

  factory MandiSeedItem.fromJson(Map<String, dynamic> json) {
    final cropId = json['cropId'];
    if (cropId is! String || cropId.trim().isEmpty) {
      throw const DataUnavailable('Missing mandi cropId', entity: 'mandi_seed');
    }

    final basePrice = json['basePricePkr'];
    if (basePrice is! int || basePrice <= 0) {
      throw DataUnavailable(
        'Invalid basePricePkr',
        entity: 'mandi_seed',
        id: cropId,
      );
    }

    final volatility = json['volatility'];
    final trendBias = json['trendBias'];
    if (volatility is! num || volatility < 0 || volatility > 0.20) {
      throw DataUnavailable(
        'Invalid volatility',
        entity: 'mandi_seed',
        id: cropId,
      );
    }
    if (trendBias is! num || trendBias < -0.10 || trendBias > 0.10) {
      throw DataUnavailable(
        'Invalid trendBias',
        entity: 'mandi_seed',
        id: cropId,
      );
    }

    final rawMultipliers = json['cityMultipliers'];
    if (rawMultipliers is! Map<String, dynamic>) {
      throw DataUnavailable(
        'Missing cityMultipliers map',
        entity: 'mandi_seed',
        id: cropId,
      );
    }

    final multipliers = <String, double>{};
    for (final city in PakistanCities.all) {
      final raw = rawMultipliers[city.id];
      if (raw is! num || raw < 0.90 || raw > 1.10) {
        throw DataUnavailable(
          'Missing or invalid multiplier for city ${city.id}',
          entity: 'mandi_seed',
          id: cropId,
        );
      }
      multipliers[city.id] = raw.toDouble();
    }

    if (json['isDemo'] != true) {
      throw DataUnavailable(
        'Mandi seed must mark isDemo: true',
        entity: 'mandi_seed',
        id: cropId,
      );
    }

    return MandiSeedItem(
      cropId: cropId.trim(),
      basePricePkr: basePrice,
      volatility: volatility.toDouble(),
      trendBias: trendBias.toDouble(),
      cityMultipliers: Map<String, double>.unmodifiable(multipliers),
      isDemo: true,
    );
  }

  final String cropId;
  final int basePricePkr;
  final double volatility;
  final double trendBias;
  final Map<String, double> cityMultipliers;
  final bool isDemo;
}

/// Origin channel of a stored mandi rate record.
enum MandiPriceSource {
  adminManual('admin_manual'),
  demoGenerator('demo_generator'),
  amisImport('amis_import');

  const MandiPriceSource(this.id);

  final String id;

  static MandiPriceSource? tryFromId(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    for (final value in values) {
      if (value.id == trimmed) return value;
    }
    return null;
  }
}

/// Raw daily price document stored under `mandi_prices/{cropId}_{cityId}_{yyyy-MM-dd}`.
@immutable
class MandiPriceEntry {
  const MandiPriceEntry({
    required this.cropId,
    required this.cityId,
    required this.date,
    required this.pricePerMaund,
    required this.source,
    required this.isDemo,
    required this.enteredAt,
    this.sourceNote,
  });

  final String cropId;
  final String cityId;
  final String date;
  final int pricePerMaund;
  final MandiPriceSource source;
  final String? sourceNote;
  final bool isDemo;
  final DateTime enteredAt;

  String get docId => '${cropId}_${cityId}_$date';
}

/// Daily market price snapshot for a `(cropId, cityId)` pair.
@immutable
class MandiRate {
  const MandiRate({
    required this.cropId,
    required this.cityId,
    required this.pricePerMaund,
    required this.asOf,
    required this.changePct,
    required this.isDemo,
    this.isSimulatedSpike = false,
    this.source = MandiPriceSource.demoGenerator,
    this.sourceNote,
    this.isStale = false,
  });

  final String cropId;
  final String cityId;
  final int pricePerMaund;
  final DateTime asOf;
  final double changePct;
  final bool isDemo;
  final bool isSimulatedSpike;
  final MandiPriceSource source;
  final String? sourceNote;
  final bool isStale;
}

/// One historical day point inside [MandiHistory].
@immutable
class MandiHistoryPoint {
  const MandiHistoryPoint({
    required this.date,
    required this.pricePerMaund,
    required this.isDemo,
    this.isSimulatedSpike = false,
    this.source = MandiPriceSource.demoGenerator,
    this.sourceNote,
  });

  final DateTime date;
  final int pricePerMaund;
  final bool isDemo;
  final bool isSimulatedSpike;
  final MandiPriceSource source;
  final String? sourceNote;
}

/// Multi-day historical price series for a `(cropId, cityId)` pair.
@immutable
class MandiHistory {
  MandiHistory({
    required this.cropId,
    required this.cityId,
    required this.points,
    required this.isDemo,
    DateTime? asOf,
    this.isStale = false,
    bool? includesDemo,
  })  : asOf = asOf ?? (points.isNotEmpty ? points.last.date : null),
        includesDemo =
            includesDemo ?? (isDemo || points.any((point) => point.isDemo));

  final String cropId;
  final String cityId;
  final List<MandiHistoryPoint> points;
  final bool isDemo;
  final DateTime? asOf;
  final bool isStale;
  final bool includesDemo;
}
