import 'package:flutter/material.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Crop or system status levels represented by [StatusChip].
enum StatusLevel { healthy, attention, warning }

/// Semantic status chip with icon and high-contrast localized label.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.level,
    this.label,
  });

  final StatusLevel level;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final (bgColor, fgColor, icon, defaultLabel) = switch (level) {
      StatusLevel.healthy => (
          AppColors.successSoft,
          AppColors.primaryDark,
          Icons.check_circle_outline,
          l10n.statusHealthy,
        ),
      StatusLevel.attention => (
          AppColors.accentSoft,
          AppColors.textPrimary,
          Icons.schedule_outlined,
          l10n.statusAttention,
        ),
      StatusLevel.warning => (
          AppColors.warningSoft,
          AppColors.warningRed,
          Icons.warning_amber_rounded,
          l10n.statusWarning,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceXs + 2,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.chipRadius),
        border: Border.all(color: fgColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: AppTokens.spaceXs + 2),
          Text(
            label ?? defaultLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
