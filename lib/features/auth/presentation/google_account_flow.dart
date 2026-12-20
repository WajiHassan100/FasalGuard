import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/cloud_sync_service.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/account_auth.dart';
import 'auth_session_provider.dart';

/// Maps a failed or cancelled [GoogleLinkResult] into a calm localized banner
/// message and tone, or `null` when linking succeeded or needs a switch prompt.
(String message, StatusBannerTone tone)? googleLinkFeedback(
  AppLocalizations l10n,
  GoogleLinkResult result,
) {
  return switch (result) {
    GoogleLinkSuccess() || GoogleLinkAlreadyInUse() => null,
    GoogleLinkCancelled() => (
      l10n.accountCancelledMessage,
      StatusBannerTone.info,
    ),
    GoogleLinkNetworkError() => (
      l10n.accountOfflineError,
      StatusBannerTone.warning,
    ),
    GoogleLinkPlayServicesUnavailable() => (
      l10n.accountPlayServicesError,
      StatusBannerTone.warning,
    ),
    GoogleLinkUnknownError() => (
      l10n.accountUnknownError,
      StatusBannerTone.warning,
    ),
  };
}

/// Maps a [GoogleSignInSwitchResult] into a localized banner message and tone.
(String message, StatusBannerTone tone) googleSwitchFeedback(
  AppLocalizations l10n,
  GoogleSignInSwitchResult result,
) {
  return switch (result) {
    GoogleSwitchSuccess() => (
      l10n.accountSwitchSuccessMessage,
      StatusBannerTone.good,
    ),
    GoogleSwitchCancelled() => (
      l10n.accountCancelledMessage,
      StatusBannerTone.info,
    ),
    GoogleSwitchNetworkError() => (
      l10n.accountOfflineError,
      StatusBannerTone.warning,
    ),
    GoogleSwitchPlayServicesUnavailable() => (
      l10n.accountPlayServicesError,
      StatusBannerTone.warning,
    ),
    GoogleSwitchUnknownError() => (
      l10n.accountUnknownError,
      StatusBannerTone.warning,
    ),
  };
}

/// Confirms before abandoning local temporary-session items to switch UIDs.
Future<bool?> showGoogleSwitchConfirmDialog(
  BuildContext context,
  AnonymousSessionDataSummary summary,
) {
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

/// Clears per-user caches before replacing the active Firebase session with an
/// existing Google account credential.
Future<GoogleSignInSwitchResult> performGoogleAccountSwitch(
  WidgetRef ref,
  PendingGoogleCredential pendingCredential,
) async {
  await ref.read(cloudSyncControllerProvider.notifier).prepareForUidChange();
  return ref.read(authRepositoryProvider).signInWithGoogleReplacingSession(
    pendingCredential: pendingCredential,
  );
}
