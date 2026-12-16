import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Spacing, radius, typography, and elevation tokens for FasalGuard.
abstract final class AppTokens {
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  static const double cardRadius = 20;
  static const double buttonRadius = 16;
  static const double chipRadius = 12;
  static const double inputRadius = 16;

  static const double buttonMinHeight = 56;

  static const String latinFont = 'NotoSans';
  static const String urduFont = 'NotoNaskhArabic';

  static final List<BoxShadow> cardShadow = [
    BoxShadow(
      color: AppColors.textPrimary.withValues(alpha: 0.08),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];
}
