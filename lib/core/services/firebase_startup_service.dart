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
    this.errorCode,
  });

  const FirebaseStartupStatus.pending()
      : isInitialized = false,
        isAnonymousSignedIn = false,
        errorCode = null;

  final bool isInitialized;
  final bool isAnonymousSignedIn;
  final String? errorCode;
}

/// Provides the Firebase startup status resolved during app launch.
final firebaseStartupStatusProvider = Provider<FirebaseStartupStatus>(
  (ref) => const FirebaseStartupStatus.pending(),
);

/// Initializes Firebase and signs in an anonymous user without logging secrets.
Future<FirebaseStartupStatus> initializeFirebaseAndSignInAnonymously() async {
  try {
    await Firebase.initializeApp();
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
    final credential = await FirebaseAuth.instance.signInAnonymously();
    final user = credential.user;
    final signedIn = user != null && user.isAnonymous;
    debugPrint('Firebase initialized; anonymous sign-in: $signedIn');
    return FirebaseStartupStatus(
      isInitialized: true,
      isAnonymousSignedIn: signedIn,
    );
  } on FirebaseException catch (e) {
    debugPrint('Firebase startup failed (${e.code}): ${e.message}');
    return FirebaseStartupStatus(
      isInitialized: false,
      isAnonymousSignedIn: false,
      errorCode: e.code,
    );
  } catch (e) {
    debugPrint('Firebase startup unexpected error: $e');
    return const FirebaseStartupStatus(
      isInitialized: false,
      isAnonymousSignedIn: false,
      errorCode: 'unknown',
    );
  }
}
