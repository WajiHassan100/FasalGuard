import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Spacing, radius, typography, motion, and elevation tokens for FasalGuard.
abstract final class AppTokens {
  AppTokens._();

  // Spacing rhythm: 4 / 8 / 12 / 16 / 24 / 32
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceSmMd = 12;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  // Radius scale (cards 20–24, chips pill)
  static const double cardRadius = 20;
  static const double cardRadiusLg = 24;
  static const double tileRadius = 18;
  static const double buttonRadius = 16;
  static const double inputRadius = 16;
  static const double chipRadius = 14;
  static const double pillRadius = 999;

  static const double buttonMinHeight = 56;
  static const double touchTargetMin = 48;

  static const String latinFont = 'NotoSans';
  static const String urduFont = 'NotoNaskhArabic';

  // Motion rhythm (150–400 ms ease-out; shimmer for loading skeletons)
  static const Duration transitionFast = Duration(milliseconds: 180);
  static const Duration transitionMedium = Duration(milliseconds: 280);
  static const Duration transitionSlow = Duration(milliseconds: 380);
  static const Duration shimmerCycle = Duration(milliseconds: 1400);
  static const Curve motionCurve = Curves.easeOutCubic;

  static bool isReducedMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  // 3-level soft emerald-tinted elevation system
  static final List<BoxShadow> elevationLow = [
    BoxShadow(
      color: AppColors.shadowEmerald.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];

  static final List<BoxShadow> elevationMedium = [
    BoxShadow(
      color: AppColors.shadowEmerald.withValues(alpha: 0.08),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: AppColors.textPrimary.withValues(alpha: 0.04),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  static final List<BoxShadow> elevationHigh = [
    BoxShadow(
      color: AppColors.shadowEmerald.withValues(alpha: 0.16),
      blurRadius: 26,
      offset: const Offset(0, 10),
    ),
    BoxShadow(
      color: AppColors.shadowEmerald.withValues(alpha: 0.06),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get cardShadow => elevationMedium;
}
