import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Visual styles supported by [AppCard].
enum AppCardVariant { elevated, tinted, outlined, gradient }

/// Soft emerald-tinted shadow elevation tier for [AppCard].
enum AppElevationLevel { none, low, medium, high }

/// Standard card supporting elevated, tinted, outlined, and gradient surfaces.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.spaceMd),
    this.onTap,
    this.borderColor,
    this.backgroundColor = AppColors.card,
    this.variant = AppCardVariant.elevated,
    this.elevation,
    this.radius,
    this.gradient,
    this.borderWidth,
  });

  const AppCard.elevated({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.spaceMd),
    this.onTap,
    this.borderColor,
    this.backgroundColor = AppColors.card,
    this.elevation = AppElevationLevel.medium,
    this.radius,
    this.borderWidth,
  }) : variant = AppCardVariant.elevated,
       gradient = null;

  const AppCard.tinted({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.spaceMd),
    this.onTap,
    this.borderColor,
    this.backgroundColor = AppColors.primaryTint,
    this.elevation = AppElevationLevel.low,
    this.radius,
    this.borderWidth,
  }) : variant = AppCardVariant.tinted,
       gradient = null;

  const AppCard.outlined({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.spaceMd),
    this.onTap,
    this.borderColor,
    this.backgroundColor = AppColors.card,
    this.radius,
    this.borderWidth,
  }) : variant = AppCardVariant.outlined,
       elevation = AppElevationLevel.none,
       gradient = null;

  const AppCard.gradient({
    super.key,
    required this.child,
    required Gradient this.gradient,
    this.padding = const EdgeInsets.all(AppTokens.spaceMd),
    this.onTap,
    this.borderColor,
    this.elevation = AppElevationLevel.high,
    this.radius,
    this.borderWidth,
  }) : variant = AppCardVariant.gradient,
       backgroundColor = Colors.transparent;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color backgroundColor;
  final AppCardVariant variant;
  final AppElevationLevel? elevation;
  final double? radius;
  final Gradient? gradient;
  final double? borderWidth;

  List<BoxShadow>? _resolveShadows() {
    final level =
        elevation ??
        switch (variant) {
          AppCardVariant.elevated => AppElevationLevel.medium,
          AppCardVariant.tinted => AppElevationLevel.low,
          AppCardVariant.outlined => AppElevationLevel.none,
          AppCardVariant.gradient => AppElevationLevel.high,
        };
    return switch (level) {
      AppElevationLevel.none => null,
      AppElevationLevel.low => AppTokens.elevationLow,
      AppElevationLevel.medium => AppTokens.elevationMedium,
      AppElevationLevel.high => AppTokens.elevationHigh,
    };
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = radius ??
        (variant == AppCardVariant.gradient
            ? AppTokens.cardRadiusLg
            : AppTokens.cardRadius);
    final borderRadius = BorderRadius.circular(effectiveRadius);

    final effectiveBorderColor = borderColor ??
        switch (variant) {
          AppCardVariant.elevated => AppColors.border.withValues(alpha: 0.7),
          AppCardVariant.tinted => AppColors.primary.withValues(alpha: 0.22),
          AppCardVariant.outlined => AppColors.border,
          AppCardVariant.gradient => Colors.white.withValues(alpha: 0.14),
        };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? backgroundColor : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: Border.all(
          color: effectiveBorderColor,
          width: borderWidth ?? (variant == AppCardVariant.outlined ? 1.2 : 1.0),
        ),
        boxShadow: _resolveShadows(),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
