import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/agent/presentation/debug_agent_console_screen.dart';
import '../../features/admin/presentation/admin_tools_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/crop_doctor/presentation/crop_doctor_screen.dart';
import '../../features/crop_doctor/presentation/diagnosis_result_screen.dart';
import '../../features/home/presentation/debug_data_screen.dart';
import '../../features/home/presentation/home_dashboard_screen.dart';
import '../../features/mandi/presentation/mandi_rates_screen.dart';
import '../../features/mandi/presentation/sell_advisor_screen.dart';
import '../../features/notifications/presentation/notification_center_screen.dart';
import '../../features/onboarding/presentation/language_screen.dart';
import '../../features/onboarding/presentation/onboarding_providers.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/orders/presentation/order_tracking_screen.dart';
import '../../features/orders/presentation/orders_list_screen.dart';
import '../../features/profile/presentation/about_data_screen.dart';
import '../../features/profile/presentation/farm_profile_setup_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/scheduler/presentation/spray_scheduler_screen.dart';
import '../../features/store/presentation/product_detail_screen.dart';
import '../../features/store/presentation/store_screen.dart';
import '../../features/voice/presentation/debug_tts_spike_screen.dart';
import '../../features/voice/presentation/voice_assistant_screen.dart';
import '../../shared/widgets/app_shell_scaffold.dart';
import '../constants/app_constants.dart';
import '../data/firestore_providers.dart';
import 'onboarding_redirect.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Central GoRouter configuration for FasalGuard.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen(onboardingStatusProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(splashCompletedProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(currentUidProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(requiresCloudAuthGateProvider, (_, _) => refreshNotifier.refresh());
  ref.onDispose(refreshNotifier.dispose);

  late final GoRouter router;
  router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final requiresAuth = ref.read(requiresCloudAuthGateProvider);
      final uid = ref.read(currentUidProvider);
      final cloudAuthBlocked = requiresAuth && (uid == null || uid.trim().isEmpty);

      // During a refreshListenable re-evaluation (`NavigatingType.restore`),
      // go_router re-parses the shell's URI without its imperative push stack.
      // Inspect `currentConfiguration` so an active pushed `/account` or debug
      // screen stays visible when a UID change temporarily clears FarmProfile.
      var effectiveLocation = state.topRoute?.path ?? state.matchedLocation;
      if (effectiveLocation != AppRoutes.account &&
          effectiveLocation != AppRoutes.notifications &&
          effectiveLocation != AppRoutes.aboutData &&
          effectiveLocation != AppRoutes.debugData &&
          effectiveLocation != AppRoutes.debugAgent &&
          effectiveLocation != AppRoutes.debugTts) {
        effectiveLocation = state.matchedLocation;
      }
      final infoState = router.routeInformationProvider.value.state;
      final currentConfig = router.routerDelegate.currentConfiguration;
      if (infoState is! RouteInformationState && currentConfig.isNotEmpty) {
        final topMatch = currentConfig.matches.last;
        if (topMatch is ImperativeRouteMatch) {
          final pushedPath = topMatch.route.path;
          if (pushedPath == AppRoutes.account ||
              pushedPath == AppRoutes.notifications ||
              pushedPath == AppRoutes.aboutData ||
              pushedPath == AppRoutes.debugData ||
              pushedPath == AppRoutes.debugAgent ||
              pushedPath == AppRoutes.debugTts) {
            effectiveLocation = pushedPath;
          }
        }
      }

      return resolveOnboardingRedirect(
        location: effectiveLocation,
        step: ref.read(onboardingStatusProvider),
        splashCompleted: ref.read(splashCompletedProvider),
        cloudAuthBlocked: cloudAuthBlocked,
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
                builder: (context, state) => const CropDoctorScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mandi,
                builder: (context, state) => const MandiRatesScreen(),
                routes: [
                  GoRoute(
                    path: 'advisor',
                    builder: (context, state) => SellAdvisorScreen(
                      initialCropId: state.uri.queryParameters['cropId'],
                      initialCityId: state.uri.queryParameters['cityId'],
                    ),
                  ),
                ],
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
                    builder: (context, state) => ProductDetailScreen(
                      productId: state.pathParameters['id']!,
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
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.cropDoctorResult,
        builder: (context, state) => DiagnosisResultScreen(
          scanId: state.pathParameters['scanId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: AppRoutes.scheduler,
        builder: (context, state) => SpraySchedulerScreen(
          highlightedTaskId: state.uri.queryParameters['taskId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.orders,
        builder: (context, state) => const OrdersListScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (context, state) => OrderTrackingScreen(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const AdminToolsScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.aboutData,
        builder: (context, state) => const AboutDataScreen(),
      ),
      GoRoute(
        path: AppRoutes.voice,
        builder: (context, state) => const VoiceAssistantScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationCenterScreen(),
      ),
      if (kDebugMode) ...[
        GoRoute(
          path: AppRoutes.debugData,
          builder: (context, state) => const DebugDataScreen(),
        ),
        GoRoute(
          path: AppRoutes.debugAgent,
          builder: (context, state) => const DebugAgentConsoleScreen(),
        ),
        GoRoute(
          path: AppRoutes.debugTts,
          builder: (context, state) => const DebugTtsSpikeScreen(),
        ),
      ],
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
