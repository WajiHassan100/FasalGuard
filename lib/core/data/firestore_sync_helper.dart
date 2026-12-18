import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'firestore_paths.dart';

/// Defensive helpers for Firestore timestamps, schema validation, and non-blocking writes.
abstract final class FirestoreSyncHelper {
  FirestoreSyncHelper._();

  static const Duration _readCacheTimeout = Duration(seconds: 3);

  /// Tracks locally initiated Firestore write futures not yet acknowledged.
  static final ValueNotifier<int> pendingLocalWrites = ValueNotifier<int>(0);

  /// Fires a Firestore mutation without blocking offline UI or awaiting server ACK.
  ///
  /// When [onCompleteOrError] is provided it is only notified on completion/failure,
  /// never awaited by the caller.
  static void dispatchNonBlockingWrite(
    Future<void> Function() operation, {
    required String label,
  }) {
    pendingLocalWrites.value = pendingLocalWrites.value + 1;
    unawaited(
      Future<void>.sync(operation).catchError((Object error, StackTrace stack) {
        if (kDebugMode) {
          debugPrint('[FirestoreWrite] error ($label): ${error.runtimeType}');
        }
      }).whenComplete(() {
        final next = pendingLocalWrites.value - 1;
        pendingLocalWrites.value = next < 0 ? 0 : next;
      }),
    );
  }

  /// Reads a document preferring fresh state when online, bounded cleanly so offline
  /// calls resolve quickly from Firestore's local cache.
  static Future<DocumentSnapshot<Map<String, dynamic>>> getDocCacheSafe(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    try {
      return await ref.get().timeout(_readCacheTimeout);
    } on TimeoutException {
      return ref.get(const GetOptions(source: Source.cache));
    }
  }

  /// Reads a query preferring fresh state when online, falling back to cache on timeout.
  static Future<QuerySnapshot<Map<String, dynamic>>> getQueryCacheSafe(
    Query<Map<String, dynamic>> query,
  ) async {
    try {
      return await query.get().timeout(_readCacheTimeout);
    } on TimeoutException {
      return query.get(const GetOptions(source: Source.cache));
    }
  }

  /// Parses a Firestore [Timestamp] or ISO-8601 string into UTC [DateTime].
  static DateTime? parseDateTime(Object? raw) {
    if (raw is Timestamp) {
      return raw.toDate().toUtc();
    }
    if (raw is DateTime) {
      return raw.toUtc();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim())?.toUtc();
    }
    return null;
  }

  /// Validates that [schemaVersion] is absent or compatible with v1.
  static bool isSupportedSchema(Map<String, dynamic> data) {
    final raw = data['schemaVersion'];
    if (raw == null) return true;
    return raw is int && raw >= 1 && raw <= FirestorePaths.schemaVersion;
  }

  /// Truncates strings safely to fit Firestore security rule bounds.
  static String boundedString(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  /// Writes [upserts] and removes [deletions] in <= 450-op Firestore batches.
  static Future<void> commitCollectionDiff({
    required FirebaseFirestore firestore,
    required String collectionPath,
    required Map<String, Map<String, dynamic>> upserts,
    Iterable<String> deletions = const <String>[],
  }) async {
    final collection = firestore.collection(collectionPath);
    final operations = <void Function(WriteBatch batch)>[
      for (final entry in upserts.entries)
        (batch) => batch.set(collection.doc(entry.key), entry.value),
      for (final id in deletions) (batch) => batch.delete(collection.doc(id)),
    ];

    const maxOps = 450;
    for (var i = 0; i < operations.length; i += maxOps) {
      final batch = firestore.batch();
      final end = (i + maxOps < operations.length) ? i + maxOps : operations.length;
      for (var j = i; j < end; j++) {
        operations[j](batch);
      }
      await batch.commit();
    }
  }
}
