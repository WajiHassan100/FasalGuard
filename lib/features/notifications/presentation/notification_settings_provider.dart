import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/locale_provider.dart';
import '../domain/notification_settings.dart';

/// Persists device-local notification settings in [SharedPreferences].
class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  @override
  NotificationSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs?.getString(AppStorageKeys.notificationSettings);
    if (raw == null || raw.trim().isEmpty) {
      return const NotificationSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return NotificationSettings.fromJson(decoded);
      }
    } catch (_) {
      // Fall back to safe defaults if stored prefs are corrupt.
    }
    return const NotificationSettings();
  }

  Future<void> reload() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.reload();
    final raw = prefs?.getString(AppStorageKeys.notificationSettings);
    if (raw == null || raw.trim().isEmpty) {
      state = const NotificationSettings();
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        state = NotificationSettings.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt read and keep safe defaults.
    }
  }

  Future<void> _update(NotificationSettings next) async {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString(
      AppStorageKeys.notificationSettings,
      jsonEncode(next.toJson()),
    );
  }

  Future<void> setMasterEnabled(bool enabled) =>
      _update(state.copyWith(masterEnabled: enabled));

  Future<void> setSprayRemindersEnabled(bool enabled) =>
      _update(state.copyWith(sprayRemindersEnabled: enabled));

  Future<void> setWeatherAlertsEnabled(bool enabled) =>
      _update(state.copyWith(weatherAlertsEnabled: enabled));

  Future<void> setPriceAlertsEnabled(bool enabled) =>
      _update(state.copyWith(priceAlertsEnabled: enabled));

  Future<void> setSprayReminderTiming(SprayReminderTiming timing) =>
      _update(state.copyWith(sprayReminderTiming: timing));
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
      NotificationSettingsNotifier.new,
    );
