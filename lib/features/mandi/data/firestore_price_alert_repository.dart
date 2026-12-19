import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../domain/price_alert.dart';
import 'price_alert_firestore_mapper.dart';
import 'price_alert_repository.dart';

/// Cloud Firestore implementation of [PriceAlertRepository] under `users/{uid}`.
class FirestorePriceAlertRepository implements PriceAlertRepository {
  FirestorePriceAlertRepository({
    required this.firestore,
    required this.readUid,
  });

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final UidScopeTracker _uidScope = UidScopeTracker();

  List<PriceAlert> _cachedAlerts = const <PriceAlert>[];
  final Set<String> _knownIds = <String>{};
  int _epoch = 0;
  int _inFlightWrites = 0;

  void resetCache() {
    _epoch += 1;
    _inFlightWrites = 0;
    _cachedAlerts = const <PriceAlert>[];
    _knownIds.clear();
  }

  void _syncScope() {
    if (_uidScope.didChange(readUid())) {
      resetCache();
    }
  }

  String _requireUid(String operation) {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      throw NotSignedIn(operation);
    }
    return uid;
  }

  @override
  Future<List<PriceAlert>> getAll() async {
    _syncScope();
    final uid = _requireUid('mandi.getPriceAlerts');
    if (_inFlightWrites > 0) {
      return _cachedAlerts;
    }

    final startEpoch = _epoch;
    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore.collection(FirestorePaths.priceAlerts(uid)),
    );

    if (startEpoch != _epoch) {
      return _cachedAlerts;
    }

    final alerts = <PriceAlert>[];
    final seenIds = <String>{};
    for (final doc in snap.docs) {
      seenIds.add(doc.id);
      final parsed = PriceAlertFirestoreMapper.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null) {
        alerts.add(parsed);
      }
    }
    alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    _knownIds
      ..clear()
      ..addAll(seenIds);
    _cachedAlerts = List<PriceAlert>.unmodifiable(alerts);
    return _cachedAlerts;
  }

  @override
  Future<void> saveAll(List<PriceAlert> alerts) async {
    final uid = _requireUid('mandi.savePriceAlerts');
    _epoch += 1;

    final sorted = List<PriceAlert>.of(alerts)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final unmodifiable = List<PriceAlert>.unmodifiable(sorted);
    final upserts = <String, Map<String, dynamic>>{
      for (final alert in unmodifiable)
        alert.id: PriceAlertFirestoreMapper.toFirestore(alert),
    };
    final deletions = _knownIds
        .where((id) => !upserts.containsKey(id))
        .toList(growable: false);

    _cachedAlerts = unmodifiable;
    _knownIds
      ..clear()
      ..addAll(upserts.keys);

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await FirestoreSyncHelper.commitCollectionDiff(
            firestore: firestore,
            collectionPath: FirestorePaths.priceAlerts(uid),
            upserts: upserts,
            deletions: deletions,
          );
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'mandi.savePriceAlerts',
    );
  }
}
