import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/home/presentation/debug_data_screen.dart';
import '../../features/home/presentation/foundation_check_screen.dart';
import '../../features/onboarding/presentation/language_screen.dart';
import '../../features/onboarding/presentation/onboarding_providers.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/profile/presentation/farm_profile_setup_screen.dart';
import '../constants/app_constants.dart';
import 'onboarding_redirect.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Central GoRouter configuration for FasalGuard.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen(onboardingStatusProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(splashCompletedProvider, (_, _) => refreshNotifier.refresh());
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      return resolveOnboardingRedirect(
        location: state.matchedLocation,
        step: ref.read(onboardingStatusProvider),
        splashCompleted: ref.read(splashCompletedProvider),
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.farmSetup,
        builder: (context, state) => const FarmProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const FoundationCheckScreen(),
      ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.debugData,
          builder: (context, state) => const DebugDataScreen(),
        ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
