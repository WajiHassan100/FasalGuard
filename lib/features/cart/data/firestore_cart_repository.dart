import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../domain/cart_item.dart';
import 'cart_firestore_mapper.dart';
import 'cart_repository.dart';

/// Cloud Firestore implementation of [CartRepository] under `users/{uid}/cartItems`.
class FirestoreCartRepository implements CartRepository {
  FirestoreCartRepository({
    required this.firestore,
    required this.readUid,
  });

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final UidScopeTracker _uidScope = UidScopeTracker();

  List<CartItem> _cachedItems = const <CartItem>[];
  final Set<String> _knownIds = <String>{};
  int _epoch = 0;
  int _inFlightWrites = 0;

  void resetCache() {
    _epoch += 1;
    _inFlightWrites = 0;
    _cachedItems = const <CartItem>[];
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

  /// Hydrates cart items from Firestore (or offline cache) and updates local cache.
  Future<List<CartItem>> hydrate() async {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      return const <CartItem>[];
    }
    if (_inFlightWrites > 0) {
      return _cachedItems;
    }

    final startEpoch = _epoch;
    final snap = await FirestoreSyncHelper.getQueryCacheSafe(
      firestore.collection(FirestorePaths.cartItems(uid)),
    );
    if (startEpoch != _epoch) {
      return _cachedItems;
    }

    final loaded = <CartItem>[];
    final seenIds = <String>{};
    for (final doc in snap.docs) {
      seenIds.add(doc.id);
      final parsed = CartFirestoreMapper.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null) {
        loaded.add(parsed);
      }
    }
    loaded.sort((a, b) => a.addedAt.compareTo(b.addedAt));

    _knownIds
      ..clear()
      ..addAll(seenIds);
    _cachedItems = List<CartItem>.unmodifiable(loaded);
    return _cachedItems;
  }

  @override
  List<CartItem> loadItems() {
    _syncScope();
    return _cachedItems;
  }

  @override
  Future<void> saveItems(List<CartItem> items) async {
    final uid = _requireUid('cart.saveItems');
    _epoch += 1;

    final cleanItems = items
        .where((item) => item.productId.trim().isNotEmpty)
        .toList(growable: false);
    final upserts = <String, Map<String, dynamic>>{
      for (final item in cleanItems)
        item.productId: CartFirestoreMapper.toFirestore(item),
    };
    final deletions = _knownIds
        .where((id) => !upserts.containsKey(id))
        .toList(growable: false);

    _cachedItems = List<CartItem>.unmodifiable(cleanItems);
    _knownIds
      ..clear()
      ..addAll(upserts.keys);

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await FirestoreSyncHelper.commitCollectionDiff(
            firestore: firestore,
            collectionPath: FirestorePaths.cartItems(uid),
            upserts: upserts,
            deletions: deletions,
          );
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'cart.saveItems',
    );
  }

  @override
  Future<void> clear() async {
    final uid = _requireUid('cart.clear');
    _epoch += 1;

    final deletions = _knownIds.isNotEmpty
        ? _knownIds.toList(growable: false)
        : _cachedItems.map((e) => e.productId).toList(growable: false);

    _cachedItems = const <CartItem>[];
    _knownIds.clear();

    if (deletions.isEmpty) {
      // Also attempt to delete any stale server docs if clear is called before hydrate.
      _inFlightWrites += 1;
      FirestoreSyncHelper.dispatchNonBlockingWrite(
        () async {
          try {
            final snap = await FirestoreSyncHelper.getQueryCacheSafe(
              firestore.collection(FirestorePaths.cartItems(uid)),
            );
            if (snap.docs.isNotEmpty) {
              await FirestoreSyncHelper.commitCollectionDiff(
                firestore: firestore,
                collectionPath: FirestorePaths.cartItems(uid),
                upserts: const <String, Map<String, dynamic>>{},
                deletions: snap.docs.map((d) => d.id),
              );
            }
          } finally {
            _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
          }
        },
        label: 'cart.clear',
      );
      return;
    }

    _inFlightWrites += 1;
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () async {
        try {
          await FirestoreSyncHelper.commitCollectionDiff(
            firestore: firestore,
            collectionPath: FirestorePaths.cartItems(uid),
            upserts: const <String, Map<String, dynamic>>{},
            deletions: deletions,
          );
        } finally {
          _inFlightWrites = _inFlightWrites > 0 ? _inFlightWrites - 1 : 0;
        }
      },
      label: 'cart.clear',
    );
  }
}
