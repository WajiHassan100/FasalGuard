import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/presentation/auth_session_provider.dart';

/// Temporary Profile tab wrapper exposing the `/account` backup entry card
/// alongside the Module 11 placeholder.
class ProfilePlaceholderScreen extends ConsumerWidget {
  const ProfilePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final account = ref.watch(authAccountStateProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.shell(title: l10n.farmerProfileTitle),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            96,
          ),
          children: [
            AppCard(
              key: const ValueKey('profile_account_card'),
              borderColor: account.isGoogleLinked
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : AppColors.accent.withValues(alpha: 0.55),
              onTap: () => context.push(AppRoutes.account),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: account.isGoogleLinked
                          ? AppColors.primarySoft
                          : AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                    ),
                    child: Icon(
                      account.isGoogleLinked
                          ? Icons.verified_user_rounded
                          : Icons.account_circle_outlined,
                      color: account.isGoogleLinked
                          ? AppColors.primary
                          : AppColors.soilBrown,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.profileAccountCardTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          account.isGoogleLinked
                              ? l10n.profileAccountStatusGoogle
                              : l10n.profileAccountStatusAnonymous,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: account.isGoogleLinked
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        if (account.isGoogleLinked) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.logout_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  l10n.accountSignOutButton,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            AppCard(
              key: const ValueKey('profile_notifications_card'),
              onTap: () => context.push(AppRoutes.notifications),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                    ),
                    child: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.profileNotificationsTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.profileNotificationsSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceLg),
            EmptyStateCard(
              icon: Icons.person_rounded,
              title: l10n.farmerProfileTitle,
              subtitle: l10n.comingInModule(11),
            ),
          ],
        ),
      ),
    );
  }
}
