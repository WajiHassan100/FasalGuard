import 'package:flutter/foundation.dart';

import '../../../core/l10n/generated/app_localizations.dart';

/// Stable Android notification channel identifiers.
abstract final class NotificationChannelIds {
  static const String sprayReminders = 'spray_reminders';
  static const String weatherAlerts = 'weather_alerts';
  static const String priceAlerts = 'price_alerts';
}

/// Configuration for one local notification channel.
@immutable
class NotificationChannelConfig {
  const NotificationChannelConfig({
    required this.id,
    required this.name,
    required this.description,
    this.highImportance = false,
  });

  final String id;
  final String name;
  final String description;
  final bool highImportance;
}

/// Builds the localized Android channel specs from [l10n].
List<NotificationChannelConfig> buildNotificationChannelConfigs(
  AppLocalizations l10n,
) {
  return <NotificationChannelConfig>[
    NotificationChannelConfig(
      id: NotificationChannelIds.sprayReminders,
      name: l10n.notificationsChannelSprayName,
      description: l10n.notificationsChannelSprayDesc,
      highImportance: false,
    ),
    NotificationChannelConfig(
      id: NotificationChannelIds.weatherAlerts,
      name: l10n.notificationsChannelWeatherName,
      description: l10n.notificationsChannelWeatherDesc,
      highImportance: true,
    ),
    NotificationChannelConfig(
      id: NotificationChannelIds.priceAlerts,
      name: l10n.notificationsChannelPriceName,
      description: l10n.notificationsChannelPriceDesc,
      highImportance: false,
    ),
  ];
}
