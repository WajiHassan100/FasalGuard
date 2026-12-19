import '../../../core/constants/app_constants.dart';

/// Validates and normalizes notification tap payload strings into safe routes.
///
/// Payloads are always plain route strings (e.g. `/scheduler?taskId=t1`,
/// `/mandi/advisor?cropId=wheat&cityId=multan`, or `/notifications`).
abstract final class NotificationRouteParser {
  /// Resolves a notification payload into a safe route inside the app.
  ///
  /// Any unknown, empty, or external URI falls back to [AppRoutes.notifications].
  static String resolveTargetRoute(String? rawPayload) {
    final trimmed = rawPayload?.trim() ?? '';
    if (trimmed.isEmpty) {
      return AppRoutes.notifications;
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || parsed.hasScheme || parsed.hasAuthority) {
      return AppRoutes.notifications;
    }

    final path = parsed.path;
    if (path == AppRoutes.scheduler) {
      final taskId = parsed.queryParameters['taskId']?.trim();
      return AppRoutes.schedulerPath(
        taskId: (taskId != null && taskId.isNotEmpty) ? taskId : null,
      );
    }

    if (path == AppRoutes.mandiAdvisor) {
      final cropId = parsed.queryParameters['cropId']?.trim();
      final cityId = parsed.queryParameters['cityId']?.trim();
      return AppRoutes.mandiAdvisorPath(
        cropId: (cropId != null && cropId.isNotEmpty) ? cropId : null,
        cityId: (cityId != null && cityId.isNotEmpty) ? cityId : null,
      );
    }

    if (path == AppRoutes.notifications) {
      return AppRoutes.notifications;
    }

    return AppRoutes.notifications;
  }

  /// Whether [resolvedRoute] lives inside the main `StatefulShellRoute`
  /// (and therefore must use `go(...)` rather than `push(...)` to avoid
  /// nesting a second shell instance onto the root Navigator).
  static bool usesShellBranch(String resolvedRoute) {
    final path = Uri.tryParse(resolvedRoute)?.path ?? resolvedRoute;
    return path == AppRoutes.mandi ||
        path == AppRoutes.mandiAdvisor ||
        path == AppRoutes.home ||
        path == AppRoutes.cropDoctor ||
        path == AppRoutes.store ||
        path == AppRoutes.profile;
  }
}
