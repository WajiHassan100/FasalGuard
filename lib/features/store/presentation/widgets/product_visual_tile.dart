import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

/// Soft category-colored gradient tile with a crisp Material icon (no image assets yet).
class ProductVisualTile extends StatelessWidget {
  const ProductVisualTile({
    super.key,
    required this.iconKey,
    this.height = 88,
    this.width,
    this.iconSize = 38,
    this.borderRadius = AppTokens.buttonRadius,
    this.dimmed = false,
  });

  final String iconKey;
  final double height;
  final double? width;
  final double iconSize;
  final double borderRadius;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteForIconKey(iconKey);
    final colors = dimmed
        ? <Color>[
            AppColors.surfaceTint,
            AppColors.border.withValues(alpha: 0.45),
          ]
        : palette.colors;

    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        palette.icon,
        size: iconSize,
        color: dimmed ? AppColors.textSecondary : palette.iconColor,
      ),
    );
  }

  static String formatPackSize(double packSize, String unit) {
    final formattedNum = packSize == packSize.roundToDouble()
        ? packSize.round().toString()
        : packSize.toStringAsFixed(1);
    return '$formattedNum $unit';
  }
}

class _TilePalette {
  const _TilePalette({
    required this.icon,
    required this.iconColor,
    required this.colors,
  });

  final IconData icon;
  final Color iconColor;
  final List<Color> colors;
}

_TilePalette _paletteForIconKey(String iconKey) {
  return switch (iconKey) {
    'fungicide' => const _TilePalette(
        icon: Icons.shield_outlined,
        iconColor: AppColors.primaryDark,
        colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
      ),
    'insecticide' => const _TilePalette(
        icon: Icons.pest_control_rounded,
        iconColor: Color(0xFF0D47A1),
        colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
      ),
    'pesticide' => const _TilePalette(
        icon: Icons.science_rounded,
        iconColor: Color(0xFF4A148C),
        colors: [Color(0xFFF3E5F5), Color(0xFFE1BEE7)],
      ),
    'fertilizer' => const _TilePalette(
        icon: Icons.eco_rounded,
        iconColor: Color(0xFF2E7D32),
        colors: [Color(0xFFF1F8E9), Color(0xFFDCEDC8)],
      ),
    'seed' => const _TilePalette(
        icon: Icons.grass_rounded,
        iconColor: Color(0xFF8D6E00),
        colors: [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
      ),
    _ => const _TilePalette(
        icon: Icons.inventory_2_outlined,
        iconColor: AppColors.primaryDark,
        colors: [AppColors.surfaceTint, AppColors.primarySoft],
      ),
  };
}
