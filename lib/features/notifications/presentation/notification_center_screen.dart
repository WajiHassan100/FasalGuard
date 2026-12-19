import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/notification_inbox_item.dart';
import '../domain/notification_permission_state.dart';
import '../domain/notification_route_parser.dart';
import 'notification_inbox_provider.dart';
import 'notification_permission_prompt.dart';
import 'notification_service_providers.dart';
import 'notification_settings_sheet.dart';

/// Optional builder hook overridden in Step 6 to show full notification settings.
final notificationSettingsSheetBuilderProvider =
    Provider<Widget Function(BuildContext)?>((ref) => null);

/// In-app Notification Center (`/notifications`) showing up to 50 latest alerts
/// and reminders for the active account.
class NotificationCenterScreen extends ConsumerWidget {
  const NotificationCenterScreen({super.key});

  Future<void> _openSettingsSheet(BuildContext context, WidgetRef ref) async {
    final customBuilder = ref.read(notificationSettingsSheetBuilderProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.cardRadius),
        ),
      ),
      builder: (sheetContext) {
        return customBuilder?.call(sheetContext) ??
            const NotificationSettingsSheet();
      },
    );
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('notifications_clear_dialog'),
        title: Text(l10n.notificationsClearConfirmTitle),
        content: Text(l10n.notificationsClearConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          FilledButton(
            key: const ValueKey('notifications_confirm_clear'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.notificationsClearAll),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(notificationInboxProvider.notifier).clearAll();
    }
  }

  Future<void> _onTapItem(
    BuildContext context,
    WidgetRef ref,
    NotificationInboxItem item,
  ) async {
    await ref.read(notificationInboxProvider.notifier).markRead(item.id);
    if (!context.mounted) return;
    final route = NotificationRouteParser.resolveTargetRoute(item.payload);
    if (route == AppRoutes.notifications) return;
    if (NotificationRouteParser.usesShellBranch(route)) {
      context.go(route);
    } else {
      await context.push(route);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final inboxAsync = ref.watch(notificationInboxProvider);
    final permission = ref.watch(notificationPermissionProvider);
    final now = ref.watch(notificationNowProvider)();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(
        title: l10n.notificationsTitle,
        actions: [
          IconButton(
            key: const ValueKey('notifications_settings_button'),
            tooltip: l10n.notificationsSettingsTooltip,
            constraints: const BoxConstraints(
              minWidth: AppTokens.touchTargetMin,
              minHeight: AppTokens.touchTargetMin,
            ),
            onPressed: () => _openSettingsSheet(context, ref),
            icon: const Icon(
              Icons.settings_outlined,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: inboxAsync.when(
          loading: () => const _InboxLoadingView(),
          error: (_, _) => ListView(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            children: [
              if (!permission.isGranted) ...[
                const NotificationPermissionCard(),
                const SizedBox(height: AppTokens.spaceMd),
              ],
              ErrorStateCard(
                message: l10n.notificationsLoadError,
                retryLabel: l10n.retryLabel,
                onRetry: () =>
                    ref.read(notificationInboxProvider.notifier).reload(),
              ),
            ],
          ),
          data: (items) {
            final unreadCount = items.where((i) => !i.isRead).length;
            if (items.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                children: [
                  if (!permission.isGranted) ...[
                    const NotificationPermissionCard(),
                    const SizedBox(height: AppTokens.spaceMd),
                  ],
                  EmptyStateCard(
                    key: const ValueKey('notifications_empty_state'),
                    icon: Icons.notifications_none_rounded,
                    illustration: EmptyIllustrationKind.alerts,
                    title: l10n.notificationsEmptyTitle,
                    subtitle: l10n.notificationsEmptySubtitle,
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceMd,
                AppTokens.spaceMd,
                AppTokens.spaceXl,
              ),
              itemCount: items.length + 1 + (permission.isGranted ? 0 : 1),
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppTokens.spaceSm),
              itemBuilder: (context, index) {
                var cursor = index;
                if (!permission.isGranted) {
                  if (cursor == 0) {
                    return const NotificationPermissionCard();
                  }
                  cursor -= 1;
                }

                if (cursor == 0) {
                  return _InboxActionHeader(
                    unreadCount: unreadCount,
                    onMarkAllRead: unreadCount > 0
                        ? () => ref
                            .read(notificationInboxProvider.notifier)
                            .markAllRead()
                        : null,
                    onClearAll: () => _confirmClearAll(context, ref),
                  );
                }

                final item = items[cursor - 1];
                return _NotificationInboxCard(
                  item: item,
                  timeLabel: _formatKarachiTimestamp(
                    item.createdAt,
                    now: now,
                    language: lang,
                    todayLabel: l10n.notificationsTodayLabel,
                    yesterdayLabel: l10n.notificationsYesterdayLabel,
                  ),
                  onTap: () => _onTapItem(context, ref, item),
                );
              },
            );
          },
        ),
      ),
    );
  }

  static String _formatKarachiTimestamp(
    DateTime instant, {
    required DateTime now,
    required AppLanguage language,
    required String todayLabel,
    required String yesterdayLabel,
  }) {
    final itemDay = KarachiTime.karachiDay(instant);
    final todayDay = KarachiTime.karachiDay(now);
    final yesterdayDay = todayDay.subtract(const Duration(days: 1));
    final clockText = KarachiTime.formatWallClock12h(instant);

    if (itemDay == todayDay) {
      return '$todayLabel • $clockText';
    }
    if (itemDay == yesterdayDay) {
      return '$yesterdayLabel • $clockText';
    }
    final wall = KarachiTime.wallClock(instant);
    final dateLocale = language == AppLanguage.urdu ? 'ur' : 'en';
    final dayLabel = DateFormat('d MMM', dateLocale).format(wall);
    return '$dayLabel • $clockText';
  }
}

class _InboxLoadingView extends StatelessWidget {
  const _InboxLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      children: const [
        _LoadingSkeletonCard(),
        SizedBox(height: AppTokens.spaceSm),
        _LoadingSkeletonCard(),
      ],
    );
  }
}

class _LoadingSkeletonCard extends StatelessWidget {
  const _LoadingSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Row(
        children: [
          CircleAvatar(radius: 20, backgroundColor: AppColors.primarySoft),
          SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 14,
                  width: 140,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.primarySoft),
                  ),
                ),
                SizedBox(height: 8),
                SizedBox(
                  height: 12,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.background),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InboxActionHeader extends StatelessWidget {
  const _InboxActionHeader({
    required this.unreadCount,
    required this.onMarkAllRead,
    required this.onClearAll,
  });

  final int unreadCount;
  final VoidCallback? onMarkAllRead;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppTokens.spaceSm,
      runSpacing: AppTokens.spaceXs,
      children: [
        Text(
          l10n.notificationsUnreadCount(unreadCount),
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Wrap(
          spacing: AppTokens.spaceXs,
          runSpacing: AppTokens.spaceXs,
          children: [
            TextButton.icon(
              key: const ValueKey('notifications_mark_all_read'),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppTokens.touchTargetMin,
                  AppTokens.touchTargetMin,
                ),
              ),
              onPressed: onMarkAllRead,
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: Text(l10n.notificationsMarkAllRead),
            ),
            TextButton.icon(
              key: const ValueKey('notifications_clear_all'),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppTokens.touchTargetMin,
                  AppTokens.touchTargetMin,
                ),
                foregroundColor: AppColors.warningText,
              ),
              onPressed: onClearAll,
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: Text(l10n.notificationsClearAll),
            ),
          ],
        ),
      ],
    );
  }
}

class _NotificationInboxCard extends StatelessWidget {
  const _NotificationInboxCard({
    required this.item,
    required this.timeLabel,
    required this.onTap,
  });

  final NotificationInboxItem item;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final (icon, iconBg, iconColor) = switch (item.type) {
      NotificationInboxType.sprayReminder => (
        Icons.opacity_rounded,
        AppColors.primarySoft,
        AppColors.primary,
      ),
      NotificationInboxType.weatherAlert => (
        Icons.thunderstorm_rounded,
        item.isSimulated ? AppColors.accentSoft : AppColors.warningSoft,
        item.isSimulated ? AppColors.soilBrown : AppColors.warningRed,
      ),
      NotificationInboxType.priceAlert => (
        Icons.trending_up_rounded,
        AppColors.primarySoft,
        AppColors.primary,
      ),
      NotificationInboxType.test => (
        Icons.notifications_active_outlined,
        AppColors.accentSoft,
        AppColors.soilBrown,
      ),
    };

    return AppCard(
      key: ValueKey('notification_item_${item.id}'),
      onTap: onTap,
      borderColor: item.isRead
          ? AppColors.border
          : AppColors.primary.withValues(alpha: 0.45),
      backgroundColor: item.isRead
          ? AppColors.card
          : AppColors.primarySoft.withValues(alpha: 0.32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppTokens.chipRadius),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: item.isRead
                              ? FontWeight.w600
                              : FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (!item.isRead) ...[
                      const SizedBox(width: AppTokens.spaceXs),
                      Container(
                        key: ValueKey('notification_unread_dot_${item.id}'),
                        margin: const EdgeInsets.only(top: 6),
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Wrap(
                  spacing: AppTokens.spaceXs,
                  runSpacing: AppTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      timeLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (item.isSimulated)
                      StatusChip(
                        level: StatusLevel.attention,
                        label: l10n.notificationsSimulatedTag,
                      ),
                    if (item.isSampleData)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.spaceSm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceTint,
                          borderRadius: BorderRadius.circular(
                            AppTokens.chipRadius,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          l10n.notificationsSampleTag,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
