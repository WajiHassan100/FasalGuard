import 'package:flutter/foundation.dart';

import 'notification_channel_spec.dart';
import 'notification_permission_state.dart';

/// Representation of a pending scheduled local notification.
///
/// [scheduledAtUtc] is populated by local tracking or test fakes when known
/// (the Android plugin pending list itself returns id/title/body/payload).
@immutable
class PendingNotificationEntry {
  const PendingNotificationEntry({
    required this.id,
    this.title,
    this.body,
    this.payload,
    this.scheduledAtUtc,
  });

  final int id;
  final String? title;
  final String? body;
  final String? payload;
  final DateTime? scheduledAtUtc;
}

/// Immutable request to display or schedule a local notification.
@immutable
class NotificationDispatchRequest {
  const NotificationDispatchRequest({
    required this.id,
    required this.channelId,
    required this.channelName,
    required this.channelDescription,
    required this.title,
    required this.body,
    required this.payload,
    this.highImportance = false,
  });

  final int id;
  final String channelId;
  final String channelName;
  final String channelDescription;
  final String title;
  final String body;
  final String payload;
  final bool highImportance;
}

/// Abstraction over OS local notifications so feature logic stays 100% testable.
abstract interface class NotificationService {
  /// Initializes the underlying notification plugin and launch details.
  Future<void> initialize();

  /// Returns current OS notification permission state.
  Future<NotificationPermissionState> getPermissionStatus();

  /// Requests OS notification permission (POST_NOTIFICATIONS on Android 13+).
  Future<NotificationPermissionState> requestPermission();

  /// Opens the app's system notification settings screen.
  Future<bool> openNotificationSettings();

  /// Creates or refreshes localized Android notification channels.
  Future<void> syncChannels(List<NotificationChannelConfig> channels);

  /// Shows a notification immediately.
  Future<void> showNow(NotificationDispatchRequest request);

  /// Schedules a notification in `Asia/Karachi` with `inexactAllowWhileIdle`.
  ///
  /// Requests whose [scheduledAt] is in the past are ignored cleanly.
  Future<void> scheduleInexactAt(
    NotificationDispatchRequest request, {
    required DateTime scheduledAt,
  });

  /// Cancels a scheduled or shown notification by [id].
  Future<void> cancel(int id);

  /// Cancels all scheduled and displayed notifications.
  Future<void> cancelAll();

  /// Lists currently pending scheduled notifications.
  Future<List<PendingNotificationEntry>> listPending();

  /// Broadcasts route payload strings when the user taps a notification.
  Stream<String> get tapPayloads;

  /// Returns the tap payload if the app was cold-started by a notification.
  Future<String?> consumeInitialTapPayload();

  /// Releases streams and internal state.
  void dispose();
}
