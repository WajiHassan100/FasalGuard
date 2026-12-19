import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/data_origin.dart';
import '../../../core/data/data_unavailable.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/demo_event_controller.dart';
import '../domain/mandi_market.dart';
import '../domain/mandi_rate.dart';
import '../domain/mandi_repository.dart';
import '../domain/sell_rules.dart';
import 'local_mandi_repository.dart';
import 'mandi_price_firestore_mapper.dart';
import 'mandi_price_query.dart';

/// Cloud Firestore implementation of [MandiRepository].
///
/// Queries `mandi_prices` using document-ID prefix range queries so zero
/// composite indexes are needed, enforces honest staleness (`> 3` Asia/Karachi
/// days), preserves demo/admin attribution, and never fabricates missing prices.
class FirestoreMandiRepository implements MandiRepository {
  FirestoreMandiRepository({
    required this.firestore,
    this.loader = const RootBundleJsonLoader(),
    this.preferences,
    DemoEventStateReader? readDemoEvents,
    this.onOriginResolved,
    DateTime Function()? now,
    this.serverTimeout = const Duration(seconds: 6),
  })  : _readDemoEvents = readDemoEvents ?? _emptyEvents,
        _now = now ?? DateTime.now;

  final FirebaseFirestore firestore;
  final AssetJsonLoader loader;
  final SharedPreferences? preferences;
  final DemoEventStateReader _readDemoEvents;
  final void Function(DataOrigin origin)? onOriginResolved;
  final DateTime Function() _now;
  final Duration serverTimeout;

  /// Calendar-day lookback window queried in ascending order (at most 36 docs).
  static const int lookbackDays = 35;

  List<MandiMarket>? _marketsCache;

  static DemoEventState _emptyEvents() => const DemoEventState();

  static String _formatDay(DateTime day) {
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime _parseDay(String yyyyMmDd) =>
      DateTime.parse('${yyyyMmDd}T00:00:00Z');

  void _validateCropId(String cropId) {
    if (CropType.fromId(cropId) == null || cropId.contains('_')) {
      throw DataUnavailable(
        'Unknown crop id for mandi rates: $cropId',
        entity: 'mandi',
        id: cropId,
      );
    }
  }

  PakistanCity _requireCity(String cityId) {
    final city = PakistanCities.findById(cityId);
    if (city == null || city.id.contains('_')) {
      throw DataUnavailable(
        'Unknown city id for mandi rates: $cityId',
        entity: 'mandi',
        id: cityId,
      );
    }
    return city;
  }

  Future<List<MandiMarket>> _loadMarketsCached() async {
    if (_marketsCache != null) return _marketsCache!;
    final root = await loader.loadObject(LocalMandiRepository.marketsAssetPath);
    final rawItems = DemoDataPolicy.extractItems(
      root,
      assetName: LocalMandiRepository.marketsAssetPath,
    );

    final seenIds = <String>{};
    final seenCities = <String>{};
    final markets = <MandiMarket>[];
    for (final json in rawItems) {
      final market = MandiMarket.fromJson(json);
      if (!seenIds.add(market.id) ||
          PakistanCities.findById(market.cityId) == null ||
          !seenCities.add(market.cityId)) {
        continue;
      }
      markets.add(market);
    }
    _marketsCache = List<MandiMarket>.unmodifiable(markets);
    return _marketsCache!;
  }

  /// Queries `mandi_prices` ascending within `[upperBoundDate - 35d, upperBoundDate]`
  /// and returns valid entries sorted newest-first in Dart (no index required).
  @visibleForTesting
  Future<List<MandiPriceEntry>> queryEntriesNewestFirst(
    String cropId,
    String cityId, {
    required String upperBoundDate,
  }) =>
      _queryEntries(cropId, cityId, upperBoundDate: upperBoundDate);

  Future<List<MandiPriceEntry>> _queryEntries(
    String cropId,
    String cityId, {
    required String upperBoundDate,
  }) async {
    final upperDay = _parseDay(upperBoundDate);
    final lowerBoundDate = _formatDay(
      upperDay.subtract(const Duration(days: lookbackDays)),
    );

    final query = buildMandiPriceRangeQuery(
      firestore,
      cropId: cropId,
      cityId: cityId,
      lowerBoundDate: lowerBoundDate,
      upperBoundDate: upperBoundDate,
    );

    QuerySnapshot<Map<String, dynamic>>? snapshot;
    try {
      snapshot = await query.get().timeout(serverTimeout);
    } on TimeoutException {
      snapshot = await _tryCacheQuery(query);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('[FirestoreMandi] query failed (${e.code}); trying cache');
      }
      snapshot = await _tryCacheQuery(query);
    }

    if (snapshot == null) {
      await _notifyOrigin(
        DataOrigin(
          type: DataOriginType.cached,
          updatedAt: _readStoredTimestamp(),
        ),
      );
      return const [];
    }

    if (snapshot.metadata.isFromCache) {
      await _notifyOrigin(
        DataOrigin(
          type: DataOriginType.cached,
          updatedAt: _readStoredTimestamp(),
        ),
      );
    } else {
      final fetchedAt = _now();
      _persistTimestamp(fetchedAt);
      await _notifyOrigin(
        DataOrigin(type: DataOriginType.live, updatedAt: fetchedAt),
      );
    }

    final entries = <MandiPriceEntry>[];
    for (final doc in snapshot.docs) {
      final parsed = MandiPriceFirestoreMapper.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null &&
          parsed.cropId == cropId &&
          parsed.cityId == cityId &&
          parsed.date.compareTo(lowerBoundDate) >= 0 &&
          parsed.date.compareTo(upperBoundDate) <= 0) {
        entries.add(parsed);
      }
    }
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  Future<QuerySnapshot<Map<String, dynamic>>?> _tryCacheQuery(
    Query<Map<String, dynamic>> query,
  ) async {
    try {
      return await query.get(const GetOptions(source: Source.cache));
    } catch (_) {
      return null;
    }
  }

  DateTime? _readStoredTimestamp() {
    final raw = preferences?.getString(AppStorageKeys.mandiLastLiveFetchAt);
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  void _persistTimestamp(DateTime instant) {
    final prefs = preferences;
    if (prefs == null) return;
    unawaited(
      prefs.setString(
        AppStorageKeys.mandiLastLiveFetchAt,
        instant.toUtc().toIso8601String(),
      ),
    );
  }

  Future<void> _notifyOrigin(DataOrigin origin) async {
    await Future<void>.value();
    onOriginResolved?.call(origin);
  }

  MandiRate _buildRateFromEntries({
    required String cropId,
    required String cityId,
    required List<MandiPriceEntry> entries,
    required DateTime targetKarachiDay,
  }) {
    final latest = entries.first;
    final latestDay = _parseDay(latest.date);
    final ageDays = targetKarachiDay.difference(latestDay).inDays;
    final isStale = ageDays > SellRules.staleAfterDays;

    final previous = entries.length >= 2 ? entries[1] : null;
    final spike = _readDemoEvents().spikeFor(cropId, cityId);
    final effectivePrice = spike?.pricePerMaund ?? latest.pricePerMaund;
    final changePct = (previous != null && previous.pricePerMaund > 0)
        ? ((effectivePrice - previous.pricePerMaund) / previous.pricePerMaund) *
            100.0
        : 0.0;

    return MandiRate(
      cropId: cropId,
      cityId: cityId,
      pricePerMaund: effectivePrice,
      asOf: latestDay,
      changePct: changePct,
      isDemo: spike != null ? true : latest.isDemo,
      isSimulatedSpike: spike != null,
      source: latest.source,
      sourceNote: spike != null ? 'Simulated event' : latest.sourceNote,
      isStale: isStale,
    );
  }

  @override
  Future<MandiRate> getCurrentPrice(
    String cropId,
    String cityId, {
    DateTime? asOf,
  }) async {
    _validateCropId(cropId);
    _requireCity(cityId);

    final targetDay = KarachiTime.karachiDay(asOf ?? _now());
    final targetDateStr = _formatDay(targetDay);
    final entries = await _queryEntries(
      cropId,
      cityId,
      upperBoundDate: targetDateStr,
    );

    if (entries.isEmpty) {
      throw DataUnavailable(
        DataUnavailable.noPriceRecordedReason,
        entity: 'mandi',
        id: '${cropId}_$cityId',
      );
    }

    return _buildRateFromEntries(
      cropId: cropId,
      cityId: cityId,
      entries: entries,
      targetKarachiDay: targetDay,
    );
  }

  @override
  Future<List<MandiRate>> getRates({
    String? cropId,
    String? cityId,
    DateTime? asOf,
  }) async {
    final targetCrops = cropId != null
        ? <String>[cropId]
        : CropType.values.map((c) => c.id).toList(growable: false);
    final targetCities = cityId != null
        ? <String>[cityId]
        : PakistanCities.all.map((c) => c.id).toList(growable: false);

    for (final c in targetCrops) {
      _validateCropId(c);
    }
    for (final ct in targetCities) {
      _requireCity(ct);
    }

    final targetDay = KarachiTime.karachiDay(asOf ?? _now());
    final targetDateStr = _formatDay(targetDay);

    final futures = <Future<MandiRate?>>[];
    for (final cId in targetCrops) {
      for (final ctId in targetCities) {
        futures.add(() async {
          final entries = await _queryEntries(
            cId,
            ctId,
            upperBoundDate: targetDateStr,
          );
          if (entries.isEmpty) return null;
          return _buildRateFromEntries(
            cropId: cId,
            cityId: ctId,
            entries: entries,
            targetKarachiDay: targetDay,
          );
        }());
      }
    }

    final resolved = await Future.wait(futures);
    return List<MandiRate>.unmodifiable(resolved.whereType<MandiRate>());
  }

  @override
  Future<MandiHistory> getHistory(
    String cropId,
    String cityId, {
    int days = 30,
    DateTime? asOf,
  }) async {
    if (days <= 0) {
      throw const DataUnavailable(
        'History days must be positive',
        entity: 'mandi',
      );
    }
    _validateCropId(cropId);
    _requireCity(cityId);

    final targetDay = KarachiTime.karachiDay(asOf ?? _now());
    final targetDateStr = _formatDay(targetDay);
    final windowStart = targetDay.subtract(Duration(days: days - 1));
    final entries = await _queryEntries(
      cropId,
      cityId,
      upperBoundDate: targetDateStr,
    );

    if (entries.isEmpty) {
      throw DataUnavailable(
        DataUnavailable.noPriceRecordedReason,
        entity: 'mandi',
        id: '${cropId}_$cityId',
      );
    }

    final latest = entries.first;
    final latestDay = _parseDay(latest.date);
    final isStale =
        targetDay.difference(latestDay).inDays > SellRules.staleAfterDays;
    final spike = _readDemoEvents().spikeFor(cropId, cityId);

    final points = <MandiHistoryPoint>[];
    for (final entry in entries.reversed) {
      final entryDay = _parseDay(entry.date);
      if (entryDay.isBefore(windowStart) || entryDay.isAfter(targetDay)) {
        continue;
      }
      final isLatestEntry = identical(entry, latest);
      final effectivePrice =
          (isLatestEntry && spike != null) ? spike.pricePerMaund : entry.pricePerMaund;
      final effectiveDemo = (isLatestEntry && spike != null) ? true : entry.isDemo;
      points.add(
        MandiHistoryPoint(
          date: entryDay,
          pricePerMaund: effectivePrice,
          isDemo: effectiveDemo,
          isSimulatedSpike: isLatestEntry && spike != null,
          source: entry.source,
          sourceNote:
              (isLatestEntry && spike != null) ? 'Simulated event' : entry.sourceNote,
        ),
      );
    }

    return MandiHistory(
      cropId: cropId,
      cityId: cityId,
      points: List<MandiHistoryPoint>.unmodifiable(points),
      isDemo: points.any((p) => p.isDemo),
      asOf: latestDay,
      isStale: isStale,
      includesDemo: points.any((p) => p.isDemo) || spike != null,
    );
  }

  @override
  Future<List<MandiMarket>> getMarkets() => _loadMarketsCached();

  @override
  Future<List<NearestMandiMarket>> getNearestMarkets(
    String cityId, {
    int limit = 4,
  }) async {
    final origin = _requireCity(cityId);
    if (limit <= 0) return const [];

    final markets = await _loadMarketsCached();
    final entries = <NearestMandiMarket>[];
    for (final market in markets) {
      final targetCity = _requireCity(market.cityId);
      final distance = market.cityId == origin.id
          ? 0.0
          : haversineKm(
              origin.latitude,
              origin.longitude,
              targetCity.latitude,
              targetCity.longitude,
            );
      entries.add(NearestMandiMarket(market: market, distanceKm: distance));
    }

    entries.sort((a, b) {
      if (a.market.cityId == origin.id && b.market.cityId != origin.id) {
        return -1;
      }
      if (b.market.cityId == origin.id && a.market.cityId != origin.id) {
        return 1;
      }
      final cmp = a.distanceKm.compareTo(b.distanceKm);
      if (cmp != 0) return cmp;
      return a.market.id.compareTo(b.market.id);
    });

    return List<NearestMandiMarket>.unmodifiable(entries.take(limit));
  }

  @override
  Future<List<MandiMarketComparison>> getNearestMarketComparisons(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  }) async {
    _validateCropId(cropId);
    final nearest = await getNearestMarkets(cityId, limit: limit);
    final targetDay = KarachiTime.karachiDay(asOf ?? _now());
    final targetDateStr = _formatDay(targetDay);

    final comparisons = await Future.wait(
      nearest.map((entry) async {
        final records = await _queryEntries(
          cropId,
          entry.market.cityId,
          upperBoundDate: targetDateStr,
        );
        if (records.isEmpty) {
          return MandiMarketComparison(
            market: entry.market,
            distanceKm: entry.distanceKm,
            rate: null,
          );
        }
        final rate = _buildRateFromEntries(
          cropId: cropId,
          cityId: entry.market.cityId,
          entries: records,
          targetKarachiDay: targetDay,
        );
        return MandiMarketComparison(
          market: entry.market,
          distanceKm: entry.distanceKm,
          rate: rate.isStale ? null : rate,
        );
      }),
    );

    return List<MandiMarketComparison>.unmodifiable(comparisons);
  }

  @override
  Future<List<MandiMarketRate>> getMarketRates(
    String cropId,
    String cityId, {
    int limit = 4,
    DateTime? asOf,
  }) async {
    final comparisons = await getNearestMarketComparisons(
      cropId,
      cityId,
      limit: limit,
      asOf: asOf,
    );

    return List<MandiMarketRate>.unmodifiable(
      comparisons.where((c) => c.rate != null).map(
            (c) => MandiMarketRate(
              market: c.market,
              rate: c.rate!,
              distanceKm: c.distanceKm,
            ),
          ),
    );
  }
}
