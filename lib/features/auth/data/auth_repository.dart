import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/account_auth.dart';
import '../domain/auth_session.dart';
import 'firebase_auth_gateway.dart';
import 'google_sign_in_client.dart';

/// Persistence and identity contract for local OTP session + Firebase account linking.
abstract interface class AuthRepository {
  AuthSession loadSession();
  Future<void> saveSession(AuthSession session);
  Future<void> clearSession();

  AuthAccountState get currentAccount;
  Stream<AuthAccountState> get accountChanges;

  Future<GoogleLinkResult> linkWithGoogle();
  Future<GoogleSignInSwitchResult> signInWithGoogleReplacingSession({
    PendingGoogleCredential? pendingCredential,
  });
  Future<SignOutResult> signOutToNewAnonymous();
}

/// SharedPreferences implementation used when Firebase is uninitialized (e.g. isolated tests).
class SharedPreferencesAuthRepository implements AuthRepository {
  SharedPreferencesAuthRepository(this._prefs);

  final SharedPreferences? _prefs;

  @override
  AuthSession loadSession() {
    final raw = _prefs?.getString(AppStorageKeys.authSession);
    if (raw == null || raw.isEmpty) {
      return const AuthSession.loggedOut();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthSession.fromJson(decoded);
      }
    } catch (_) {
      return const AuthSession.loggedOut();
    }
    return const AuthSession.loggedOut();
  }

  @override
  Future<void> saveSession(AuthSession session) async {
    await _prefs?.setString(
      AppStorageKeys.authSession,
      jsonEncode(session.toJson()),
    );
  }

  @override
  Future<void> clearSession() async {
    await _prefs?.remove(AppStorageKeys.authSession);
  }

  @override
  AuthAccountState get currentAccount => const AuthAccountState.anonymous();

  @override
  Stream<AuthAccountState> get accountChanges =>
      const Stream<AuthAccountState>.empty();

  @override
  Future<GoogleLinkResult> linkWithGoogle() async =>
      const GoogleLinkNetworkError();

  @override
  Future<GoogleSignInSwitchResult> signInWithGoogleReplacingSession({
    PendingGoogleCredential? pendingCredential,
  }) async =>
      const GoogleSwitchNetworkError();

  @override
  Future<SignOutResult> signOutToNewAnonymous() async =>
      const SignOutNetworkError();
}

/// Production [AuthRepository] keeping onboarding/delivery session state local
/// while linking or switching the underlying Firebase Auth identity via Google.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required SharedPreferences? preferences,
    required this.authGateway,
    required this.googleClient,
    AuthConnectivityProbe? isOnline,
  }) : _sessionDelegate = SharedPreferencesAuthRepository(preferences),
       _isOnline = isOnline ?? _defaultOnlineProbe;

  final SharedPreferencesAuthRepository _sessionDelegate;
  final FirebaseAuthGateway authGateway;
  final GoogleSignInClient googleClient;
  final AuthConnectivityProbe _isOnline;

  static Future<bool> _defaultOnlineProbe() async {
    try {
      final res = await InternetAddress.lookup('firebase.google.com')
          .timeout(const Duration(seconds: 2));
      return res.isNotEmpty && res.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } catch (_) {
      return true;
    }
  }

  @override
  AuthSession loadSession() => _sessionDelegate.loadSession();

  @override
  Future<void> saveSession(AuthSession session) =>
      _sessionDelegate.saveSession(session);

  @override
  Future<void> clearSession() => _sessionDelegate.clearSession();

  @override
  AuthAccountState get currentAccount => authGateway.currentAccount;

  @override
  Stream<AuthAccountState> get accountChanges => authGateway.accountChanges;

  @override
  Future<GoogleLinkResult> linkWithGoogle() async {
    if (!(await _isOnline())) {
      return const GoogleLinkNetworkError();
    }
    try {
      final token = await googleClient.authenticate();
      final linked = await authGateway.linkCurrentWithGoogleIdToken(
        token.idToken,
      );
      return GoogleLinkSuccess(linked);
    } on GoogleSignInClientException catch (e) {
      return switch (e.kind) {
        GoogleSignInFailureKind.cancelled => const GoogleLinkCancelled(),
        GoogleSignInFailureKind.network => const GoogleLinkNetworkError(),
        GoogleSignInFailureKind.playServicesUnavailable =>
          const GoogleLinkPlayServicesUnavailable(),
        GoogleSignInFailureKind.unknown => const GoogleLinkUnknownError(),
      };
    } on AuthCredentialAlreadyInUseException catch (e) {
      return GoogleLinkAlreadyInUse(e.pendingCredential);
    } on FirebaseAuthException catch (e) {
      if (_isNetworkFirebaseError(e.code) || !(await _isOnline())) {
        return const GoogleLinkNetworkError();
      }
      return const GoogleLinkUnknownError();
    } catch (_) {
      return (await _isOnline())
          ? const GoogleLinkUnknownError()
          : const GoogleLinkNetworkError();
    }
  }

  @override
  Future<GoogleSignInSwitchResult> signInWithGoogleReplacingSession({
    PendingGoogleCredential? pendingCredential,
  }) async {
    if (!(await _isOnline())) {
      return const GoogleSwitchNetworkError();
    }
    try {
      String? idToken;
      if (pendingCredential == null) {
        final token = await googleClient.authenticate();
        idToken = token.idToken;
      }
      final switched = await authGateway.signInWithGoogleCredential(
        pendingCredential: pendingCredential,
        idToken: idToken,
      );
      return GoogleSwitchSuccess(switched);
    } on GoogleSignInClientException catch (e) {
      return switch (e.kind) {
        GoogleSignInFailureKind.cancelled => const GoogleSwitchCancelled(),
        GoogleSignInFailureKind.network => const GoogleSwitchNetworkError(),
        GoogleSignInFailureKind.playServicesUnavailable =>
          const GoogleSwitchPlayServicesUnavailable(),
        GoogleSignInFailureKind.unknown => const GoogleSwitchUnknownError(),
      };
    } on FirebaseAuthException catch (e) {
      if (_isNetworkFirebaseError(e.code) || !(await _isOnline())) {
        return const GoogleSwitchNetworkError();
      }
      return const GoogleSwitchUnknownError();
    } catch (_) {
      return (await _isOnline())
          ? const GoogleSwitchUnknownError()
          : const GoogleSwitchNetworkError();
    }
  }

  @override
  Future<SignOutResult> signOutToNewAnonymous() async {
    // Verify connectivity before signing out so anonymous re-entry cannot fail
    // offline and leave currentUser null.
    if (!(await _isOnline())) {
      return const SignOutNetworkError();
    }
    try {
      await googleClient.signOut();
      final anon = await authGateway.signOutToNewAnonymous();
      return SignOutSuccess(anon);
    } on FirebaseAuthException catch (e) {
      if (_isNetworkFirebaseError(e.code) || !(await _isOnline())) {
        return const SignOutNetworkError();
      }
      return const SignOutUnknownError();
    } catch (_) {
      return (await _isOnline())
          ? const SignOutUnknownError()
          : const SignOutNetworkError();
    }
  }

  static bool _isNetworkFirebaseError(String code) =>
      code == 'network-request-failed' ||
      code == 'timeout' ||
      code == 'too-many-requests';
}
