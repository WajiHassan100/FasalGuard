import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/auth_session.dart';

/// Persistence contract for the local authentication session.
abstract interface class AuthRepository {
  AuthSession loadSession();
  Future<void> saveSession(AuthSession session);
  Future<void> clearSession();
}

/// SharedPreferences implementation of [AuthRepository].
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
}
