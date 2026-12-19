import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/cloud_sync_service.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/domain/account_auth.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../notifications/presentation/notification_inbox_provider.dart';
import '../../notifications/presentation/reminder_sync_providers.dart';
import '../../profile/presentation/plan_providers.dart';
import 'account_providers.dart';

/// Account & Cloud Backup screen (`/account`) allowing farmers to link their
/// temporary session with Google, switch back to a saved Google account after
/// reinstall, or sign out to a fresh temporary session.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _busy = false;
  String? _statusMessage;
  StatusBannerTone _statusTone = StatusBannerTone.info;

  void _setStatus(String message, StatusBannerTone tone) {
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
      _statusTone = tone;
    });
  }

  Future<void> _handleContinueWithGoogle() async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    final repo = ref.read(authRepositoryProvider);
    final result = await repo.linkWithGoogle();
    if (!mounted) return;

    switch (result) {
      case GoogleLinkSuccess():
        setState(() => _busy = false);
        _setStatus(l10n.accountLinkSuccessMessage, StatusBannerTone.good);
      case GoogleLinkCancelled():
        setState(() => _busy = false);
        _setStatus(l10n.accountCancelledMessage, StatusBannerTone.info);
      case GoogleLinkNetworkError():
        setState(() => _busy = false);
        _setStatus(l10n.accountOfflineError, StatusBannerTone.warning);
      case GoogleLinkPlayServicesUnavailable():
        setState(() => _busy = false);
        _setStatus(l10n.accountPlayServicesError, StatusBannerTone.warning);
      case GoogleLinkUnknownError():
        setState(() => _busy = false);
        _setStatus(l10n.accountUnknownError, StatusBannerTone.warning);
      case GoogleLinkAlreadyInUse(:final pendingCredential):
        setState(() => _busy = false);
        final summary = ref.read(anonymousSessionDataSummaryProvider);
        final confirmed = await _showSwitchConfirmDialog(summary);
        if (confirmed != true || !mounted) return;
        await _executeAccountSwitch(pendingCredential);
    }
  }

  Future<void> _executeAccountSwitch(
    PendingGoogleCredential pendingCredential,
  ) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await ref.read(cloudSyncControllerProvider.notifier).prepareForUidChange();
      final result = await ref
          .read(authRepositoryProvider)
          .signInWithGoogleReplacingSession(
            pendingCredential: pendingCredential,
          );
      if (!mounted) return;
      switch (result) {
        case GoogleSwitchSuccess():
          _setStatus(l10n.accountSwitchSuccessMessage, StatusBannerTone.good);
        case GoogleSwitchCancelled():
          _setStatus(l10n.accountCancelledMessage, StatusBannerTone.info);
        case GoogleSwitchNetworkError():
          _setStatus(l10n.accountOfflineError, StatusBannerTone.warning);
        case GoogleSwitchPlayServicesUnavailable():
          _setStatus(l10n.accountPlayServicesError, StatusBannerTone.warning);
        case GoogleSwitchUnknownError():
          _setStatus(l10n.accountUnknownError, StatusBannerTone.warning);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSignOut() async {
    if (_busy) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('account_sign_out_dialog'),
        title: Text(l10n.accountSignOutDialogTitle),
        content: Text(l10n.accountSignOutDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          FilledButton(
            key: const ValueKey('account_confirm_sign_out'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.accountSignOutButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final outgoingUid = ref.read(currentUidProvider);
      await ref.read(cloudSyncControllerProvider.notifier).prepareForUidChange();
      final result = await ref
          .read(authRepositoryProvider)
          .signOutToNewAnonymous();
      if (result is SignOutSuccess) {
        await ref.read(demoProProvider.notifier).clearForUid(outgoingUid);
        await ref
            .read(notificationInboxProvider.notifier)
            .clearForUid(outgoingUid);
        await ref.read(reminderSyncServiceProvider).clearForUid(outgoingUid);
      }
      if (!mounted) return;
      switch (result) {
        case SignOutSuccess():
          _setStatus(l10n.accountSignOutSuccessMessage, StatusBannerTone.info);
        case SignOutNetworkError():
          _setStatus(l10n.accountOfflineError, StatusBannerTone.warning);
        case SignOutUnknownError():
          _setStatus(l10n.accountUnknownError, StatusBannerTone.warning);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _showSwitchConfirmDialog(AnonymousSessionDataSummary summary) {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('account_switch_dialog'),
        title: Text(l10n.accountSwitchDialogTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.accountSwitchDialogBody),
            if (summary.hasAnyData) ...[
              const SizedBox(height: AppTokens.spaceSm),
              StatusBanner(
                key: const ValueKey('account_switch_data_warning'),
                tone: StatusBannerTone.caution,
                message: l10n.accountSwitchDialogDataWarning(
                  summary.totalItems,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          FilledButton(
            key: const ValueKey('account_confirm_switch'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.accountSwitchConfirmButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final account = ref.watch(authAccountStateProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(title: l10n.accountScreenTitle),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            AppTokens.spaceXl,
          ),
          children: [
            AppCard(
              key: const ValueKey('account_status_card'),
              variant: AppCardVariant.gradient,
              elevation: AppElevationLevel.medium,
              borderColor: account.isGoogleLinked
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : AppColors.accent.withValues(alpha: 0.7),
              gradient: account.isGoogleLinked
                  ? const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [AppColors.primaryTint, AppColors.card],
                    )
                  : AppColors.goldAccentGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge(
                        icon: account.isGoogleLinked
                            ? Icons.verified_user_rounded
                            : Icons.phonelink_lock_outlined,
                        color: account.isGoogleLinked
                            ? AppColors.primary
                            : AppColors.soilBrown,
                        backgroundColor: AppColors.card,
                        borderColor: account.isGoogleLinked
                            ? AppColors.primary.withValues(alpha: 0.25)
                            : AppColors.accent.withValues(alpha: 0.4),
                        size: IconBadgeSize.md,
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusChip(
                              level: account.isGoogleLinked
                                  ? StatusLevel.healthy
                                  : StatusLevel.attention,
                              label: account.isGoogleLinked
                                  ? l10n.accountLinkedTitle
                                  : l10n.accountTemporaryTitle,
                            ),
                            if (account.isGoogleLinked &&
                                account.maskedEmail != null) ...[
                              const SizedBox(height: AppTokens.spaceXs),
                              Text(
                                account.maskedEmail!,
                                key: const ValueKey('account_masked_email'),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    account.isGoogleLinked
                        ? l10n.accountLinkedBody
                        : l10n.accountTemporaryBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceLg),
                  if (account.isGoogleLinked) ...[
                    if (_busy) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: AppTokens.spaceSm),
                    ],
                    SecondaryButton(
                      key: const ValueKey('account_sign_out_button'),
                      icon: Icons.logout_rounded,
                      label: l10n.accountSignOutButton,
                      onPressed: _busy ? null : _handleSignOut,
                    ),
                  ] else
                    PrimaryButton(
                      key: const ValueKey('account_continue_google_button'),
                      isLoading: _busy,
                      icon: Icons.account_circle_outlined,
                      label: l10n.accountContinueWithGoogle,
                      onPressed: _busy ? null : _handleContinueWithGoogle,
                    ),
                ],
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AppTokens.spaceMd),
              StatusBanner(
                key: const ValueKey('account_feedback_banner'),
                tone: _statusTone,
                message: _statusMessage!,
              ),
            ],
            const SizedBox(height: AppTokens.spaceLg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.accountInfoBackupTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  _InfoRow(
                    icon: Icons.merge_type_rounded,
                    text: l10n.accountInfoBackupPoint1,
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  _InfoRow(
                    icon: Icons.restore_rounded,
                    text: l10n.accountInfoBackupPoint2,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: AppTokens.spaceSm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
