import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firebase_startup_service.dart';
import 'not_signed_in.dart';

/// Exposes [FirebaseAuth] when Firebase is initialized (null in isolated tests).
final firebaseAuthProvider = Provider<FirebaseAuth?>((ref) {
  if (Firebase.apps.isEmpty) return null;
  return FirebaseAuth.instance;
});

/// Exposes [FirebaseFirestore] when Firebase is initialized (overridable with
/// `FakeFirebaseFirestore` in L1a tests; null in legacy unit/widget tests).
final firebaseFirestoreProvider = Provider<FirebaseFirestore?>((ref) {
  if (Firebase.apps.isEmpty) return null;
  return FirebaseFirestore.instance;
});

/// Whether routing must gate at Splash until anonymous cloud auth succeeds.
final requiresCloudAuthGateProvider = Provider<bool>((ref) {
  return ref.watch(firebaseFirestoreProvider) != null;
});

/// Live stream of the active Firebase user's UID across restarts and retries.
final authUidStreamProvider = StreamProvider<String?>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  if (auth == null) {
    return Stream<String?>.value(null);
  }
  return auth.authStateChanges().map((user) => user?.uid);
});

/// Current signed-in Firebase UID (anonymous or authenticated), or null if not signed in.
final currentUidProvider = Provider<String?>((ref) {
  final streamed = ref.watch(authUidStreamProvider);
  if (streamed.hasValue && streamed.value != null) {
    return streamed.value;
  }
  final startup = ref.watch(firebaseStartupControllerProvider);
  return startup.uid ?? ref.watch(firebaseAuthProvider)?.currentUser?.uid;
});

/// Helper reading the current UID or throwing a typed [NotSignedIn] error.
String requireCurrentUid(Ref ref, {String operation = 'cloud_operation'}) {
  final uid = ref.read(currentUidProvider);
  if (uid == null || uid.trim().isEmpty) {
    throw NotSignedIn(operation);
  }
  return uid;
}
