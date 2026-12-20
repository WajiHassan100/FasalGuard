import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../domain/order.dart';
import '../domain/payment_verification.dart';
import 'order_firestore_mapper.dart';
import 'order_repository.dart';

/// Cloud Firestore implementation of [OrderRepository] under `users/{uid}/orders`.
///
/// Updates memory optimistically so offline checkout & step advancement never
/// await server acknowledgements.
class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({
    required this.firestore,
    required this.readUid,
    SharedPreferences? preferences,
  }) : _prefs = preferences;

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final SharedPreferences? _prefs;
  final UidScopeTracker _uidScope = UidScopeTracker();

  List<Order> _cachedOrders = const <Order>[];
  final Set<String> _knownIds = <String>{};
  String? _cachedAddress;
  int _epoch = 0;
  int _inFlightWrites = 0;

  void resetCache() {
    _epoch += 1;
    _inFlightWrites = 0;
    _cachedOrders = const <Order>[];
    _knownIds.clear();
    _cachedAddress = null;
  }

  void _syncScope() {
    if (_uidScope.didChange(readUid())) {
      resetCache();
    }
  }

  String _addressPrefsKey() {
    final uid = readUid()?.trim();
    if (uid != null && uid.isNotEmpty) {
      return '${AppStorageKeys.lastDeliveryAddress}_$uid';
    }
    return AppStorageKeys.lastDeliveryAddress;
  }

  String _requireUid(String operation) {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      throw NotSignedIn(operation);
    }
    return uid;
  }

  List<Order> _sortedNewestFirst(List<Order> list) {
    final sorted = List<Order>.of(list)
      ..sort((a, b) => b.placedAt.compareTo(a.placedAt));
    return List<Order>.unmodifiable(sorted);
  }

  /// Hydrates order history from Firestore (or offline cache) and derives fallback address.
  Future<List<Order>> hydrate() async {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      return const <Order>[];
    }
    if (_inFlightWrites > 0) {
      return _cachedOrders;
    }

    final startEpoch = _epoch;
    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore.collection(FirestorePaths.orders(uid)),
    );
    if (startEpoch != _epoch) {
      return _cachedOrders;
    }

    final loaded = <Order>[];
    final seenIds = <String>{};
    for (final doc in snap.docs) {
      seenIds.add(doc.id);
      final parsed = OrderFirestoreMapper.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null) {
        loaded.add(parsed);
      }
    }

    _knownIds
      ..clear()
      ..addAll(seenIds);
    _cachedOrders = _sortedNewestFirst(loaded);
    if ((_cachedAddress == null || _cachedAddress!.isEmpty) &&
        _cachedOrders.isNotEmpty) {
      _cachedAddress = _cachedOrders.first.deliveryAddress;
    }
    return _cachedOrders;
  }

  @override
  List<Order> loadOrders() {
    _syncScope();
    return _cachedOrders;
  }

  @override
  Future<void> saveOrder(Order order) async {
    final uid = _requireUid('orders.saveOrder');
    _epoch += 1;

    _cachedOrders = _sortedNewestFirst(<Order>[
      order,
      ..._cachedOrders.where((o) => o.id != order.id),
    ]);
    _knownIds.add(order.id);
    if (order.deliveryAddress.trim().isNotEmpty) {
      _cachedAddress = order.deliveryAddress.trim();
    }

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          final orderRef = firestore.doc(FirestorePaths.orderDoc(uid, order.id));
          if (order.paymentMethod.requiresManualVerification) {
            final batch = firestore.batch();
            batch.set(orderRef, OrderFirestoreMapper.toFirestore(order));
            final verification = PaymentVerificationRecord.fromOrder(
              order: order,
              userUid: uid,
            );
            batch.set(
              firestore.doc(FirestorePaths.paymentVerificationDoc(order.id)),
              verification.toFirestore(),
            );
            await batch.commit();
          } else {
            await orderRef.set(OrderFirestoreMapper.toFirestore(order));
          }
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'orders.saveOrder',
    );
  }

  @override
  Future<void> updateOrder(Order order) async {
    final uid = _requireUid('orders.updateOrder');
    _epoch += 1;

    _cachedOrders = _sortedNewestFirst(
      _cachedOrders.map((e) => e.id == order.id ? order : e).toList(),
    );
    _knownIds.add(order.id);

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await firestore
              .doc(FirestorePaths.orderDoc(uid, order.id))
              .set(OrderFirestoreMapper.toFirestore(order));
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'orders.updateOrder',
    );
  }

  @override
  String? loadLastDeliveryAddress() {
    _syncScope();
    if (_cachedAddress != null && _cachedAddress!.isNotEmpty) {
      return _cachedAddress;
    }
    final scopedLocal = _prefs?.getString(_addressPrefsKey());
    if (scopedLocal != null && scopedLocal.trim().isNotEmpty) {
      return scopedLocal.trim();
    }
    final allowLegacy =
        !(_prefs?.getBool(AppStorageKeys.legacyLocalMigrationDisabled) ?? false);
    if (allowLegacy) {
      final legacyLocal = _prefs?.getString(AppStorageKeys.lastDeliveryAddress);
      if (legacyLocal != null && legacyLocal.trim().isNotEmpty) {
        return legacyLocal.trim();
      }
    }
    return _cachedOrders.isNotEmpty ? _cachedOrders.first.deliveryAddress : null;
  }

  @override
  Future<void> saveLastDeliveryAddress(String address) async {
    _syncScope();
    final trimmed = address.trim();
    _cachedAddress = trimmed;
    await _prefs?.setString(_addressPrefsKey(), trimmed);
  }

  @override
  Future<void> clearAll() async {
    final uid = _requireUid('orders.clearAll');
    _epoch += 1;

    final deletions = _knownIds.isNotEmpty
        ? _knownIds.toList(growable: false)
        : _cachedOrders.map((e) => e.id).toList(growable: false);
    _cachedOrders = const <Order>[];
    _knownIds.clear();
    _cachedAddress = null;

    if (deletions.isNotEmpty) {
      _inFlightWrites += 1;
      FirestoreSyncHelper.dispatchNonBlockingWrite(
        () async {
          try {
            await FirestoreSyncHelper.commitCollectionDiff(
              firestore: firestore,
              collectionPath: FirestorePaths.orders(uid),
              upserts: const <String, Map<String, dynamic>>{},
              deletions: deletions,
            );
          } finally {
            _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
          }
        },
        label: 'orders.clearAll',
      );
    }
  }
}
