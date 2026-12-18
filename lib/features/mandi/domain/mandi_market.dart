import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';
import 'mandi_rate.dart';

/// Computes great-circle distance in kilometers using the Haversine formula.
double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  if (lat1 == lat2 && lon1 == lon2) return 0.0;
  const earthRadiusKm = 6371.0;
  final dLat = _degToRad(lat2 - lat1);
  final dLon = _degToRad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_degToRad(lat1)) *
          math.cos(_degToRad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

double _degToRad(double degrees) => degrees * (math.pi / 180.0);

/// Demo market location record backed by `assets/data/mandi_markets.json`.
@immutable
class MandiMarket {
  const MandiMarket({
    required this.id,
    required this.cityId,
    required this.names,
    this.isDemo = true,
  });

  factory MandiMarket.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const DataUnavailable(
        'Missing mandi market id',
        entity: 'mandi_market',
      );
    }
    final id = rawId.trim();

    final rawCityId = json['cityId'];
    if (rawCityId is! String || rawCityId.trim().isEmpty) {
      throw DataUnavailable(
        'Missing cityId for mandi market $id',
        entity: 'mandi_market',
        id: id,
      );
    }

    final names = LocalizedText.fromJson(
      json['names'],
      entity: 'mandi_market',
      id: id,
    );

    return MandiMarket(
      id: id,
      cityId: rawCityId.trim(),
      names: names,
      isDemo: true,
    );
  }

  final String id;
  final String cityId;
  final LocalizedText names;
  final bool isDemo;
}

/// A mandi market paired with its distance from a reference city.
@immutable
class NearestMandiMarket {
  const NearestMandiMarket({required this.market, required this.distanceKm});

  final MandiMarket market;
  final double distanceKm;
}

/// Snapshot combining a market, its current crop rate, and distance from base city.
@immutable
class MandiMarketRate {
  const MandiMarketRate({
    required this.market,
    required this.rate,
    required this.distanceKm,
  });

  final MandiMarket market;
  final MandiRate rate;
  final double distanceKm;

  int get pricePerMaund => rate.pricePerMaund;
  double get changePct => rate.changePct;
  bool get isDemo => market.isDemo && rate.isDemo;
}

/// Nearest mandi comparison entry where [rate] is null if no recent price exists.
@immutable
class MandiMarketComparison {
  const MandiMarketComparison({
    required this.market,
    required this.distanceKm,
    this.rate,
  });

  final MandiMarket market;
  final double distanceKm;
  final MandiRate? rate;
}
