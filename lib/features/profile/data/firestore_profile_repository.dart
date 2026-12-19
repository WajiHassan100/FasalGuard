import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/firestore_paths.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/not_signed_in.dart';
import '../../crop_doctor/domain/scan_quota.dart';
import '../domain/farm_profile.dart';
import 'profile_firestore_mapper.dart';
import 'profile_repository.dart';

/// Cloud Firestore implementation of [ProfileRepository] under `users/{uid}`.
///
/// Updates in-memory state optimistically so offline writes never block UI/logic,
/// and reads from Firestore cache automatically when offline.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({
    required this.firestore,
    required this.readUid,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final FirebaseFirestore firestore;
  final String? Function() readUid;
  final DateTime Function() _now;
  final UidScopeTracker _uidScope = UidScopeTracker();

  FarmProfile? _cachedProfile;
  SubscriptionPlan _cachedPlan = SubscriptionPlan.free;
  int _localMutationEpoch = 0;

  SubscriptionPlan get cachedPlan => _cachedPlan;

  void resetCache() {
    _localMutationEpoch += 1;
    _cachedProfile = null;
    _cachedPlan = SubscriptionPlan.free;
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

  /// Hydrates profile and server-controlled subscription plan from Firestore (or cache).
  Future<CloudUserDocument?> hydrate() async {
    _syncScope();
    final uid = readUid();
    if (uid == null || uid.trim().isEmpty) {
      return null;
    }

    final startEpoch = _localMutationEpoch;
    final doc = await FirestoreSyncHelper.getDocCacheSafe(
      firestore.doc(FirestorePaths.userDoc(uid)),
    );
    if (doc == null) {
      return null;
    }
    if (!doc.exists) {
      if (startEpoch == _localMutationEpoch) {
        _cachedProfile = null;
        _cachedPlan = SubscriptionPlan.free;
      }
      return const CloudUserDocument(
        profile: null,
        plan: SubscriptionPlan.free,
      );
    }
    final parsed = ProfileFirestoreMapper.fromFirestore(doc.data());
    if (startEpoch == _localMutationEpoch) {
      _cachedProfile = parsed?.profile;
      _cachedPlan = parsed?.plan ?? SubscriptionPlan.free;
    }
    return parsed ??
        const CloudUserDocument(
          profile: null,
          plan: SubscriptionPlan.free,
        );
  }

  @override
  FarmProfile? loadProfile() {
    _syncScope();
    return _cachedProfile;
  }

  @override
  Future<void> saveProfile(FarmProfile profile) async {
    final uid = _requireUid('profile.saveProfile');
    _localMutationEpoch += 1;
    _cachedProfile = profile;

    final payload = ProfileFirestoreMapper.profileToFirestore(
      profile,
      updatedAt: _now(),
    );
    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () => firestore
          .doc(FirestorePaths.userDoc(uid))
          .set(payload, SetOptions(merge: true)),
      label: 'profile.save',
    );
  }

  @override
  Future<void> clearProfile() async {
    final uid = _requireUid('profile.clearProfile');
    _localMutationEpoch += 1;
    _cachedProfile = null;

    FirestoreSyncHelper.dispatchNonBlockingWrite(
      () => firestore.doc(FirestorePaths.userDoc(uid)).set(<String, dynamic>{
        'profile': FieldValue.delete(),
        'schemaVersion': FirestorePaths.schemaVersion,
      }, SetOptions(merge: true)),
      label: 'profile.clear',
    );
  }
}
