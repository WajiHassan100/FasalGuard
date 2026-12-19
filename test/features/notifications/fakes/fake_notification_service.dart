import 'dart:async';

import 'package:fasalguard/features/notifications/domain/notification_channel_spec.dart';
import 'package:fasalguard/features/notifications/domain/notification_permission_state.dart';
import 'package:fasalguard/features/notifications/domain/notification_service.dart';

/// In-memory fake [NotificationService] for deterministic unit & widget tests.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({
    NotificationPermissionState initialPermission =
        NotificationPermissionState.granted,
    NotificationPermissionState? requestResult,
    this.initialTapPayload,
    this.onOpenSettings,
  }) : permissionStatus = initialPermission,
       requestPermissionResult = requestResult ?? initialPermission;

  NotificationPermissionState permissionStatus;
  NotificationPermissionState requestPermissionResult;
  String? initialTapPayload;
  bool Function()? onOpenSettings;

  bool initialized = false;
  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  int openSettingsCalls = 0;
  int cancelAllCalls = 0;

  final List<NotificationChannelConfig> syncedChannels = [];
  final List<NotificationDispatchRequest> shown = [];
  final Map<int, ({NotificationDispatchRequest request, DateTime scheduledAt})>
  scheduled = {};
  final List<int> cancelledIds = [];

  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  bool _initialConsumed = false;
  bool _disposed = false;

  void emitTap(String payload) {
    if (!_disposed && !_tapController.isClosed) {
      _tapController.add(payload);
    }
  }

  @override
  Future<void> initialize() async {
    initialized = true;
    initializeCalls += 1;
  }

  @override
  Future<NotificationPermissionState> getPermissionStatus() async {
    return permissionStatus;
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    requestPermissionCalls += 1;
    permissionStatus = requestPermissionResult;
    return permissionStatus;
  }

  @override
  Future<bool> openNotificationSettings() async {
    openSettingsCalls += 1;
    return onOpenSettings?.call() ?? true;
  }

  @override
  Future<void> syncChannels(List<NotificationChannelConfig> channels) async {
    syncedChannels
      ..clear()
      ..addAll(channels);
  }

  @override
  Future<void> showNow(NotificationDispatchRequest request) async {
    shown.add(request);
  }

  @override
  Future<void> scheduleInexactAt(
    NotificationDispatchRequest request, {
    required DateTime scheduledAt,
  }) async {
    scheduled[request.id] = (
      request: request,
      scheduledAt: scheduledAt.toUtc(),
    );
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls += 1;
    scheduled.clear();
  }

  @override
  Future<List<PendingNotificationEntry>> listPending() async {
    return scheduled.values
        .map(
          (entry) => PendingNotificationEntry(
            id: entry.request.id,
            title: entry.request.title,
            body: entry.request.body,
            payload: entry.request.payload,
            scheduledAtUtc: entry.scheduledAt,
          ),
        )
        .toList(growable: false);
  }

  @override
  Stream<String> get tapPayloads => _tapController.stream;

  @override
  Future<String?> consumeInitialTapPayload() async {
    if (_initialConsumed) return null;
    _initialConsumed = true;
    return initialTapPayload;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_tapController.close());
  }
}
