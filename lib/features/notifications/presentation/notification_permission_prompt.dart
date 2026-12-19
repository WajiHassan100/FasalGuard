import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/notification_permission_state.dart';
import 'notification_service_providers.dart';

/// Prompts the farmer with a short explanation before the Android permission
/// dialog, shown at most once automatically (first spray task or price alert).
Future<void> maybePromptNotificationPermission(
  BuildContext context,
  WidgetRef ref,
) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final currentStatus = await ref
      .read(notificationPermissionProvider.notifier)
      .refresh();
  if (!context.mounted || currentStatus.isGranted) return;
  if (currentStatus == NotificationPermissionState.permanentlyDenied) return;

  final alreadyPrompted =
      prefs?.getBool(AppStorageKeys.notificationRationalePrompted) ?? false;
  if (alreadyPrompted) return;

  await prefs?.setBool(AppStorageKeys.notificationRationalePrompted, true);
  if (!context.mounted) return;

  final l10n = context.l10n;
  final shouldAsk = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('notification_permission_rationale_dialog'),
      title: Text(l10n.notificationsPermissionTitle),
      content: Text(l10n.notificationsPermissionBody),
      actions: [
        TextButton(
          key: const ValueKey('notification_permission_not_now'),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.notificationsPermissionNotNow),
        ),
        FilledButton(
          key: const ValueKey('notification_permission_allow'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.notificationsPermissionAllow),
        ),
      ],
    ),
  );

  if (shouldAsk == true) {
    await ref.read(notificationPermissionProvider.notifier).requestPermission();
  }
}

/// Calm status card explaining notification permission state and next action.
class NotificationPermissionCard extends ConsumerWidget {
  const NotificationPermissionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(notificationPermissionProvider);

    final (tone, title, actionLabel, onAction) = switch (status) {
      NotificationPermissionState.granted => (
        StatusBannerTone.good,
        l10n.notificationsPermissionStatusGranted,
        null,
        null,
      ),
      NotificationPermissionState.notAsked => (
        StatusBannerTone.info,
        '${l10n.notificationsPermissionStatusNotAsked}. ${l10n.notificationsPermissionBody}',
        l10n.notificationsPermissionAllow,
        () => ref
            .read(notificationPermissionProvider.notifier)
            .requestPermission(),
      ),
      NotificationPermissionState.denied => (
        StatusBannerTone.caution,
        '${l10n.notificationsPermissionStatusDenied}. ${l10n.notificationsPermissionDeniedHelper}',
        l10n.notificationsPermissionAllow,
        () => ref
            .read(notificationPermissionProvider.notifier)
            .requestPermission(),
      ),
      NotificationPermissionState.permanentlyDenied => (
        StatusBannerTone.warning,
        '${l10n.notificationsPermissionStatusPermanentlyDenied}. ${l10n.notificationsPermissionDeniedHelper}',
        l10n.notificationsPermissionOpenSettings,
        () => ref.read(notificationPermissionProvider.notifier).openSettings(),
      ),
    };

    return AppCard(
      key: const ValueKey('notification_permission_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusBanner(tone: tone, message: title),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppTokens.spaceMd),
            if (status == NotificationPermissionState.permanentlyDenied)
              SecondaryButton(
                key: const ValueKey('notification_open_settings_button'),
                icon: Icons.settings_outlined,
                label: actionLabel,
                onPressed: onAction,
              )
            else
              PrimaryButton(
                key: const ValueKey('notification_request_permission_button'),
                icon: Icons.notifications_active_outlined,
                label: actionLabel,
                onPressed: onAction,
              ),
          ],
          if (status == NotificationPermissionState.denied) ...[
            const SizedBox(height: AppTokens.spaceSm),
            TextButton.icon(
              key: const ValueKey('notification_denied_open_settings_link'),
              onPressed: () => ref
                  .read(notificationPermissionProvider.notifier)
                  .openSettings(),
              icon: const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              label: Text(l10n.notificationsPermissionOpenSettings),
            ),
          ],
        ],
      ),
    );
  }
}
