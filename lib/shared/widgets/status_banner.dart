import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Semantic tones for [StatusBanner].
enum StatusBannerTone { good, caution, warning, info }

/// Full-width semantic banner matching Mint/Gold/Coral status cards in mockups.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.tone,
    required this.message,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppTokens.spaceMd,
      vertical: AppTokens.spaceSm + 4,
    ),
  });

  final StatusBannerTone tone;
  final String message;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bgColor, borderColor, iconColor, textColor, defaultIcon) =
        switch (tone) {
      StatusBannerTone.good => (
          AppColors.primarySoft,
          AppColors.primary.withValues(alpha: 0.35),
          AppColors.primary,
          AppColors.primaryDark,
          Icons.check_circle_rounded,
        ),
      StatusBannerTone.caution => (
          AppColors.accentSoft,
          AppColors.accent.withValues(alpha: 0.65),
          AppColors.soilBrown,
          AppColors.textPrimary,
          Icons.warning_amber_rounded,
        ),
      StatusBannerTone.warning => (
          AppColors.warningSoft,
          AppColors.warningRed.withValues(alpha: 0.45),
          AppColors.warningRed,
          AppColors.warningText,
          Icons.warning_rounded,
        ),
      StatusBannerTone.info => (
          AppColors.soilSoft,
          AppColors.border,
          AppColors.soilBrown,
          AppColors.textPrimary,
          Icons.info_outline_rounded,
        ),
    };

    return AnimatedContainer(
      duration: AppTokens.transitionFast,
      padding: padding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon ?? defaultIcon, size: 22, color: iconColor),
          ),
          const SizedBox(width: AppTokens.spaceSm + 4),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppTokens.spaceSm),
            trailing!,
          ],
        ],
      ),
    );
  }
}
