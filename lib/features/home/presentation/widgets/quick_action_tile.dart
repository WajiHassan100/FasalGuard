import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';

/// Quick-action tile supporting either a large gradient featured card (with
/// 1-line subtitle) or a compact 3-up tile (icon badge above wrapping label).
class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.featured = false,
    this.subtitle,
    this.gradientColors,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final bool featured;
  final String? subtitle;
  final List<Color>? gradientColors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (featured) {
      final colors = gradientColors ??
          <Color>[
            AppColors.card,
            accentColor.withValues(alpha: 0.14),
          ];
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 118),
        child: AppCard.gradient(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: colors,
          ),
          elevation: AppElevationLevel.low,
          borderColor: accentColor.withValues(alpha: 0.28),
          radius: AppTokens.tileRadius,
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconBadge(
                icon: icon,
                color: Colors.white,
                backgroundColor: accentColor,
                borderColor: accentColor,
                size: IconBadgeSize.lg,
              ),
              const SizedBox(height: AppTokens.spaceSmMd),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 92),
      child: AppCard.outlined(
        backgroundColor: AppColors.card,
        borderColor: AppColors.border,
        radius: AppTokens.tileRadius,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceSm,
          vertical: AppTokens.spaceSmMd,
        ),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconBadge(
              icon: icon,
              color: accentColor,
              backgroundColor: accentColor.withValues(alpha: 0.12),
              borderColor: accentColor.withValues(alpha: 0.22),
              size: IconBadgeSize.sm,
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              softWrap: true,
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 13.5,
                height: 1.25,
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
