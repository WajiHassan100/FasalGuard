import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firestore_providers.dart';
import '../../../core/router/app_router.dart';
import '../../onboarding/domain/onboarding_step.dart';
import '../../onboarding/presentation/onboarding_providers.dart';
import '../domain/notification_route_parser.dart';
import 'notification_service_providers.dart';

/// Coordinates warm and cold-start notification tap payloads with onboarding
/// and cloud-auth router gates so deep-linked screens open safely.
class NotificationTapCoordinator {
  NotificationTapCoordinator(this._ref);

  final Ref _ref;
  StreamSubscription<String>? _tapSub;
  String? _pendingPayload;
  bool _initialized = false;
  bool _disposed = false;

  Future<void> start() async {
    if (_initialized || _disposed) return;
    _initialized = true;

    final service = _ref.read(notificationServiceProvider);
    await service.initialize();
    if (_disposed) return;

    _tapSub = service.tapPayloads.listen(_enqueuePayload);

    final launchPayload = await service.consumeInitialTapPayload();
    if (_disposed) return;
    if (launchPayload != null && launchPayload.isNotEmpty) {
      _enqueuePayload(launchPayload);
    }
  }

  void _enqueuePayload(String rawPayload) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) return;
    _pendingPayload = trimmed;
    tryNavigateIfReady();
  }

  /// Navigates to the pending notification route once splash, cloud auth, and
  /// onboarding are complete.
  void tryNavigateIfReady() {
    if (_disposed) return;
    final payload = _pendingPayload;
    if (payload == null) return;

    final splashCompleted = _ref.read(splashCompletedProvider);
    final step = _ref.read(onboardingStatusProvider);
    final requiresAuth = _ref.read(requiresCloudAuthGateProvider);
    final uid = _ref.read(currentUidProvider);
    final cloudBlocked = requiresAuth && (uid == null || uid.trim().isEmpty);

    if (!splashCompleted || step != OnboardingStep.done || cloudBlocked) {
      return;
    }

    _pendingPayload = null;
    final route = NotificationRouteParser.resolveTargetRoute(payload);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      final router = _ref.read(appRouterProvider);
      final currentUri = router.routeInformationProvider.value.uri.toString();
      if (currentUri != route) {
        if (NotificationRouteParser.usesShellBranch(route)) {
          router.go(route);
        } else {
          router.push(route);
        }
      }
    });
  }

  void dispose() {
    _disposed = true;
    unawaited(_tapSub?.cancel());
  }
}

final notificationTapCoordinatorProvider =
    Provider<NotificationTapCoordinator>((ref) {
      final coordinator = NotificationTapCoordinator(ref);
      ref.listen<bool>(splashCompletedProvider, (_, _) {
        coordinator.tryNavigateIfReady();
      });
      ref.listen<OnboardingStep>(onboardingStatusProvider, (_, _) {
        coordinator.tryNavigateIfReady();
      });
      ref.listen<String?>(currentUidProvider, (_, _) {
        coordinator.tryNavigateIfReady();
      });
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });
