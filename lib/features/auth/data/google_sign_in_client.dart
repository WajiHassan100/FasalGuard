import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Failure categories mapped safely from platform Google Sign-In exceptions.
enum GoogleSignInFailureKind {
  cancelled,
  network,
  playServicesUnavailable,
  unknown,
}

/// Typed exception thrown by [GoogleSignInClient] without leaking PII/tokens.
class GoogleSignInClientException implements Exception {
  const GoogleSignInClientException(this.kind);

  final GoogleSignInFailureKind kind;

  @override
  String toString() => 'GoogleSignInClientException(${kind.name})';
}

/// Opaque Google OpenID Connect ID token carrier; never log or persist.
class GoogleSignInCredentialToken {
  const GoogleSignInCredentialToken({required this.idToken});

  final String idToken;

  @override
  String toString() => 'GoogleSignInCredentialToken()';
}

/// Connectivity check injected for deterministic offline/network failure tests.
typedef AuthConnectivityProbe = Future<bool> Function();

/// Contract wrapping platform Google authentication (`google_sign_in`).
abstract interface class GoogleSignInClient {
  Future<GoogleSignInCredentialToken> authenticate();
  Future<void> signOut();
}

/// Production implementation backed by `google_sign_in` 7.x (`GoogleSignIn.instance`).
///
/// Calls `initialize()` with no hardcoded `clientId`/`serverClientId`, allowing
/// Android Credential Manager to read `default_web_client_id` automatically from
/// the `google-services` Gradle plugin resources.
class RealGoogleSignInClient implements GoogleSignInClient {
  RealGoogleSignInClient({
    GoogleSignIn? googleSignIn,
    AuthConnectivityProbe? isOnline,
  }) : _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _isOnline = isOnline ?? _defaultConnectivityProbe;

  final GoogleSignIn _googleSignIn;
  final AuthConnectivityProbe _isOnline;

  Future<void>? _initFuture;
  bool _initialized = false;

  static Future<bool> _defaultConnectivityProbe() async {
    try {
      final result = await InternetAddress.lookup('accounts.google.com')
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } catch (_) {
      return true;
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final pending = _initFuture ??= _googleSignIn
        .initialize()
        .then((_) {
          _initialized = true;
        })
        .catchError((Object error, StackTrace stackTrace) {
          _initFuture = null;
          Error.throwWithStackTrace(error, stackTrace);
        });
    await pending;
  }

  @override
  Future<GoogleSignInCredentialToken> authenticate() async {
    await _ensureInitialized();
    // Clear any stale Credential Manager selection so account chooser opens cleanly.
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Non-fatal: continue to interactive sign-in even if nothing was cached.
    }

    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.trim().isEmpty) {
        throw const GoogleSignInClientException(GoogleSignInFailureKind.unknown);
      }
      return GoogleSignInCredentialToken(idToken: idToken);
    } on GoogleSignInClientException {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw GoogleSignInClientException(await _classifyGoogleException(e));
    } on PlatformException catch (e) {
      throw GoogleSignInClientException(
        await _classifyRawError(e.code, e.message),
      );
    } catch (_) {
      final online = await _isOnline();
      throw GoogleSignInClientException(
        online ? GoogleSignInFailureKind.unknown : GoogleSignInFailureKind.network,
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await _googleSignIn.signOut();
    } catch (_) {
      // Safe to ignore during sign-out cleanup; FirebaseAuth handles session state.
    }
  }

  Future<GoogleSignInFailureKind> _classifyGoogleException(
    GoogleSignInException e,
  ) async {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return GoogleSignInFailureKind.cancelled;
    }
    if (e.code == GoogleSignInExceptionCode.providerConfigurationError ||
        e.code == GoogleSignInExceptionCode.uiUnavailable) {
      final online = await _isOnline();
      if (!online) return GoogleSignInFailureKind.network;
      return GoogleSignInFailureKind.playServicesUnavailable;
    }
    if (e.code == GoogleSignInExceptionCode.interrupted) {
      final online = await _isOnline();
      if (!online || _looksLikeNetworkMessage(e.description)) {
        return GoogleSignInFailureKind.network;
      }
      return GoogleSignInFailureKind.cancelled;
    }
    if (_looksLikeNetworkMessage(e.description) || !(await _isOnline())) {
      return GoogleSignInFailureKind.network;
    }
    if (_looksLikePlayServicesMessage(e.description)) {
      return GoogleSignInFailureKind.playServicesUnavailable;
    }
    return GoogleSignInFailureKind.unknown;
  }

  Future<GoogleSignInFailureKind> _classifyRawError(
    String code,
    String? message,
  ) async {
    final lowerCode = code.toLowerCase();
    if (lowerCode.contains('cancel')) {
      return GoogleSignInFailureKind.cancelled;
    }
    if (_looksLikeNetworkMessage('$code ${message ?? ''}') ||
        !(await _isOnline())) {
      return GoogleSignInFailureKind.network;
    }
    if (_looksLikePlayServicesMessage('$code ${message ?? ''}')) {
      return GoogleSignInFailureKind.playServicesUnavailable;
    }
    return GoogleSignInFailureKind.unknown;
  }

  static bool _looksLikeNetworkMessage(String? text) {
    if (text == null || text.isEmpty) return false;
    final lower = text.toLowerCase();
    return lower.contains('network') ||
        lower.contains('offline') ||
        lower.contains('timeout') ||
        lower.contains('socket') ||
        lower.contains('internet') ||
        lower.contains('unable to resolve') ||
        lower.contains('network_error') ||
        RegExp(r'\b7:\b').hasMatch(lower);
  }

  static bool _looksLikePlayServicesMessage(String? text) {
    if (text == null || text.isEmpty) return false;
    final lower = text.toLowerCase();
    return lower.contains('play services') ||
        lower.contains('credential manager not supported') ||
        lower.contains('api unavailable') ||
        lower.contains('service_missing') ||
        lower.contains('service_version_update_required');
  }
}
