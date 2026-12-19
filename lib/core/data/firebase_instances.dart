import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
