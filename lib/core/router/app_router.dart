import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/presentation/foundation_check_screen.dart';
import '../constants/app_constants.dart';

/// Central GoRouter configuration for FasalGuard.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.foundation,
    routes: [
      GoRoute(
        path: AppRoutes.foundation,
        builder: (context, state) => const FoundationCheckScreen(),
      ),
    ],
  );
});
