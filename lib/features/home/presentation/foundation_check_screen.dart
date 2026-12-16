import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/services/firebase_startup_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../onboarding/presentation/onboarding_providers.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';

/// Temporary Module 0/1 home screen replaced by the real dashboard in Module 3.
class FoundationCheckScreen extends ConsumerWidget {
  const FoundationCheckScreen({super.key});

  Future<void> _resetOnboarding(BuildContext context, WidgetRef ref) async {
    await ref.read(authSessionProvider.notifier).clearSession();
    await ref.read(farmProfileProvider.notifier).clearProfile();
    await ref.read(languageChosenProvider.notifier).reset();
    if (context.mounted) {
      context.go(AppRoutes.language);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeLanguage = ref.watch(localeControllerProvider);
    final firebaseStatus = ref.watch(firebaseStartupStatusProvider);
    final profile = ref.watch(farmProfileProvider);
    final cityName = profile != null
        ? (PakistanCities.findById(profile.cityId)?.localizedName(
              activeLanguage,
            ) ??
            profile.cityId)
        : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (profile != null) ...[
                AppCard(
                  backgroundColor: AppColors.primarySoft,
                  borderColor: AppColors.primary,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.waving_hand_rounded,
                        color: AppColors.primaryDark,
                        size: 28,
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Text(
                          l10n.farmerGreeting(profile.fullName, cityName),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
              ],
              Text(
                l10n.appName,
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.appTagline,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              SectionHeader(title: l10n.selectLanguageTitle),
              const SizedBox(height: AppTokens.spaceSm),
              Row(
                children: [
                  Expanded(
                    child: _LanguageOptionButton(
                      label: l10n.langEnglish,
                      selected: activeLanguage == AppLanguage.english,
                      onPressed: () => ref
                          .read(localeControllerProvider.notifier)
                          .setLanguage(AppLanguage.english),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: _LanguageOptionButton(
                      label: l10n.langUrdu,
                      selected: activeLanguage == AppLanguage.urdu,
                      onPressed: () => ref
                          .read(localeControllerProvider.notifier)
                          .setLanguage(AppLanguage.urdu),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: _LanguageOptionButton(
                      label: l10n.langRomanUrdu,
                      selected: activeLanguage == AppLanguage.romanUrdu,
                      onPressed: () => ref
                          .read(localeControllerProvider.notifier)
                          .setLanguage(AppLanguage.romanUrdu),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              SectionHeader(title: l10n.sharedWidgetsSection),
              const SizedBox(height: AppTokens.spaceSm),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Wrap(
                      spacing: AppTokens.spaceSm,
                      runSpacing: AppTokens.spaceSm,
                      children: [
                        SponsoredBadge(),
                        DemoDataLabel(),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    Text(
                      l10n.sampleCardTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    Text(
                      l10n.sampleCardSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    const Wrap(
                      spacing: AppTokens.spaceSm,
                      runSpacing: AppTokens.spaceSm,
                      children: [
                        StatusChip(level: StatusLevel.healthy),
                        StatusChip(level: StatusLevel.attention),
                        StatusChip(level: StatusLevel.warning),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              PrimaryButton(
                label: l10n.continueLabel,
                icon: Icons.arrow_forward_rounded,
                onPressed: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(content: Text(l10n.foundationReadyMessage)),
                    );
                },
              ),
              if (kDebugMode) ...[
                const SizedBox(height: AppTokens.spaceMd),
                OutlinedButton.icon(
                  key: const ValueKey('reset_onboarding_btn'),
                  onPressed: () => _resetOnboarding(context, ref),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(l10n.resetOnboardingLabel),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                OutlinedButton.icon(
                  key: const ValueKey('debug_data_btn'),
                  onPressed: () => context.push(AppRoutes.debugData),
                  icon: const Icon(Icons.dataset_outlined),
                  label: const Text('Debug seed data'),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  Icon(
                    firebaseStatus.isAnonymousSignedIn
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    size: 18,
                    color: firebaseStatus.isAnonymousSignedIn
                        ? AppColors.success
                        : AppColors.warningRed,
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      firebaseStatus.isAnonymousSignedIn
                          ? l10n.firebaseConnectedSignedIn
                          : l10n.firebaseOffline,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOptionButton extends StatelessWidget {
  const _LanguageOptionButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
      ),
    );

    if (selected) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceSm),
        ),
        child: child,
      );
    }

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceSm),
      ),
      child: child,
    );
  }
}
