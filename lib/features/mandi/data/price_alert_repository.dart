import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/price_alert.dart';

/// Persistence contract for farmer target price alerts.
abstract interface class PriceAlertRepository {
  Future<List<PriceAlert>> getAll();
  Future<void> saveAll(List<PriceAlert> alerts);
}

/// [SharedPreferences] JSON-backed implementation of [PriceAlertRepository].
class SharedPreferencesPriceAlertRepository implements PriceAlertRepository {
  SharedPreferencesPriceAlertRepository(
    this._prefs, {
    this.storageKey = AppStorageKeys.priceAlerts,
  });

  final SharedPreferences? _prefs;
  final String storageKey;
  List<PriceAlert> _memoryFallback = const [];

  /// Synchronously reads cached alerts when [SharedPreferences] is preloaded.
  List<PriceAlert> readSync() {
    final prefs = _prefs;
    if (prefs == null) return _memoryFallback;

    final raw = prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      final alerts = <PriceAlert>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          alerts.add(PriceAlert.fromJson(entry));
        }
      }
      alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return List<PriceAlert>.unmodifiable(alerts);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<PriceAlert>> getAll() async => readSync();

  @override
  Future<void> saveAll(List<PriceAlert> alerts) async {
    final sorted = List<PriceAlert>.of(alerts)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final unmodifiable = List<PriceAlert>.unmodifiable(sorted);
    _memoryFallback = unmodifiable;

    final prefs = _prefs;
    if (prefs == null) return;
    final payload = jsonEncode(unmodifiable.map((a) => a.toJson()).toList());
    await prefs.setString(storageKey, payload);
  }
}
