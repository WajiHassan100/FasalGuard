import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_origin.dart';

/// Session-cached loader for small Cloud Firestore catalog collections with
/// 6-second server-first fetch, cache fallback, and bundled JSON fallback.
class FirestoreCatalogLoader<T> {
  FirestoreCatalogLoader({
    required this.firestore,
    required this.collectionPath,
    required this.fromFirestore,
    required this.loadBundledFallback,
    this.preferences,
    this.cacheTimestampKey,
    DateTime Function()? now,
    this.onOriginResolved,
    this.serverTimeout = const Duration(seconds: 6),
  }) : _now = now ?? DateTime.now;

  final FirebaseFirestore firestore;
  final String collectionPath;
  final T? Function(Map<String, dynamic> data, String docId) fromFirestore;
  final Future<List<T>> Function() loadBundledFallback;
  final SharedPreferences? preferences;
  final String? cacheTimestampKey;
  final DateTime Function() _now;
  final void Function(DataOrigin origin)? onOriginResolved;
  final Duration serverTimeout;

  List<T>? _memoryCache;
  DataOrigin _origin = const DataOrigin.bundled();
  Future<List<T>>? _inFlight;

  DataOrigin get currentOrigin => _origin;

  void invalidate() {
    _memoryCache = null;
    _inFlight = null;
  }

  Future<List<T>> loadAll({bool forceRefresh = false}) {
    if (!forceRefresh && _memoryCache != null) {
      return Future<List<T>>.value(_memoryCache!);
    }
    if (!forceRefresh && _inFlight != null) {
      return _inFlight!;
    }
    final future = _fetch();
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
    return future;
  }

  Future<List<T>> _fetch() async {
    final collection = firestore.collection(collectionPath);

    try {
      final snapshot = await collection.get().timeout(serverTimeout);
      final parsed = _parseSnapshot(snapshot);
      if (parsed.isNotEmpty) {
        final origin = _resolveOriginFromMetadata(snapshot.metadata.isFromCache);
        return await _commitResult(parsed, origin);
      }
    } on TimeoutException {
      final cached = await _tryReadCache(collection);
      if (cached != null) return cached;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('[CatalogLoader] $collectionPath network/cache err: ${e.code}');
      }
      final cached = await _tryReadCache(collection);
      if (cached != null) return cached;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[CatalogLoader] $collectionPath unexpected err: $e');
      }
    }

    final bundled = await loadBundledFallback();
    return _commitResult(
      List<T>.unmodifiable(bundled),
      const DataOrigin.bundled(),
    );
  }

  Future<List<T>?> _tryReadCache(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    try {
      final cachedSnapshot =
          await collection.get(const GetOptions(source: Source.cache));
      final parsed = _parseSnapshot(cachedSnapshot);
      if (parsed.isEmpty) return null;
      return await _commitResult(
        parsed,
        DataOrigin(
          type: DataOriginType.cached,
          updatedAt: _readStoredTimestamp(),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  List<T> _parseSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final items = <T>[];
    for (final doc in snapshot.docs) {
      final parsed = fromFirestore(doc.data(), doc.id);
      if (parsed != null) {
        items.add(parsed);
      }
    }
    return List<T>.unmodifiable(items);
  }

  DataOrigin _resolveOriginFromMetadata(bool isFromCache) {
    if (!isFromCache) {
      final fetchedAt = _now();
      _persistTimestamp(fetchedAt);
      return DataOrigin(type: DataOriginType.live, updatedAt: fetchedAt);
    }
    return DataOrigin(
      type: DataOriginType.cached,
      updatedAt: _readStoredTimestamp(),
    );
  }

  DateTime? _readStoredTimestamp() {
    final key = cacheTimestampKey;
    final prefs = preferences;
    if (key == null || prefs == null) return null;
    final raw = prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  void _persistTimestamp(DateTime instant) {
    final key = cacheTimestampKey;
    final prefs = preferences;
    if (key == null || prefs == null) return;
    unawaited(prefs.setString(key, instant.toUtc().toIso8601String()));
  }

  Future<List<T>> _commitResult(List<T> items, DataOrigin origin) async {
    _memoryCache = items;
    _origin = origin;
    // Yield cleanly so build()-triggered Future reads never mutate providers synchronously.
    await Future<void>.value();
    onOriginResolved?.call(origin);
    return items;
  }
}
