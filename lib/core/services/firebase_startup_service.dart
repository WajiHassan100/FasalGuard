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

/// Shared setup initializing Firebase Core, Firestore offline persistence
/// (100 MB), and App Check. Used by both app launch and WorkManager workers.
Future<bool> _initializeFirebaseInfrastructure() async {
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
    if (kDebugMode) {
      debugPrint('Firebase App Check skipped (${e.code}): ${e.message}');
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase App Check unexpected error: $e');
    }
  }

  return Firebase.apps.isNotEmpty;
}

/// Initializes Firebase, configures Firestore offline persistence (100 MB),
/// activates App Check, and signs in anonymously if no cached user exists yet.
Future<FirebaseStartupStatus> initializeFirebaseAndSignInAnonymously() async {
  try {
    await _initializeFirebaseInfrastructure();

    // Reuse cached Firebase user on subsequent launches so offline launch works.
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      final credential = await FirebaseAuth.instance.signInAnonymously();
      user = credential.user;
    }

    final signedIn = user != null;
    if (kDebugMode) {
      debugPrint('Firebase initialized; anonymous sign-in: $signedIn');
    }
    return FirebaseStartupStatus(
      isInitialized: true,
      isAnonymousSignedIn: signedIn,
      uid: user?.uid,
    );
  } on FirebaseException catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase startup failed (${e.code}): ${e.message}');
    }
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: false,
      errorCode: e.code,
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase startup unexpected error: $e');
    }
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: false,
      errorCode: 'unknown',
    );
  }
}

/// Initializes Firebase for headless WorkManager execution WITHOUT signing in a
/// new anonymous user if none is already persisted on disk.
Future<FirebaseStartupStatus> initializeFirebaseForBackgroundWorker() async {
  try {
    await _initializeFirebaseInfrastructure();
    var user = FirebaseAuth.instance.currentUser;
    user ??= await FirebaseAuth.instance
        .authStateChanges()
        .first
        .timeout(const Duration(seconds: 1), onTimeout: () => null);
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: user != null,
      uid: user?.uid,
    );
  } on FirebaseException catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase background init failed (${e.code})');
    }
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: false,
      errorCode: e.code,
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase background init error (${e.runtimeType})');
    }
    return FirebaseStartupStatus(
      isInitialized: Firebase.apps.isNotEmpty,
      isAnonymousSignedIn: false,
      errorCode: 'unknown',
    );
  }
}
