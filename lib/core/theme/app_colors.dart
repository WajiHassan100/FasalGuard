import 'package:flutter/material.dart';

/// Core color tokens for FasalGuard's approved design system (Image B palette).
abstract final class AppColors {
  AppColors._();

  // Brand & semantic primary palette (from approved design system)
  static const Color primary = Color(0xFF1B5E3A); // Emerald Green
  static const Color primaryDark = Color(0xFF13462B); // Deep Emerald (splash / pressed)
  static const Color primaryLight = Color(0xFF2B7A4B); // Leaf Emerald tint
  static const Color primarySoft = Color(0xFFE8F5E9); // Mint (selected / info / good)
  static const Color primaryTint = Color(0xFFF2F8F3); // Subtle card wash

  static const Color accent = Color(0xFFE5981A); // Harvest Gold
  static const Color accentDark = Color(0xFFB37008); // High-contrast gold text/icon tint
  static const Color accentSoft = Color(0xFFFFF8E1); // Soft Gold (caution / agent / sponsored)

  static const Color soilBrown = Color(0xFF7A431D); // Soil Brown (secondary headings / accents)
  static const Color soilSoft = Color(0xFFF5EDE4); // Warm soil tint

  static const Color warningRed = Color(0xFFD9383A); // Coral Warning
  static const Color warningText = Color(0xFFB32527); // High-contrast AA coral text on soft bg
  static const Color warningSoft = Color(0xFFFDECEC); // Soft Coral banner surface

  static const Color success = primary;
  static const Color successSoft = primarySoft;

  // Neutral surfaces & typography
  static const Color background = Color(0xFFFAF7EF); // Warm off-white cream
  static const Color card = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFF2EDE0);
  static const Color surfaceWarm = Color(0xFFF6F1E4);
  static const Color studioBackdrop = Color(0xFFF1F0EC);
  static const Color shadowEmerald = Color(0xFF13462B);

  static const Color textPrimary = Color(0xFF2B2118); // Dark brown body text
  static const Color textSecondary = Color(0xFF5D5045); // Secondary muted brown
  static const Color textMuted = Color(0xFF7A6E63); // Unselected nav / metadata
  static const Color border = Color(0xFFDDD4C4);

  // Weather & precipitation semantics
  static const Color rainBlue = Color(0xFF1E88E5);
  static const Color rainDark = Color(0xFF0D47A1);
  static const Color rainSoft = Color(0xFFE3F2FD);

  // Curated surface & sky gradients (only brand tints & atmospheric hues)
  static const List<Color> weatherClearGradient = [
    Color(0xFF13462B),
    Color(0xFF1B5E3A),
    Color(0xFF2B7A4B),
  ];
  static const List<Color> weatherSunnySkyGradient = [
    Color(0xFF145484),
    Color(0xFF1E709B),
    Color(0xFF1B5E3A),
  ];
  static const List<Color> weatherOvercastGradient = [
    Color(0xFF3E5650),
    Color(0xFF526A63),
    Color(0xFF274D3C),
  ];
  static const List<Color> weatherNightGradient = [
    Color(0xFF0D2824),
    Color(0xFF163D36),
    Color(0xFF1B5E3A),
  ];
  static const List<Color> weatherRainGradient = [
    Color(0xFF1D496B),
    Color(0xFF25618D),
    Color(0xFF1B5E3A),
  ];
  static const List<Color> weatherStormGradient = [
    Color(0xFF192B34),
    Color(0xFF273F4A),
    Color(0xFF133A2A),
  ];

  static const LinearGradient emeraldHeroGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: weatherClearGradient,
  );

  static const LinearGradient goldAccentGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFFFFF8E1), Color(0xFFFFEAB5)],
  );

  static const LinearGradient warmCreamGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [background, surfaceTint],
  );

  // Store category visual tile palettes
  static const Color tileInsecticideIcon = Color(0xFF0D47A1);
  static const List<Color> tileInsecticideGradient = [
    Color(0xFFE3F2FD),
    Color(0xFFBBDEFB),
  ];

  static const Color tilePesticideIcon = Color(0xFF5E2B7A);
  static const List<Color> tilePesticideGradient = [
    Color(0xFFF3E5F5),
    Color(0xFFE1BEE7),
  ];

  static const List<Color> tileFungicideGradient = [
    Color(0xFFE8F5E9),
    Color(0xFFC8E6C9),
  ];

  static const List<Color> tileFertilizerGradient = [
    Color(0xFFF1F8E9),
    Color(0xFFDCEDC8),
  ];

  static const List<Color> tileSeedGradient = [
    Color(0xFFFFF8E1),
    Color(0xFFFFECB3),
  ];
}
