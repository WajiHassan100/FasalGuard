import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import 'onboarding_providers.dart';

/// Screen 2: Live language selector for Urdu, Roman Urdu, and English.
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  AppLanguage? _selectedLanguage;

  @override
  void initState() {
    super.initState();
    if (ref.read(languageChosenProvider)) {
      _selectedLanguage = ref.read(localeControllerProvider);
    }
  }

  Future<void> _selectLanguage(AppLanguage language) async {
    setState(() => _selectedLanguage = language);
    await ref.read(localeControllerProvider.notifier).setLanguage(language);
  }

  Future<void> _onContinue() async {
    if (_selectedLanguage == null) return;
    await ref.read(languageChosenProvider.notifier).markChosen();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final options = [
      (
        language: AppLanguage.urdu,
        title: l10n.langUrdu,
        subtitle: l10n.langUrduHint,
        icon: Icons.translate_rounded,
      ),
      (
        language: AppLanguage.romanUrdu,
        title: l10n.langRomanUrdu,
        subtitle: l10n.langRomanUrduHint,
        icon: Icons.record_voice_over_outlined,
      ),
      (
        language: AppLanguage.english,
        title: l10n.langEnglish,
        subtitle: l10n.langEnglishHint,
        icon: Icons.language_rounded,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTokens.spaceLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppTokens.spaceMd),
                    Text(
                      l10n.selectLanguageTitle,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      l10n.languageSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    for (final option in options) ...[
                      _LanguageSelectionCard(
                        title: option.title,
                        subtitle: option.subtitle,
                        icon: option.icon,
                        selected: _selectedLanguage == option.language,
                        onTap: () => _selectLanguage(option.language),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceLg,
                AppTokens.spaceSm,
                AppTokens.spaceLg,
                AppTokens.spaceLg,
              ),
              child: PrimaryButton(
                label: l10n.continueLabel,
                icon: Icons.arrow_forward_rounded,
                onPressed: _selectedLanguage == null ? null : _onContinue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageSelectionCard extends StatelessWidget {
  const _LanguageSelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      onTap: onTap,
      backgroundColor: selected ? AppColors.primarySoft : AppColors.card,
      borderColor: selected ? AppColors.primary : AppColors.border,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceMd + 4,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: selected ? Colors.white : AppColors.primaryDark,
              size: 26,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 28,
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ],
      ),
    );
  }
}
