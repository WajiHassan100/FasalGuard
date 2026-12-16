import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../data/profile_repository.dart';
import '../domain/farm_profile.dart';

/// Provides the active [ProfileRepository] implementation.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesProfileRepository(prefs);
});

/// Holds and persists the farmer's farm profile.
class FarmProfileNotifier extends Notifier<FarmProfile?> {
  @override
  FarmProfile? build() {
    return ref.watch(profileRepositoryProvider).loadProfile();
  }

  Future<void> saveProfile(FarmProfile profile) async {
    state = profile;
    await ref.read(profileRepositoryProvider).saveProfile(profile);
  }

  Future<void> clearProfile() async {
    state = null;
    await ref.read(profileRepositoryProvider).clearProfile();
  }
}

final farmProfileProvider = NotifierProvider<FarmProfileNotifier, FarmProfile?>(
  FarmProfileNotifier.new,
);
