import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents the startup connection and anonymous authentication state.
@immutable
class FirebaseStartupStatus {
  const FirebaseStartupStatus({
    required this.isInitialized,
    required this.isAnonymousSignedIn,
    this.uid,
    this.errorCode,
  });

  const FirebaseStartupStatus.pending()
    : isInitialized = false,
      isAnonymousSignedIn = false,
      uid = null,
      errorCode = null;

  final bool isInitialized;
  final bool isAnonymousSignedIn;
  final String? uid;
  final String? errorCode;
}

/// Provides the Firebase startup status resolved during app launch.
final firebaseStartupStatusProvider = Provider<FirebaseStartupStatus>(
  (ref) => const FirebaseStartupStatus.pending(),
);

/// Controls whether Firebase startup gate ran in production Firebase mode.
class FirebaseStartupController extends Notifier<FirebaseStartupStatus> {
  @override
  FirebaseStartupStatus build() => ref.watch(firebaseStartupStatusProvider);

  Future<bool> retryAnonymousSignIn() async {
    final next = await initializeFirebaseAndSignInAnonymously();
    state = next;
    return next.isAnonymousSignedIn;
  }
}

final firebaseStartupControllerProvider =
    NotifierProvider<FirebaseStartupController, FirebaseStartupStatus>(
      FirebaseStartupController.new,
    );

/// Initializes Firebase, configures Firestore offline persistence (100 MB),
/// activates App Check, and signs in anonymously if no cached user exists yet.
Future<FirebaseStartupStatus> initializeFirebaseAndSignInAnonymously() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }

    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: 100 * 1024 * 1024,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Firestore settings skipped: ${e.runtimeType}');
      }
    }

    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    } on FirebaseException catch (e) {
      debugPrint('Firebase App Check skipped (${e.code}): ${e.message}');
    } catch (e) {
      debugPrint('Firebase App Check unexpected error: $e');
    }

    // Reuse cached Firebase user on subsequent launches so offline launch works.
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      final credential = await FirebaseAuth.instance.signInAnonymously();
      user = credential.user;
    }

    final signedIn = user != null;
    debugPrint('Firebase initialized; anonymous sign-in: $signedIn');
    return FirebaseStartupStatus(
      isInitialized: true,
      isAnonymousSignedIn: signedIn,
      uid: user?.uid,
    );
  } on FirebaseException catch (e) {
    debugPrint('Firebase startup failed (${e.code}): ${e.message}');
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: false,
      errorCode: e.code,
    );
  } catch (e) {
    debugPrint('Firebase startup unexpected error: $e');
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: false,
      errorCode: 'unknown',
    );
  }
}
