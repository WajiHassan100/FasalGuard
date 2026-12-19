import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';

/// Rounded gradient quick-action tile with an [IconBadge] and >= 48dp touch area.
class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.horizontal = false,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradient = LinearGradient(
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
      colors: [
        AppColors.card,
        accentColor.withValues(alpha: 0.08),
      ],
    );

    if (horizontal) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: AppCard.gradient(
          gradient: gradient,
          elevation: AppElevationLevel.low,
          borderColor: accentColor.withValues(alpha: 0.24),
          radius: AppTokens.tileRadius,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSmMd,
          ),
          onTap: onTap,
          child: Row(
            children: [
              IconBadge(
                icon: icon,
                color: accentColor,
                size: IconBadgeSize.md,
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: accentColor,
              ),
            ],
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 102),
      child: AppCard.gradient(
        gradient: gradient,
        elevation: AppElevationLevel.low,
        borderColor: accentColor.withValues(alpha: 0.22),
        radius: AppTokens.tileRadius,
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconBadge(
              icon: icon,
              color: accentColor,
              size: IconBadgeSize.md,
            ),
            const SizedBox(height: AppTokens.spaceSmMd),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
