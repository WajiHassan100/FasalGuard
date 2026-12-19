import 'dart:async';

import 'package:fasalguard/features/auth/data/auth_repository.dart';
import 'package:fasalguard/features/auth/data/firebase_auth_gateway.dart';
import 'package:fasalguard/features/auth/data/google_sign_in_client.dart';
import 'package:fasalguard/features/auth/domain/account_auth.dart';
import 'package:fasalguard/features/auth/domain/auth_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Deterministic scripted behavior for [FakeAuthRepository.linkWithGoogle].
enum FakeGoogleLinkBehavior {
  success,
  cancelled,
  network,
  playServicesUnavailable,
  alreadyInUse,
  unknown,
}

/// Deterministic in-memory [AuthRepository] fake for unit and widget tests.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    SharedPreferences? preferences,
    AuthAccountState initialAccount = const AuthAccountState.anonymous(
      uid: 'anon_initial_uid',
    ),
    this.linkedEmail = 'wajihassan100@gmail.com',
    this.existingGoogleUid = 'google_existing_uid',
    this.linkBehavior = FakeGoogleLinkBehavior.success,
    this.switchSucceeds = true,
    this.signOutOnline = true,
  }) : _sessionDelegate = SharedPreferencesAuthRepository(preferences),
       _account = initialAccount;

  final SharedPreferencesAuthRepository _sessionDelegate;
  final String linkedEmail;
  final String existingGoogleUid;
  FakeGoogleLinkBehavior linkBehavior;
  bool switchSucceeds;
  bool signOutOnline;

  AuthAccountState _account;
  int _signOutCounter = 0;
  final StreamController<AuthAccountState> _controller =
      StreamController<AuthAccountState>.broadcast();

  void dispose() {
    _controller.close();
  }

  void _emit(AuthAccountState next) {
    _account = next;
    if (!_controller.isClosed) {
      _controller.add(next);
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
  AuthAccountState get currentAccount => _account;

  @override
  Stream<AuthAccountState> get accountChanges => _controller.stream;

  @override
  Future<GoogleLinkResult> linkWithGoogle() async {
    switch (linkBehavior) {
      case FakeGoogleLinkBehavior.success:
        final linked = AuthAccountState(
          status: AccountLinkStatus.google,
          uid: _account.uid,
          maskedEmail: AuthAccountState.maskEmail(linkedEmail),
        );
        _emit(linked);
        return GoogleLinkSuccess(linked);
      case FakeGoogleLinkBehavior.cancelled:
        return const GoogleLinkCancelled();
      case FakeGoogleLinkBehavior.network:
        return const GoogleLinkNetworkError();
      case FakeGoogleLinkBehavior.playServicesUnavailable:
        return const GoogleLinkPlayServicesUnavailable();
      case FakeGoogleLinkBehavior.alreadyInUse:
        return const GoogleLinkAlreadyInUse(
          PendingGoogleCredential('fake_pending_google_credential'),
        );
      case FakeGoogleLinkBehavior.unknown:
        return const GoogleLinkUnknownError();
    }
  }

  @override
  Future<GoogleSignInSwitchResult> signInWithGoogleReplacingSession({
    PendingGoogleCredential? pendingCredential,
  }) async {
    if (!signOutOnline) {
      return const GoogleSwitchNetworkError();
    }
    if (!switchSucceeds) {
      return const GoogleSwitchUnknownError();
    }
    final switched = AuthAccountState(
      status: AccountLinkStatus.google,
      uid: existingGoogleUid,
      maskedEmail: AuthAccountState.maskEmail(linkedEmail),
    );
    _emit(switched);
    return GoogleSwitchSuccess(switched);
  }

  @override
  Future<SignOutResult> signOutToNewAnonymous() async {
    if (!signOutOnline) {
      return const SignOutNetworkError();
    }
    _signOutCounter += 1;
    final nextAnon = AuthAccountState.anonymous(
      uid: 'anon_signed_out_$_signOutCounter',
    );
    _emit(nextAnon);
    return SignOutSuccess(nextAnon);
  }
}

/// Configurable fake [GoogleSignInClient] for testing [FirebaseAuthRepository].
class FakeGoogleSignInClient implements GoogleSignInClient {
  FakeGoogleSignInClient({
    this.idToken = 'fake_id_token',
    this.errorToThrow,
  });

  String idToken;
  Object? errorToThrow;
  int signOutCalls = 0;

  @override
  Future<GoogleSignInCredentialToken> authenticate() async {
    final err = errorToThrow;
    if (err != null) {
      throw err;
    }
    return GoogleSignInCredentialToken(idToken: idToken);
  }

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

/// Configurable fake [FirebaseAuthGateway] for testing [FirebaseAuthRepository].
class FakeFirebaseAuthGateway implements FirebaseAuthGateway {
  FakeFirebaseAuthGateway({
    AuthAccountState initialAccount = const AuthAccountState.anonymous(
      uid: 'anon_gateway_1',
    ),
    this.email = 'farmer.ali@gmail.com',
    this.existingUid = 'old_google_uid',
  }) : _current = initialAccount;

  final String email;
  final String existingUid;
  AuthAccountState _current;
  Object? linkError;
  Object? signInError;
  Object? signOutError;
  int _anonCounter = 1;

  final StreamController<AuthAccountState> _controller =
      StreamController<AuthAccountState>.broadcast();

  void dispose() {
    _controller.close();
  }

  @override
  AuthAccountState get currentAccount => _current;

  @override
  Stream<AuthAccountState> get accountChanges => _controller.stream;

  void _emit(AuthAccountState next) {
    _current = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  @override
  Future<AuthAccountState> linkCurrentWithGoogleIdToken(String idToken) async {
    final err = linkError;
    if (err != null) throw err;
    final linked = AuthAccountState(
      status: AccountLinkStatus.google,
      uid: _current.uid,
      maskedEmail: AuthAccountState.maskEmail(email),
    );
    _emit(linked);
    return linked;
  }

  @override
  Future<AuthAccountState> signInWithGoogleCredential({
    PendingGoogleCredential? pendingCredential,
    String? idToken,
  }) async {
    final err = signInError;
    if (err != null) throw err;
    final switched = AuthAccountState(
      status: AccountLinkStatus.google,
      uid: existingUid,
      maskedEmail: AuthAccountState.maskEmail(email),
    );
    _emit(switched);
    return switched;
  }

  @override
  Future<AuthAccountState> signOutToNewAnonymous() async {
    final err = signOutError;
    if (err != null) throw err;
    _anonCounter += 1;
    final anon = AuthAccountState.anonymous(uid: 'anon_gateway_$_anonCounter');
    _emit(anon);
    return anon;
  }
}
