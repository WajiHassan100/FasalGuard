import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/notification_channel_spec.dart';
import '../domain/notification_inbox_item.dart';
import '../domain/notification_service.dart';
import '../domain/notification_settings.dart';
import 'notification_inbox_provider.dart';
import 'notification_permission_prompt.dart';
import 'notification_service_providers.dart';
import 'notification_settings_provider.dart';

const MethodChannel _systemSettingsChannel = MethodChannel(
  'com.fasalguard.app/system',
);

/// Modal bottom sheet allowing the farmer to inspect permission status,
/// toggle channels and spray reminder timing, adjust Oppo/ColorOS battery
/// settings, and send a sample test notification.
class NotificationSettingsSheet extends ConsumerStatefulWidget {
  const NotificationSettingsSheet({
    super.key,
    this.onOpenAppSettings,
  });

  /// Optional override for widget tests (defaults to `com.fasalguard.app/system`).
  final Future<bool> Function()? onOpenAppSettings;

  @override
  ConsumerState<NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState
    extends ConsumerState<NotificationSettingsSheet> {
  bool _sendingTest = false;

  Future<void> _openAppSettings() async {
    final override = widget.onOpenAppSettings;
    if (override != null) {
      await override();
      return;
    }
    try {
      await _systemSettingsChannel.invokeMethod<bool>('openAppSettings');
    } catch (_) {
      await ref.read(notificationPermissionProvider.notifier).openSettings();
    }
  }

  Future<void> _sendTestNotification() async {
    if (_sendingTest) return;
    setState(() => _sendingTest = true);
    try {
      final l10n = context.l10n;
      final service = ref.read(notificationServiceProvider);
      final language = ref.read(localeControllerProvider);
      final nowUtc = ref.read(notificationNowProvider)().toUtc();

      await service.initialize();
      await syncLocalizedNotificationChannels(service, language);

      final notificationId =
          900000 + (nowUtc.millisecondsSinceEpoch % 100000);
      await service.showNow(
        NotificationDispatchRequest(
          id: notificationId,
          channelId: NotificationChannelIds.sprayReminders,
          channelName: l10n.notificationsChannelSprayName,
          channelDescription: l10n.notificationsChannelSprayDesc,
          title: l10n.notificationsTestTitle,
          body: l10n.notificationsTestBody,
          payload: AppRoutes.notifications,
        ),
      );

      await ref.read(notificationInboxProvider.notifier).addItem(
            NotificationInboxItem(
              id: 'test_${nowUtc.microsecondsSinceEpoch}',
              type: NotificationInboxType.test,
              title: l10n.notificationsTestTitle,
              body: l10n.notificationsTestBody,
              payload: AppRoutes.notifications,
              createdAt: nowUtc,
            ),
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.notificationsTestSentSnack)),
        );
    } finally {
      if (mounted) {
        setState(() => _sendingTest = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(notificationSettingsProvider);
    final notifier = ref.read(notificationSettingsProvider.notifier);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceSm,
              AppTokens.spaceXs,
              AppTokens.spaceXs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.notificationsSettingsTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('notifications_settings_close'),
                  constraints: const BoxConstraints(
                    minWidth: AppTokens.touchTargetMin,
                    minHeight: AppTokens.touchTargetMin,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceMd,
                AppTokens.spaceMd,
                AppTokens.spaceXl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NotificationPermissionCard(),
                  const SizedBox(height: AppTokens.spaceMd),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceSm,
                      vertical: AppTokens.spaceXs,
                    ),
                    child: SwitchListTile.adaptive(
                      key: const ValueKey('notifications_master_switch'),
                      value: settings.masterEnabled,
                      activeTrackColor: AppColors.primary,
                      onChanged: notifier.setMasterEnabled,
                      title: Text(
                        l10n.notificationsMasterToggle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        l10n.notificationsMasterSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceSm,
                      vertical: AppTokens.spaceSm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.spaceSm,
                            vertical: AppTokens.spaceXs,
                          ),
                          child: Text(
                            l10n.notificationsCategoriesHeading,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.soilBrown,
                            ),
                          ),
                        ),
                        SwitchListTile.adaptive(
                          key: const ValueKey('notifications_spray_switch'),
                          value: settings.sprayRemindersEnabled,
                          activeTrackColor: AppColors.primary,
                          onChanged: settings.masterEnabled
                              ? notifier.setSprayRemindersEnabled
                              : null,
                          title: Text(l10n.notificationsChannelSprayName),
                          subtitle: Text(
                            l10n.notificationsChannelSprayDesc,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile.adaptive(
                          key: const ValueKey('notifications_weather_switch'),
                          value: settings.weatherAlertsEnabled,
                          activeTrackColor: AppColors.primary,
                          onChanged: settings.masterEnabled
                              ? notifier.setWeatherAlertsEnabled
                              : null,
                          title: Text(l10n.notificationsChannelWeatherName),
                          subtitle: Text(
                            l10n.notificationsChannelWeatherDesc,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile.adaptive(
                          key: const ValueKey('notifications_price_switch'),
                          value: settings.priceAlertsEnabled,
                          activeTrackColor: AppColors.primary,
                          onChanged: settings.masterEnabled
                              ? notifier.setPriceAlertsEnabled
                              : null,
                          title: Text(l10n.notificationsChannelPriceName),
                          subtitle: Text(
                            l10n.notificationsChannelPriceDesc,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.notificationsSprayTimingHeading,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.soilBrown,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        _TimingOptionTile(
                          key: const ValueKey('notifications_timing_evening'),
                          label: l10n.notificationsTimingEveningAndMorning,
                          selected:
                              settings.sprayReminderTiming ==
                              SprayReminderTiming.eveningAndMorning,
                          enabled:
                              settings.masterEnabled &&
                              settings.sprayRemindersEnabled,
                          onTap: () => notifier.setSprayReminderTiming(
                            SprayReminderTiming.eveningAndMorning,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        _TimingOptionTile(
                          key: const ValueKey('notifications_timing_morning'),
                          label: l10n.notificationsTimingMorningOnly,
                          selected:
                              settings.sprayReminderTiming ==
                              SprayReminderTiming.morningOnly,
                          enabled:
                              settings.masterEnabled &&
                              settings.sprayRemindersEnabled,
                          onTap: () => notifier.setSprayReminderTiming(
                            SprayReminderTiming.morningOnly,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        _TimingOptionTile(
                          key: const ValueKey('notifications_timing_off'),
                          label: l10n.notificationsTimingOff,
                          selected:
                              settings.sprayReminderTiming ==
                              SprayReminderTiming.off,
                          enabled:
                              settings.masterEnabled &&
                              settings.sprayRemindersEnabled,
                          onTap: () => notifier.setSprayReminderTiming(
                            SprayReminderTiming.off,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  PrimaryButton(
                    key: const ValueKey('notifications_send_test_button'),
                    label: l10n.notificationsSendTestButton,
                    icon: Icons.notifications_active_outlined,
                    isLoading: _sendingTest,
                    onPressed: _sendingTest ? null : _sendTestNotification,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  AppCard(
                    key: const ValueKey('notifications_battery_card'),
                    backgroundColor: AppColors.surfaceTint,
                    borderColor: AppColors.border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.battery_saver_rounded,
                              color: AppColors.soilBrown,
                            ),
                            const SizedBox(width: AppTokens.spaceSm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.notificationsBatteryTitle,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.notificationsBatteryBody,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        SecondaryButton(
                          key: const ValueKey('notifications_open_app_settings'),
                          label: l10n.notificationsOpenAppSettings,
                          icon: Icons.tune_rounded,
                          onPressed: _openAppSettings,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimingOptionTile extends StatelessWidget {
  const _TimingOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fgColor = !enabled
        ? AppColors.textMuted
        : selected
        ? AppColors.primaryDark
        : AppColors.textPrimary;

    return Material(
      color: selected && enabled ? AppColors.primarySoft : AppColors.card,
      borderRadius: BorderRadius.circular(AppTokens.chipRadius),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppTokens.chipRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppTokens.touchTargetMin,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceSm + 4,
              vertical: AppTokens.spaceSm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.chipRadius),
              border: Border.all(
                color: selected && enabled
                    ? AppColors.primary
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: !enabled
                      ? AppColors.textMuted
                      : selected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: fgColor,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
