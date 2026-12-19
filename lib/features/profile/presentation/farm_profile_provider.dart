import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../crop_doctor/domain/scan_quota.dart';
import '../data/firestore_profile_repository.dart';
import '../data/profile_repository.dart';
import '../domain/farm_profile.dart';

/// Server-controlled subscription tier read from `users/{uid}.plan`.
class CloudUserPlanNotifier extends Notifier<SubscriptionPlan> {
  @override
  SubscriptionPlan build() => SubscriptionPlan.free;

  void setPlan(SubscriptionPlan plan) {
    if (state != plan) {
      state = plan;
    }
  }
}

final cloudUserPlanProvider =
    NotifierProvider<CloudUserPlanNotifier, SubscriptionPlan>(
      CloudUserPlanNotifier.new,
    );

/// Provides the active [ProfileRepository] implementation (Firestore in cloud
/// runtime / L1a tests; SharedPreferences fallback in isolated legacy tests).
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  if (firestore != null) {
    return FirestoreProfileRepository(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
    );
  }
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesProfileRepository(prefs);
});

/// Holds and persists the farmer's farm profile.
class FarmProfileNotifier extends Notifier<FarmProfile?> {
  int _mutationEpoch = 0;

  @override
  FarmProfile? build() {
    final repo = ref.watch(profileRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is FirestoreProfileRepository) {
      if (uid != null && uid.isNotEmpty) {
        Future.microtask(reload);
      }
      return repo.loadProfile();
    }
    return repo.loadProfile();
  }

  Future<void> reload() async {
    final repo = ref.read(profileRepositoryProvider);
    final startEpoch = _mutationEpoch;
    if (repo is FirestoreProfileRepository) {
      final doc = await repo.hydrate();
      if (!ref.mounted) return;
      if (doc == null) {
        // Offline cache miss: sync state to whatever cache remains for current UID.
        if (startEpoch == _mutationEpoch) {
          state = repo.loadProfile();
        }
        return;
      }
      if (startEpoch == _mutationEpoch) {
        state = doc.profile;
      }
      ref.read(cloudUserPlanProvider.notifier).setPlan(doc.plan);
      return;
    }
    state = repo.loadProfile();
  }

  Future<void> saveProfile(FarmProfile profile) async {
    _mutationEpoch += 1;
    state = profile;
    await ref.read(profileRepositoryProvider).saveProfile(profile);
  }

  Future<void> clearProfile() async {
    _mutationEpoch += 1;
    state = null;
    await ref.read(profileRepositoryProvider).clearProfile();
  }
}

final farmProfileProvider = NotifierProvider<FarmProfileNotifier, FarmProfile?>(
  FarmProfileNotifier.new,
);
