import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Standard size presets for [IconBadge].
enum IconBadgeSize { sm, md, lg }

/// Rounded-square tinted container with a rounded foreground icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.backgroundColor,
    this.borderColor,
    this.gradient,
    this.size = IconBadgeSize.md,
  });

  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final Color? borderColor;
  final Gradient? gradient;
  final IconBadgeSize size;

  @override
  Widget build(BuildContext context) {
    final (boxSize, iconSize, cornerRadius) = switch (size) {
      IconBadgeSize.sm => (36.0, 20.0, 11.0),
      IconBadgeSize.md => (44.0, 24.0, AppTokens.chipRadius),
      IconBadgeSize.lg => (52.0, 28.0, AppTokens.buttonRadius),
    };

    final effectiveBg =
        gradient == null ? (backgroundColor ?? color.withValues(alpha: 0.12)) : null;

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: effectiveBg,
        gradient: gradient,
        borderRadius: BorderRadius.circular(cornerRadius),
        border: Border.all(
          color: borderColor ?? color.withValues(alpha: 0.18),
        ),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}
