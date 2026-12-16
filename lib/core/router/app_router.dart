import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/home/presentation/debug_data_screen.dart';
import '../../features/home/presentation/home_dashboard_screen.dart';
import '../../features/onboarding/presentation/language_screen.dart';
import '../../features/onboarding/presentation/onboarding_providers.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/profile/presentation/farm_profile_setup_screen.dart';
import '../../features/store/presentation/store_screen.dart';
import '../../shared/widgets/app_shell_scaffold.dart';
import '../../shared/widgets/coming_soon_tab_screen.dart';
import '../constants/app_constants.dart';
import '../l10n/l10n_ext.dart';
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final path = state.uri.path;
          final isRootTab = path == AppRoutes.home ||
              path == AppRoutes.cropDoctor ||
              path == AppRoutes.mandi ||
              path == AppRoutes.store ||
              path == AppRoutes.profile;
          return AppShellScaffold(
            navigationShell: navigationShell,
            showVoiceFab: isRootTab,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.cropDoctor,
                builder: (context, state) => ComingSoonTabScreen(
                  title: context.l10n.cropDoctorFullTitle,
                  moduleNumber: 8,
                  icon: Icons.biotech_rounded,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mandi,
                builder: (context, state) => ComingSoonTabScreen(
                  title: context.l10n.mandiRatesTitle,
                  moduleNumber: 5,
                  icon: Icons.trending_up_rounded,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.store,
                builder: (context, state) => const StoreScreen(),
                routes: [
                  GoRoute(
                    path: 'product/:id',
                    builder: (context, state) => ComingSoonTabScreen(
                      title: context.l10n.agriStoreTitle,
                      moduleNumber: 4,
                      icon: Icons.inventory_2_outlined,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => ComingSoonTabScreen(
                  title: context.l10n.farmerProfileTitle,
                  moduleNumber: 11,
                  icon: Icons.person_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => ComingSoonTabScreen(
          title: context.l10n.cartTitle,
          moduleNumber: 4,
          icon: Icons.shopping_cart_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.orders,
        builder: (context, state) => ComingSoonTabScreen(
          title: context.l10n.myOrdersTitle,
          moduleNumber: 4,
          icon: Icons.receipt_long_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (context, state) => ComingSoonTabScreen(
          title: context.l10n.myOrdersTitle,
          moduleNumber: 4,
          icon: Icons.local_shipping_outlined,
        ),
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
