import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_instances.dart';
import '../../../core/l10n/locale_provider.dart';
import '../data/auth_repository.dart';
import '../data/firebase_auth_gateway.dart';
import '../data/google_sign_in_client.dart';
import '../domain/account_auth.dart';
import '../domain/auth_session.dart';

/// Platform Google Sign-In client (overridable in tests).
final googleSignInClientProvider = Provider<GoogleSignInClient>(
  (ref) => RealGoogleSignInClient(),
);

/// Thin Firebase Auth wrapper (null when Firebase is not initialized in tests).
final firebaseAuthGatewayProvider = Provider<FirebaseAuthGateway?>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  if (auth == null) return null;
  final gateway = LiveFirebaseAuthGateway(auth);
  ref.onDispose(gateway.dispose);
  return gateway;
});

/// Provides the active [AuthRepository] implementation.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final gateway = ref.watch(firebaseAuthGatewayProvider);
  if (gateway != null) {
    return FirebaseAuthRepository(
      preferences: prefs,
      authGateway: gateway,
      googleClient: ref.watch(googleSignInClientProvider),
    );
  }
  return SharedPreferencesAuthRepository(prefs);
});

/// Live stream of the farmer's account linking status (anonymous vs Google).
final authAccountStreamProvider = StreamProvider<AuthAccountState>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentAccount;
  yield* repo.accountChanges.distinct();
});

/// Current privacy-safe [AuthAccountState].
final authAccountStateProvider = Provider<AuthAccountState>((ref) {
  final streamed = ref.watch(authAccountStreamProvider);
  return streamed.asData?.value ??
      ref.watch(authRepositoryProvider).currentAccount;
});

/// Holds and persists the farmer's demo phone/OTP onboarding session.
class AuthSessionNotifier extends Notifier<AuthSession> {
  @override
  AuthSession build() {
    return ref.watch(authRepositoryProvider).loadSession();
  }

  Future<void> completeGoogleSignIn({String phoneE164 = ''}) async {
    final session = AuthSession(
      phoneE164: phoneE164.isNotEmpty ? phoneE164 : state.phoneE164,
      loggedIn: true,
      loggedInAt: state.loggedInAt ?? DateTime.now(),
      method: AuthSessionMethod.google,
    );
    state = session;
    await ref.read(authRepositoryProvider).saveSession(session);
  }

  Future<void> continueAsGuest() async {
    final session = AuthSession(
      phoneE164: state.phoneE164,
      loggedIn: true,
      loggedInAt: state.loggedInAt ?? DateTime.now(),
      method: AuthSessionMethod.guest,
    );
    state = session;
    await ref.read(authRepositoryProvider).saveSession(session);
  }

  Future<void> loginWithPhone(String phoneE164) async {
    final session = AuthSession(
      phoneE164: phoneE164,
      loggedIn: true,
      loggedInAt: DateTime.now(),
      method: AuthSessionMethod.phone,
    );
    state = session;
    await ref.read(authRepositoryProvider).saveSession(session);
  }

  Future<void> updateContactPhone(String phoneE164) async {
    final session = AuthSession(
      phoneE164: phoneE164,
      loggedIn: state.loggedIn,
      loggedInAt: state.loggedInAt,
      method: state.method,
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
