import 'package:flutter/foundation.dart';

import '../../features/onboarding/domain/onboarding_step.dart';
import '../constants/app_constants.dart';

/// Pure redirect resolver for onboarding and deep-link route protection.
String? resolveOnboardingRedirect({
  required String location,
  required OnboardingStep step,
  required bool splashCompleted,
  bool cloudAuthBlocked = false,
}) {
  if (cloudAuthBlocked) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  if (location == AppRoutes.splash) {
    return splashCompleted ? step.targetRoute : null;
  }

  if (kDebugMode &&
      (location == AppRoutes.debugData ||
          location == AppRoutes.debugAgent ||
          location == AppRoutes.debugTts)) {
    return null;
  }

  return switch (step) {
    OnboardingStep.languageNeeded =>
      location == AppRoutes.language ? null : AppRoutes.language,
    OnboardingStep.loginNeeded =>
      (location == AppRoutes.login || location == AppRoutes.language)
          ? null
          : AppRoutes.login,
    OnboardingStep.profileNeeded =>
      (location == AppRoutes.farmSetup || location == AppRoutes.account)
          ? null
          : AppRoutes.farmSetup,
    OnboardingStep.done =>
      _isCompletedUserAllowedRoute(location) ? null : AppRoutes.home,
  };
}

bool _isCompletedUserAllowedRoute(String location) {
  if (location == AppRoutes.home ||
      location == AppRoutes.cropDoctor ||
      location == AppRoutes.mandi ||
      location == AppRoutes.mandiAdvisor ||
      location == AppRoutes.scheduler ||
      location == AppRoutes.store ||
      location == AppRoutes.cart ||
      location == AppRoutes.orders ||
      location == AppRoutes.profile ||
      location == AppRoutes.account ||
      location == AppRoutes.farmSetup ||
      location == AppRoutes.voice ||
      location == AppRoutes.notifications ||
      location == AppRoutes.aboutData ||
      location == AppRoutes.admin) {
    return true;
  }
  return location.startsWith('${AppRoutes.store}/product/') ||
      location.startsWith('${AppRoutes.orders}/') ||
      location.startsWith('${AppRoutes.cropDoctor}/result/');
}
