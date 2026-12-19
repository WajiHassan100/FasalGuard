import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/notification_channel_spec.dart';
import '../domain/notification_permission_state.dart';
import '../domain/notification_service.dart';

/// Production [NotificationService] backed by `flutter_local_notifications`
/// and `Asia/Karachi` scheduling via `timezone`.
class LocalNotificationsService implements NotificationService {
  LocalNotificationsService({
    FlutterLocalNotificationsPlugin? plugin,
    this.preferences,
    MethodChannel? systemChannel,
    DateTime Function()? now,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _systemChannel =
           systemChannel ?? const MethodChannel('com.fasalguard.app/system'),
       _now = now ?? DateTime.now;

  final FlutterLocalNotificationsPlugin _plugin;
  final SharedPreferences? preferences;
  final MethodChannel _systemChannel;
  final DateTime Function() _now;

  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  Future<void>? _initFuture;
  String? _initialLaunchPayload;
  bool _initialPayloadConsumed = false;
  bool _disposed = false;

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin {
    if (!_isSupportedMobileHost) return null;
    return _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin
    >();
  }

  @override
  Future<void> initialize() {
    return _initFuture ??= _initializeInternal();
  }

  Future<void> _initializeInternal() async {
    KarachiTime.karachiTzLocation();
    if (!_isSupportedMobileHost) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_fasalguard'),
      ),
      onDidReceiveNotificationResponse: _handleResponse,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload?.trim();
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.isNotEmpty) {
      _initialLaunchPayload = launchPayload;
    }
  }

  bool get _isSupportedMobileHost => !kIsWeb && Platform.isAndroid;

  void _handleResponse(NotificationResponse response) {
    final payload = response.payload?.trim();
    if (payload == null || payload.isEmpty) return;
    if (!_disposed && !_tapController.isClosed) {
      _tapController.add(payload);
    }
  }

  @override
  Future<NotificationPermissionState> getPermissionStatus() async {
    await initialize();
    if (!_isSupportedMobileHost) {
      return NotificationPermissionState.granted;
    }

    final enabled = await _androidPlugin?.areNotificationsEnabled();
    if (enabled == true) {
      return NotificationPermissionState.granted;
    }

    final askedBefore =
        preferences?.getBool(AppStorageKeys.notificationPermissionAsked) ??
        false;
    final showRationale = await _shouldShowNotificationRationale();
    if (showRationale) {
      return NotificationPermissionState.denied;
    }
    return askedBefore
        ? NotificationPermissionState.permanentlyDenied
        : NotificationPermissionState.notAsked;
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    await initialize();
    if (!_isSupportedMobileHost) {
      return NotificationPermissionState.granted;
    }

    final alreadyEnabled = await _androidPlugin?.areNotificationsEnabled();
    if (alreadyEnabled == true) {
      return NotificationPermissionState.granted;
    }

    await preferences?.setBool(
      AppStorageKeys.notificationPermissionAsked,
      true,
    );
    await _androidPlugin?.requestNotificationsPermission();

    final enabledAfter = await _androidPlugin?.areNotificationsEnabled();
    if (enabledAfter == true) {
      return NotificationPermissionState.granted;
    }

    final showRationale = await _shouldShowNotificationRationale();
    return showRationale
        ? NotificationPermissionState.denied
        : NotificationPermissionState.permanentlyDenied;
  }

  Future<bool> _shouldShowNotificationRationale() async {
    if (!_isSupportedMobileHost) return false;
    try {
      final result = await _systemChannel.invokeMethod<bool>(
        'shouldShowNotificationRationale',
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openNotificationSettings() async {
    if (!_isSupportedMobileHost) return false;
    try {
      final opened = await _systemChannel.invokeMethod<bool>(
        'openNotificationSettings',
      );
      if (opened == true) return true;
    } catch (_) {
      // Fall through to plugin helper below.
    }
    try {
      return await _plugin.openAppNotificationSettings() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> syncChannels(List<NotificationChannelConfig> channels) async {
    await initialize();
    if (!_isSupportedMobileHost) return;
    final android = _androidPlugin;
    if (android == null) return;
    for (final channel in channels) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channel.id,
          channel.name,
          description: channel.description,
          importance: channel.highImportance
              ? Importance.high
              : Importance.defaultImportance,
        ),
      );
    }
  }

  @override
  Future<void> showNow(NotificationDispatchRequest request) async {
    await initialize();
    if (!_isSupportedMobileHost) return;
    await _plugin.show(
      id: request.id,
      title: request.title,
      body: request.body,
      notificationDetails: _detailsFor(request),
      payload: request.payload,
    );
  }

  @override
  Future<void> scheduleInexactAt(
    NotificationDispatchRequest request, {
    required DateTime scheduledAt,
  }) async {
    await initialize();
    if (!_isSupportedMobileHost) return;
    if (!scheduledAt.toUtc().isAfter(_now().toUtc())) {
      return;
    }
    final tzDate = KarachiTime.toTzDateTime(scheduledAt);
    await _plugin.zonedSchedule(
      id: request.id,
      title: request.title,
      body: request.body,
      scheduledDate: tzDate,
      notificationDetails: _detailsFor(request),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: request.payload,
    );
  }

  NotificationDetails _detailsFor(NotificationDispatchRequest request) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        request.channelId,
        request.channelName,
        channelDescription: request.channelDescription,
        icon: 'ic_stat_fasalguard',
        importance: request.highImportance
            ? Importance.high
            : Importance.defaultImportance,
        priority: request.highImportance
            ? Priority.high
            : Priority.defaultPriority,
        styleInformation: BigTextStyleInformation(request.body),
      ),
    );
  }

  @override
  Future<void> cancel(int id) async {
    await initialize();
    if (!_isSupportedMobileHost) return;
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    if (!_isSupportedMobileHost) return;
    await _plugin.cancelAll();
  }

  @override
  Future<List<PendingNotificationEntry>> listPending() async {
    await initialize();
    if (!_isSupportedMobileHost) return const [];
    final pending = await _plugin.pendingNotificationRequests();
    return List<PendingNotificationEntry>.unmodifiable(
      pending.map(
        (entry) => PendingNotificationEntry(
          id: entry.id,
          title: entry.title,
          body: entry.body,
          payload: entry.payload,
        ),
      ),
    );
  }

  @override
  Stream<String> get tapPayloads => _tapController.stream;

  @override
  Future<String?> consumeInitialTapPayload() async {
    await initialize();
    if (_initialPayloadConsumed) return null;
    _initialPayloadConsumed = true;
    return _initialLaunchPayload;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_tapController.close());
  }
}
