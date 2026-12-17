import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Spacing, radius, typography, motion, and elevation tokens for FasalGuard.
abstract final class AppTokens {
  AppTokens._();

  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  static const double cardRadius = 20;
  static const double buttonRadius = 16;
  static const double chipRadius = 12;
  static const double inputRadius = 16;
  static const double pillRadius = 999;

  static const double buttonMinHeight = 56;
  static const double touchTargetMin = 48;

  static const String latinFont = 'NotoSans';
  static const String urduFont = 'NotoNaskhArabic';

  static const Duration transitionFast = Duration(milliseconds: 180);
  static const Duration transitionMedium = Duration(milliseconds: 240);

  static final List<BoxShadow> cardShadow = [
    BoxShadow(
      color: AppColors.textPrimary.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
}
