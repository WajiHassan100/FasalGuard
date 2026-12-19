import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/auth_session_provider.dart';
import '../services/firebase_startup_service.dart';
import 'firebase_instances.dart';
import 'not_signed_in.dart';

export 'firebase_instances.dart';

/// Live stream of the active Firebase user's UID across link, switch, sign-out,
/// and FakeAuthRepository tests.
final authUidStreamProvider = StreamProvider<String?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final auth = ref.watch(firebaseAuthProvider);
  if (repo is! SharedPreferencesAuthRepository) {
    return () async* {
      yield repo.currentAccount.uid;
      yield* repo.accountChanges.map((state) => state.uid).distinct();
    }();
  }
  if (auth == null) {
    return Stream<String?>.value(null);
  }
  return auth.userChanges().map((user) => user?.uid).distinct();
});

/// Current signed-in Firebase UID (anonymous or authenticated), or null if not signed in.
final currentUidProvider = Provider<String?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final streamed = ref.watch(authUidStreamProvider);
  final auth = ref.watch(firebaseAuthProvider);

  if (repo is! SharedPreferencesAuthRepository) {
    if (streamed is AsyncData<String?>) {
      return streamed.value;
    }
    return repo.currentAccount.uid ?? ref.watch(firebaseStartupControllerProvider).uid;
  }

  if (auth != null) {
    if (streamed is AsyncData<String?>) {
      return streamed.value;
    }
    return ref.watch(firebaseStartupControllerProvider).uid ?? auth.currentUser?.uid;
  }

  return ref.watch(firebaseStartupControllerProvider).uid;
});

/// Helper reading the current UID or throwing a typed [NotSignedIn] error.
String requireCurrentUid(Ref ref, {String operation = 'cloud_operation'}) {
  final uid = ref.read(currentUidProvider);
  if (uid == null || uid.trim().isEmpty) {
    throw NotSignedIn(operation);
  }
  return uid;
}
