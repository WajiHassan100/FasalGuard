import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../data/auth_repository.dart';
import '../domain/auth_session.dart';

/// Provides the active [AuthRepository] implementation.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesAuthRepository(prefs);
});

/// Holds and persists the farmer's demo authentication session.
class AuthSessionNotifier extends Notifier<AuthSession> {
  @override
  AuthSession build() {
    return ref.watch(authRepositoryProvider).loadSession();
  }

  Future<void> loginWithPhone(String phoneE164) async {
    final session = AuthSession(
      phoneE164: phoneE164,
      loggedIn: true,
      loggedInAt: DateTime.now(),
    );
    state = session;
    await ref.read(authRepositoryProvider).saveSession(session);
  }

  Future<void> clearSession() async {
    state = const AuthSession.loggedOut();
    await ref.read(authRepositoryProvider).clearSession();
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession>(
  AuthSessionNotifier.new,
);
