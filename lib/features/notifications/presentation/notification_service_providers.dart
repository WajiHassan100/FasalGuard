import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../data/local_notifications_service.dart';
import '../domain/notification_channel_spec.dart';
import '../domain/notification_permission_state.dart';
import '../domain/notification_service.dart';

/// Clock used across notification scheduling, alerts, and inbox formatting.
final notificationNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Singleton local notifications service (overridden with a fake in tests).
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = LocalNotificationsService(
    preferences: ref.watch(sharedPreferencesProvider),
    now: ref.watch(notificationNowProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Tracks and updates the Android 13+ notification permission state.
class NotificationPermissionNotifier
    extends Notifier<NotificationPermissionState> {
  @override
  NotificationPermissionState build() {
    Future.microtask(refresh);
    return NotificationPermissionState.notAsked;
  }

  Future<NotificationPermissionState> refresh() async {
    final service = ref.read(notificationServiceProvider);
    final status = await service.getPermissionStatus();
    if (ref.mounted) {
      state = status;
    }
    return status;
  }

  Future<NotificationPermissionState> requestPermission() async {
    final service = ref.read(notificationServiceProvider);
    final status = await service.requestPermission();
    if (ref.mounted) {
      state = status;
    }
    return status;
  }

  Future<bool> openSettings() {
    return ref.read(notificationServiceProvider).openNotificationSettings();
  }
}

final notificationPermissionProvider = NotifierProvider<
  NotificationPermissionNotifier,
  NotificationPermissionState
>(NotificationPermissionNotifier.new);

/// Synchronizes localized Android channels whenever app language changes.
Future<void> syncLocalizedNotificationChannels(
  NotificationService service,
  AppLanguage language,
) async {
  final l10n = lookupAppLocalizations(language.locale);
  await service.syncChannels(buildNotificationChannelConfigs(l10n));
}
