import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/cloud_sync_service.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../account/presentation/account_providers.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../domain/account_auth.dart';
import 'auth_session_provider.dart';
import 'google_account_flow.dart';

/// Screen 3: Google Sign-In onboarding with an honest local guest option.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _busyGoogle = false;
  bool _busyGuest = false;
  String? _statusMessage;
  StatusBannerTone _statusTone = StatusBannerTone.info;

  void _setStatus(String message, StatusBannerTone tone) {
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
      _statusTone = tone;
    });
  }

  String _nextRouteForCurrentProfile() {
    final profile = ref.read(farmProfileProvider);
    return (profile != null && profile.isComplete)
        ? AppRoutes.home
        : AppRoutes.farmSetup;
  }

  Future<void> _finishGoogleOnboarding() async {
    await ref.read(authSessionProvider.notifier).completeGoogleSignIn();
    if (!mounted) return;
    context.go(_nextRouteForCurrentProfile());
  }

  Future<void> _handleContinueWithGoogle() async {
    if (_busyGoogle || _busyGuest) return;
    final l10n = context.l10n;
    setState(() {
      _busyGoogle = true;
      _statusMessage = null;
    });

    try {
      // Reuse an already-linked Google session (for instance after onboarding reset).
      if (ref.read(authAccountStateProvider).isGoogleLinked) {
        if (ref.read(firebaseFirestoreProvider) != null) {
          await ref
              .read(cloudSyncControllerProvider.notifier)
              .waitForSwitchAndSync();
          if (!mounted) return;
        }
        await _finishGoogleOnboarding();
        return;
      }

      final result = await ref.read(authRepositoryProvider).linkWithGoogle();
      if (!mounted) return;

      switch (result) {
        case GoogleLinkSuccess():
          await _finishGoogleOnboarding();
        case GoogleLinkAlreadyInUse(:final pendingCredential):
          await _handleExistingGoogleAccount(pendingCredential);
        case GoogleLinkCancelled():
        case GoogleLinkNetworkError():
        case GoogleLinkPlayServicesUnavailable():
        case GoogleLinkUnknownError():
          final feedback = googleLinkFeedback(l10n, result);
          if (feedback != null) {
            _setStatus(feedback.$1, feedback.$2);
          }
      }
    } finally {
      if (mounted) {
        setState(() => _busyGoogle = false);
      }
    }
  }

  Future<void> _handleExistingGoogleAccount(
    PendingGoogleCredential pendingCredential,
  ) async {
    final l10n = context.l10n;
    final summary = ref.read(anonymousSessionDataSummaryProvider);
    final currentProfile = ref.read(farmProfileProvider);
    final hasSessionData =
        summary.hasAnyData ||
        (currentProfile != null && currentProfile.isComplete);

    if (hasSessionData) {
      setState(() => _busyGoogle = false);
      final confirmed = await showGoogleSwitchConfirmDialog(context, summary);
      if (confirmed != true || !mounted) {
        _setStatus(l10n.accountCancelledMessage, StatusBannerTone.info);
        return;
      }
      setState(() => _busyGoogle = true);
    }

    final switchResult = await performGoogleAccountSwitch(
      ref,
      pendingCredential,
    );
    if (!mounted) return;

    if (switchResult is! GoogleSwitchSuccess) {
      final feedback = googleSwitchFeedback(l10n, switchResult);
      _setStatus(feedback.$1, feedback.$2);
      return;
    }

    // Yield one microtask so authUidStreamProvider delivers the restored UID
    // before waiting for CloudSyncController to reload profile & user data.
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    if (ref.read(firebaseFirestoreProvider) != null) {
      await ref
          .read(cloudSyncControllerProvider.notifier)
          .waitForSwitchAndSync();
      if (!mounted) return;
    }

    await _finishGoogleOnboarding();
  }

  Future<void> _handleContinueAsGuest() async {
    if (_busyGoogle || _busyGuest) return;
    setState(() {
      _busyGuest = true;
      _statusMessage = null;
    });
    try {
      await ref.read(authSessionProvider.notifier).continueAsGuest();
      if (!mounted) return;
      context.go(_nextRouteForCurrentProfile());
    } finally {
      if (mounted) {
        setState(() => _busyGuest = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final account = ref.watch(authAccountStateProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.go(AppRoutes.language);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: FasalAppBar.light(
          title: l10n.loginTitle,
          onBack: () => context.go(AppRoutes.language),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  variant: AppCardVariant.gradient,
                  elevation: AppElevationLevel.medium,
                  borderColor: AppColors.primary.withValues(alpha: 0.28),
                  gradient: const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [AppColors.primaryTint, AppColors.card],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconBadge(
                            icon: Icons.verified_user_rounded,
                            color: AppColors.primary,
                            backgroundColor: AppColors.card,
                            borderColor:
                                AppColors.primary.withValues(alpha: 0.25),
                            size: IconBadgeSize.md,
                          ),
                          const SizedBox(width: AppTokens.spaceMd),
                          Expanded(
                            child: Text(
                              l10n.loginTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSm + 4),
                      Text(
                        l10n.loginSubtitle,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      _BenefitRow(
                        icon: Icons.cloud_done_outlined,
                        text: l10n.loginBenefitBackup,
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      _BenefitRow(
                        icon: Icons.restore_rounded,
                        text: l10n.loginBenefitRestore,
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      _BenefitRow(
                        icon: Icons.lock_outline_rounded,
                        text: l10n.loginPrivacyNote,
                        subtle: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                if (account.isGoogleLinked) ...[
                  StatusBanner(
                    key: const ValueKey('login_already_linked_banner'),
                    tone: StatusBannerTone.good,
                    icon: Icons.check_circle_outline_rounded,
                    message: account.maskedEmail != null
                        ? '${l10n.accountLinkedTitle} (${account.maskedEmail!})'
                        : l10n.accountLinkedTitle,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                if (_statusMessage != null) ...[
                  StatusBanner(
                    key: const ValueKey('login_feedback_banner'),
                    tone: _statusTone,
                    message: _statusMessage!,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                PrimaryButton(
                  key: const ValueKey('login_continue_google_button'),
                  label: l10n.accountContinueWithGoogle,
                  icon: Icons.login_rounded,
                  isLoading: _busyGoogle,
                  onPressed: (_busyGoogle || _busyGuest)
                      ? null
                      : _handleContinueWithGoogle,
                ),
                const SizedBox(height: AppTokens.spaceSm + 4),
                SecondaryButton(
                  key: const ValueKey('login_continue_guest_button'),
                  label: l10n.loginContinueGuest,
                  icon: Icons.person_outline_rounded,
                  onPressed: (_busyGoogle || _busyGuest)
                      ? null
                      : _handleContinueAsGuest,
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  l10n.loginGuestHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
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

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.text,
    this.subtle = false,
  });

  final IconData icon;
  final String text;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            icon,
            size: 20,
            color: subtle ? AppColors.textSecondary : AppColors.primary,
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm + 2),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: subtle ? AppColors.textSecondary : AppColors.textPrimary,
              fontWeight: subtle ? FontWeight.w400 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
