import 'package:flutter/foundation.dart';

/// Timing preset for planned spray task reminders.
enum SprayReminderTiming {
  off,
  morningOnly,
  eveningAndMorning;

  static SprayReminderTiming fromName(Object? raw) {
    return switch (raw) {
      'off' => SprayReminderTiming.off,
      'morningOnly' => SprayReminderTiming.morningOnly,
      'eveningAndMorning' => SprayReminderTiming.eveningAndMorning,
      _ => SprayReminderTiming.eveningAndMorning,
    };
  }
}

/// Device-local notification preferences (never synced to Firestore).
@immutable
class NotificationSettings {
  const NotificationSettings({
    this.masterEnabled = true,
    this.sprayRemindersEnabled = true,
    this.weatherAlertsEnabled = true,
    this.priceAlertsEnabled = true,
    this.sprayReminderTiming = SprayReminderTiming.eveningAndMorning,
  });

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      masterEnabled: json['masterEnabled'] is bool
          ? json['masterEnabled'] as bool
          : true,
      sprayRemindersEnabled: json['sprayRemindersEnabled'] is bool
          ? json['sprayRemindersEnabled'] as bool
          : true,
      weatherAlertsEnabled: json['weatherAlertsEnabled'] is bool
          ? json['weatherAlertsEnabled'] as bool
          : true,
      priceAlertsEnabled: json['priceAlertsEnabled'] is bool
          ? json['priceAlertsEnabled'] as bool
          : true,
      sprayReminderTiming: SprayReminderTiming.fromName(
        json['sprayReminderTiming'],
      ),
    );
  }

  final bool masterEnabled;
  final bool sprayRemindersEnabled;
  final bool weatherAlertsEnabled;
  final bool priceAlertsEnabled;
  final SprayReminderTiming sprayReminderTiming;

  bool get effectiveSprayRemindersEnabled =>
      masterEnabled &&
      sprayRemindersEnabled &&
      sprayReminderTiming != SprayReminderTiming.off;

  bool get effectiveWeatherAlertsEnabled =>
      masterEnabled && weatherAlertsEnabled;

  bool get effectivePriceAlertsEnabled =>
      masterEnabled && priceAlertsEnabled;

  NotificationSettings copyWith({
    bool? masterEnabled,
    bool? sprayRemindersEnabled,
    bool? weatherAlertsEnabled,
    bool? priceAlertsEnabled,
    SprayReminderTiming? sprayReminderTiming,
  }) {
    return NotificationSettings(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      sprayRemindersEnabled:
          sprayRemindersEnabled ?? this.sprayRemindersEnabled,
      weatherAlertsEnabled: weatherAlertsEnabled ?? this.weatherAlertsEnabled,
      priceAlertsEnabled: priceAlertsEnabled ?? this.priceAlertsEnabled,
      sprayReminderTiming: sprayReminderTiming ?? this.sprayReminderTiming,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'masterEnabled': masterEnabled,
        'sprayRemindersEnabled': sprayRemindersEnabled,
        'weatherAlertsEnabled': weatherAlertsEnabled,
        'priceAlertsEnabled': priceAlertsEnabled,
        'sprayReminderTiming': sprayReminderTiming.name,
      };
}
