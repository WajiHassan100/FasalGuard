import 'package:firebase_auth/firebase_auth.dart';

import '../domain/account_auth.dart';

/// Exception raised when linking fails because the Google account is already
/// owned by a different Firebase UID; carries an opaque credential to switch.
class AuthCredentialAlreadyInUseException implements Exception {
  const AuthCredentialAlreadyInUseException(this.pendingCredential);

  final PendingGoogleCredential pendingCredential;
}

/// Thin Firebase Auth abstraction allowing `FirebaseAuthRepository` to be tested
/// deterministically without network or Firebase Console calls.
abstract interface class FirebaseAuthGateway {
  AuthAccountState get currentAccount;
  Stream<AuthAccountState> get accountChanges;

  Future<AuthAccountState> linkCurrentWithGoogleIdToken(String idToken);

  Future<AuthAccountState> signInWithGoogleCredential({
    PendingGoogleCredential? pendingCredential,
    String? idToken,
  });

  Future<AuthAccountState> signOutToNewAnonymous();
}

/// Production [FirebaseAuthGateway] backed by `FirebaseAuth.instance`.
class LiveFirebaseAuthGateway implements FirebaseAuthGateway {
  LiveFirebaseAuthGateway(this._auth);

  final FirebaseAuth _auth;
  bool _inSignOutTransition = false;

  @override
  AuthAccountState get currentAccount => _mapUser(_auth.currentUser);

  @override
  Stream<AuthAccountState> get accountChanges => _auth
      .userChanges()
      .where((user) => !(_inSignOutTransition && user == null))
      .map(_mapUser)
      .distinct();

  static AuthAccountState _mapUser(User? user) {
    if (user == null) {
      return const AuthAccountState.anonymous(uid: null);
    }
    String? googleEmail;
    var hasGoogleProvider = false;
    for (final info in user.providerData) {
      if (info.providerId == GoogleAuthProvider.PROVIDER_ID) {
        hasGoogleProvider = true;
        if (info.email != null && info.email!.trim().isNotEmpty) {
          googleEmail = info.email;
        }
      }
    }
    if (!hasGoogleProvider) {
      return AuthAccountState.anonymous(uid: user.uid);
    }
    return AuthAccountState(
      status: AccountLinkStatus.google,
      uid: user.uid,
      maskedEmail: AuthAccountState.maskEmail(googleEmail ?? user.email),
    );
  }

  @override
  Future<AuthAccountState> linkCurrentWithGoogleIdToken(String idToken) async {
    var user = _auth.currentUser;
    if (user == null) {
      final anon = await _auth.signInAnonymously();
      user = anon.user;
    }
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Could not obtain current Firebase user.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    try {
      final linked = await user.linkWithCredential(credential);
      return _mapUser(linked.user ?? _auth.currentUser);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        throw AuthCredentialAlreadyInUseException(
          PendingGoogleCredential(e.credential ?? credential),
        );
      }
      if (e.code == 'provider-already-linked') {
        final mapped = _mapUser(_auth.currentUser);
        if (mapped.isGoogleLinked) {
          return mapped;
        }
      }
      rethrow;
    }
  }

  @override
  Future<AuthAccountState> signInWithGoogleCredential({
    PendingGoogleCredential? pendingCredential,
    String? idToken,
  }) async {
    final AuthCredential credential;
    if (pendingCredential?.rawCredential is AuthCredential) {
      credential = pendingCredential!.rawCredential! as AuthCredential;
    } else if (idToken != null && idToken.trim().isNotEmpty) {
      credential = GoogleAuthProvider.credential(idToken: idToken);
    } else {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Missing Google credential for sign-in.',
      );
    }

    final signedIn = await _auth.signInWithCredential(credential);
    return _mapUser(signedIn.user ?? _auth.currentUser);
  }

  @override
  Future<AuthAccountState> signOutToNewAnonymous() async {
    _inSignOutTransition = true;
    try {
      await _auth.signOut();
      final created = await _auth.signInAnonymously();
      return _mapUser(created.user ?? _auth.currentUser);
    } finally {
      _inSignOutTransition = false;
    }
  }
}
