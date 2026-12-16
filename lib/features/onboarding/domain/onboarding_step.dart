import '../../../core/constants/app_constants.dart';

/// Current step required in the first-time farmer onboarding sequence.
enum OnboardingStep {
  languageNeeded,
  loginNeeded,
  profileNeeded,
  done;

  String get targetRoute => switch (this) {
    OnboardingStep.languageNeeded => AppRoutes.language,
    OnboardingStep.loginNeeded => AppRoutes.login,
    OnboardingStep.profileNeeded => AppRoutes.farmSetup,
    OnboardingStep.done => AppRoutes.home,
  };
}
