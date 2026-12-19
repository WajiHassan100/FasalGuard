import 'dart:math' as math;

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

/// Screen 2: Live language selector with large Mint-selected cards and warm leaf motif.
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
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 140,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BottomBotanicalLeavesPainter(),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppTokens.spaceSm),
                        Center(
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.35),
                              ),
                              boxShadow: AppTokens.elevationLow,
                            ),
                            child: const Icon(
                              Icons.eco_rounded,
                              size: 30,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        Text(
                          l10n.selectLanguageTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Text(
                          l10n.languageSubtitle,
                          textAlign: TextAlign.center,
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
        ],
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

    return AnimatedContainer(
      duration: AppTokens.isReducedMotion(context)
          ? Duration.zero
          : AppTokens.transitionFast,
      curve: AppTokens.motionCurve,
      decoration: BoxDecoration(
        color: selected ? AppColors.primarySoft : AppColors.card,
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 2 : 1,
        ),
        boxShadow: selected ? AppTokens.elevationMedium : AppTokens.elevationLow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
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
                    color: selected ? AppColors.primary : AppColors.soilSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: selected ? Colors.white : AppColors.soilBrown,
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
                          color: selected
                              ? AppColors.primaryDark
                              : AppColors.textPrimary,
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
          ),
        ),
      ),
    );
  }
}

class _BottomBotanicalLeavesPainter extends CustomPainter {
  const _BottomBotanicalLeavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final veinPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    void drawLeaf(Offset anchor, double angle, double scale) {
      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.rotate(angle);
      canvas.scale(scale);
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-22, -32, 0, -68)
        ..quadraticBezierTo(22, -32, 0, 0);
      canvas.drawPath(leaf, fillPaint);
      canvas.drawLine(Offset.zero, const Offset(0, -60), veinPaint);
      canvas.restore();
    }

    drawLeaf(Offset(18, size.height + 6), -math.pi / 5, 1.05);
    drawLeaf(Offset(54, size.height + 10), math.pi / 7, 0.85);
    drawLeaf(Offset(size.width - 18, size.height + 6), math.pi / 5, 1.05);
    drawLeaf(Offset(size.width - 54, size.height + 10), -math.pi / 7, 0.85);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
