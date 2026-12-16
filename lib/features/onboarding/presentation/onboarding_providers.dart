import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../domain/onboarding_step.dart';

/// Persists whether the farmer explicitly completed the language step.
///
/// Kept separate from [localeControllerProvider] so first launch always shows
/// the language selection screen.
class LanguageChosenNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getBool(AppStorageKeys.languageChosen) ?? false;
  }

  Future<void> markChosen() async {
    if (state) return;
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setBool(AppStorageKeys.languageChosen, true);
  }

  Future<void> reset() async {
    state = false;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.remove(AppStorageKeys.languageChosen);
  }
}

final languageChosenProvider = NotifierProvider<LanguageChosenNotifier, bool>(
  LanguageChosenNotifier.new,
);

/// Tracks whether the startup splash display duration has elapsed.
class SplashCompletedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markCompleted() {
    if (!state) {
      state = true;
    }
  }

  void reset() {
    state = false;
  }
}

final splashCompletedProvider = NotifierProvider<SplashCompletedNotifier, bool>(
  SplashCompletedNotifier.new,
);

/// Computes the next incomplete onboarding step.
final onboardingStatusProvider = Provider<OnboardingStep>((ref) {
  final languageChosen = ref.watch(languageChosenProvider);
  final session = ref.watch(authSessionProvider);
  final profile = ref.watch(farmProfileProvider);

  if (!languageChosen) {
    return OnboardingStep.languageNeeded;
  }
  if (!session.loggedIn) {
    return OnboardingStep.loginNeeded;
  }
  if (profile == null || !profile.isComplete) {
    return OnboardingStep.profileNeeded;
  }
  return OnboardingStep.done;
});
