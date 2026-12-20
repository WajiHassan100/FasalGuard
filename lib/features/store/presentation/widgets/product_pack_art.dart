import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/product.dart';

/// Physical packaging silhouettes derived strictly from product category & unit.
enum PackShape { bottle, pouch, sack, seedPacket }

/// Deterministic decorative label patterns differentiating products visually.
enum PackAccentPattern { diagonalBand, chevron, cornerWave, twinStripe }

/// Immutable deterministic styling parameters for [ProductPackArt].
@immutable
class PackVisualSpec {
  const PackVisualSpec({
    required this.shape,
    required this.pattern,
    required this.primaryColor,
    required this.secondaryColor,
    required this.tintBgColor,
    required this.accentColor,
    required this.capColor,
    required this.highlightColor,
  });

  final PackShape shape;
  final PackAccentPattern pattern;
  final Color primaryColor;
  final Color secondaryColor;
  final Color tintBgColor;
  final Color accentColor;
  final Color capColor;
  final Color highlightColor;

  @override
  bool operator ==(Object other) =>
      other is PackVisualSpec &&
      other.shape == shape &&
      other.pattern == pattern &&
      other.primaryColor == primaryColor &&
      other.secondaryColor == secondaryColor &&
      other.tintBgColor == tintBgColor &&
      other.accentColor == accentColor &&
      other.capColor == capColor &&
      other.highlightColor == highlightColor;

  @override
  int get hashCode => Object.hash(
    shape,
    pattern,
    primaryColor,
    secondaryColor,
    tintBgColor,
    accentColor,
    capColor,
    highlightColor,
  );
}

/// Pure deterministic FNV-1a 32-bit hash for stable visual signatures.
int _fnv1a32(String input) {
  var hash = 0x811c9dc5;
  for (final code in input.codeUnits) {
    hash ^= code;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// Resolves [PackShape] from existing `category` and `unit` fields only.
PackShape resolvePackShape(ProductCategory category, String unit) {
  switch (category) {
    case ProductCategory.fertilizer:
      return PackShape.sack;
    case ProductCategory.seed:
      return PackShape.seedPacket;
    case ProductCategory.fungicide:
    case ProductCategory.insecticide:
    case ProductCategory.pesticide:
      final norm = unit.trim().toLowerCase();
      if (norm == 'ml' ||
          norm == 'l' ||
          norm == 'liter' ||
          norm == 'litre' ||
          norm == 'liters' ||
          norm == 'litres') {
        return PackShape.bottle;
      }
      return PackShape.pouch;
  }
}

/// Resolves deterministic [PackVisualSpec] strictly within category brand palettes.
PackVisualSpec resolvePackVisualSpec({
  required String productId,
  required ProductCategory category,
  required String unit,
  bool dimmed = false,
}) {
  final shape = resolvePackShape(category, unit);
  final hash = _fnv1a32(productId);
  final variant = hash % 4;
  final pattern = PackAccentPattern.values[(hash >> 3) % 4];

  if (dimmed) {
    return PackVisualSpec(
      shape: shape,
      pattern: pattern,
      primaryColor: AppColors.textMuted,
      secondaryColor: AppColors.border,
      tintBgColor: AppColors.surfaceTint,
      accentColor: AppColors.textSecondary,
      capColor: AppColors.textSecondary,
      highlightColor: Colors.white.withValues(alpha: 0.4),
    );
  }

  switch (category) {
    case ProductCategory.fungicide:
      const primaries = [
        AppColors.primary,
        Color(0xFF0E6E5D),
        Color(0xFF206C49),
        Color(0xFF155748),
      ];
      const accents = [
        AppColors.accent,
        Color(0xFF2B7A4B),
        Color(0xFF188B72),
        AppColors.primaryLight,
      ];
      return PackVisualSpec(
        shape: shape,
        pattern: pattern,
        primaryColor: primaries[variant],
        secondaryColor: const Color(0xFF2B7A4B),
        tintBgColor: AppColors.primarySoft,
        accentColor: accents[(hash >> 5) % 4],
        capColor: variant.isEven ? AppColors.primaryDark : AppColors.soilBrown,
        highlightColor: Colors.white.withValues(alpha: 0.34),
      );

    case ProductCategory.insecticide:
      const primaries = [
        Color(0xFFD97706),
        AppColors.accentDark,
        Color(0xFFC25E00),
        Color(0xFFE08B12),
      ];
      const caps = [
        AppColors.soilBrown,
        AppColors.primaryDark,
        Color(0xFF7C3A05),
        Color(0xFF5D3A1A),
      ];
      return PackVisualSpec(
        shape: shape,
        pattern: pattern,
        primaryColor: primaries[variant],
        secondaryColor: AppColors.accent,
        tintBgColor: AppColors.accentSoft,
        accentColor: variant.isOdd ? AppColors.primary : AppColors.soilBrown,
        capColor: caps[(hash >> 4) % 4],
        highlightColor: Colors.white.withValues(alpha: 0.36),
      );

    case ProductCategory.pesticide:
      const primaries = [
        Color(0xFFB8322E),
        AppColors.soilBrown,
        Color(0xFFC94435),
        Color(0xFF934124),
      ];
      return PackVisualSpec(
        shape: shape,
        pattern: pattern,
        primaryColor: primaries[variant],
        secondaryColor: AppColors.warningRed,
        tintBgColor: AppColors.warningSoft,
        accentColor: variant.isEven ? AppColors.soilBrown : AppColors.accentDark,
        capColor: const Color(0xFF4E2318),
        highlightColor: Colors.white.withValues(alpha: 0.30),
      );

    case ProductCategory.fertilizer:
      const primaries = [
        Color(0xFF255778),
        Color(0xFF2E6650),
        Color(0xFF355C7D),
        Color(0xFF1E4F61),
      ];
      return PackVisualSpec(
        shape: shape,
        pattern: pattern,
        primaryColor: primaries[variant],
        secondaryColor: const Color(0xFF457B9D),
        tintBgColor: AppColors.rainSoft,
        accentColor: variant.isEven ? AppColors.accent : AppColors.primary,
        capColor: AppColors.primaryDark,
        highlightColor: Colors.white.withValues(alpha: 0.28),
      );

    case ProductCategory.seed:
      const primaries = [
        Color(0xFF8C5A2B),
        AppColors.soilBrown,
        Color(0xFF6B6528),
        Color(0xFF9A6832),
      ];
      return PackVisualSpec(
        shape: shape,
        pattern: pattern,
        primaryColor: primaries[variant],
        secondaryColor: AppColors.primary,
        tintBgColor: AppColors.soilSoft,
        accentColor: AppColors.primary,
        capColor: AppColors.primaryDark,
        highlightColor: Colors.white.withValues(alpha: 0.32),
      );
  }
}

/// Pure code-drawn generic Agri-Store product packaging illustration.
///
/// Uses only existing [Product] catalog metadata (shape, category palette,
/// deterministic accent motif, fictional brand name, localized name,
/// active ingredient, and pack size) with no photos, logos, or safety marks.
class ProductPackArt extends StatelessWidget {
  const ProductPackArt({
    super.key,
    required this.productId,
    required this.category,
    required this.unit,
    required this.packSizeText,
    required this.brandName,
    required this.productName,
    this.activeIngredient,
    this.dimmed = false,
    this.largeStudio = false,
    this.width,
    this.height = 96,
    this.borderRadius = 16,
  });

  final String productId;
  final ProductCategory category;
  final String unit;
  final String packSizeText;
  final String brandName;
  final String productName;
  final String? activeIngredient;
  final bool dimmed;
  final bool largeStudio;
  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final spec = resolvePackVisualSpec(
      productId: productId,
      category: category,
      unit: unit,
      dimmed: dimmed,
    );
    final textDirection = Directionality.of(context);

    final radius = BorderRadius.circular(borderRadius);
    return RepaintBoundary(
      key: ValueKey('product_pack_art_$productId'),
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.studioBackdrop,
          borderRadius: radius,
          border: Border.all(color: AppColors.border.withValues(alpha: 0.45)),
        ),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: _ProductPackArtPainter(
            spec: spec,
            brandName: brandName,
            productName: productName,
            activeIngredient: activeIngredient,
            packSizeText: packSizeText,
            largeStudio: largeStudio,
            textDirection: textDirection,
          ),
        ),
      ),
    );
  }
}

class _ProductPackArtPainter extends CustomPainter {
  const _ProductPackArtPainter({
    required this.spec,
    required this.brandName,
    required this.productName,
    required this.activeIngredient,
    required this.packSizeText,
    required this.largeStudio,
    required this.textDirection,
  });

  final PackVisualSpec spec;
  final String brandName;
  final String productName;
  final String? activeIngredient;
  final String packSizeText;
  final bool largeStudio;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 2 || h <= 2) return;

    // 1. Neutral studio backdrop matching bundled product photos + soft lighting
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = AppColors.studioBackdrop,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.44),
      h * 0.38,
      Paint()
        ..color = Colors.white.withValues(alpha: largeStudio ? 0.52 : 0.36)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          largeStudio ? 16.0 : 8.0,
        ),
    );

    // 2. Soft studio contact ground shadow
    final shadowWidth = switch (spec.shape) {
      PackShape.bottle => w * 0.46,
      PackShape.pouch => w * 0.54,
      PackShape.sack => w * 0.58,
      PackShape.seedPacket => w * 0.50,
    };
    final clampedShadowW = shadowWidth.clamp(18.0, w * 0.74);
    final shadowHeight = (h * 0.08).clamp(4.0, 14.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.90),
        width: clampedShadowW,
        height: shadowHeight,
      ),
      Paint()
        ..color = AppColors.textPrimary.withValues(
          alpha: largeStudio ? 0.14 : 0.11,
        )
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          largeStudio ? 5.5 : 3.0,
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.89),
        width: clampedShadowW * 0.76,
        height: shadowHeight * 0.55,
      ),
      Paint()
        ..color = AppColors.textPrimary.withValues(
          alpha: largeStudio ? 0.09 : 0.07,
        ),
    );

    // 3. Shape geometry & inner label rect
    final labelRect = switch (spec.shape) {
      PackShape.bottle => _paintBottle(canvas, w, h),
      PackShape.pouch => _paintPouch(canvas, w, h),
      PackShape.sack => _paintSack(canvas, w, h),
      PackShape.seedPacket => _paintSeedPacket(canvas, w, h),
    };

    // 4. Stylized label panel with clipped typography (never overflows)
    _paintLabelPanel(canvas, size, labelRect);
  }

  Rect _paintBottle(Canvas canvas, double w, double h) {
    final cx = w * 0.5;
    final bodyW = (h * 0.58).clamp(24.0, w * 0.58);
    final left = cx - bodyW / 2;
    final right = cx + bodyW / 2;
    final neckW = bodyW * 0.36;
    final capH = h * 0.11;
    final capTop = h * 0.08;
    final shoulderTop = capTop + capH + h * 0.05;
    final bodyTop = shoulderTop + h * 0.12;
    final bottom = h * 0.88;

    // Bottle neck
    canvas.drawRect(
      Rect.fromLTWH(cx - neckW * 0.44, capTop + capH - 1, neckW * 0.88, h * 0.07),
      Paint()..color = spec.secondaryColor,
    );

    // Sculpted bottle silhouette
    final bodyPath = Path()
      ..moveTo(cx - neckW * 0.44, shoulderTop)
      ..lineTo(cx + neckW * 0.44, shoulderTop)
      ..quadraticBezierTo(right, shoulderTop + h * 0.04, right, bodyTop)
      ..lineTo(right, bottom - 6)
      ..quadraticBezierTo(right, bottom, right - 6, bottom)
      ..lineTo(left + 6, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - 6)
      ..lineTo(left, bodyTop)
      ..quadraticBezierTo(left, shoulderTop + h * 0.04, cx - neckW * 0.44, shoulderTop)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = spec.primaryColor);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Specular plastic sheen highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + bodyW * 0.10, bodyTop + 2, bodyW * 0.09, (bottom - bodyTop) * 0.78),
        const Radius.circular(4),
      ),
      Paint()..color = spec.highlightColor,
    );

    // Screw cap + subtle flute ribs
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - neckW / 2, capTop, neckW, capH),
      const Radius.circular(3),
    );
    canvas.drawRRect(capRect, Paint()..color = spec.capColor);
    final flute = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final fx = (cx - neckW / 2) + (neckW / 4) * i;
      canvas.drawLine(Offset(fx, capTop + 2), Offset(fx, capTop + capH - 2), flute);
    }

    return Rect.fromLTWH(
      left + bodyW * 0.09,
      bodyTop + (bottom - bodyTop) * 0.08,
      bodyW * 0.82,
      (bottom - bodyTop) * 0.78,
    );
  }

  Rect _paintPouch(Canvas canvas, double w, double h) {
    final cx = w * 0.5;
    final topW = (h * 0.68).clamp(26.0, w * 0.64);
    final bottomW = topW * 0.90;
    final topY = h * 0.10;
    final sealBottom = h * 0.20;
    final bottomY = h * 0.88;

    final pouchPath = Path()
      ..moveTo(cx - topW / 2, topY)
      ..lineTo(cx + topW / 2, topY)
      ..lineTo(cx + bottomW / 2, bottomY - 5)
      ..quadraticBezierTo(cx + bottomW / 2, bottomY, cx + bottomW / 2 - 5, bottomY)
      ..lineTo(cx - bottomW / 2 + 5, bottomY)
      ..quadraticBezierTo(cx - bottomW / 2, bottomY, cx - bottomW / 2, bottomY - 5)
      ..close();

    canvas.drawPath(pouchPath, Paint()..color = spec.primaryColor);
    // Foil sheen diagonal highlight
    canvas.drawPath(
      Path()
        ..moveTo(cx - topW * 0.36, sealBottom)
        ..lineTo(cx - topW * 0.20, sealBottom)
        ..lineTo(cx - bottomW * 0.28, bottomY - 3)
        ..lineTo(cx - bottomW * 0.42, bottomY - 3)
        ..close(),
      Paint()..color = spec.highlightColor,
    );

    // Top crimped heat-seal seam
    canvas.drawRect(
      Rect.fromLTWH(cx - topW / 2, topY, topW, sealBottom - topY),
      Paint()..color = spec.capColor.withValues(alpha: 0.72),
    );
    canvas.drawLine(
      Offset(cx - topW / 2, sealBottom),
      Offset(cx + topW / 2, sealBottom),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..strokeWidth = 1.2,
    );

    canvas.drawPath(
      pouchPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    return Rect.fromLTWH(
      cx - bottomW * 0.41,
      sealBottom + (bottomY - sealBottom) * 0.10,
      bottomW * 0.82,
      (bottomY - sealBottom) * 0.76,
    );
  }

  Rect _paintSack(Canvas canvas, double w, double h) {
    final cx = w * 0.5;
    final sackW = (h * 0.74).clamp(28.0, w * 0.68);
    final left = cx - sackW / 2;
    final right = cx + sackW / 2;
    final topY = h * 0.14;
    final cuffBottom = h * 0.23;
    final bottomY = h * 0.88;

    // Agricultural stitched woven sack with subtle ear corners
    final sackPath = Path()
      ..moveTo(left + 4, topY)
      ..lineTo(right - 4, topY)
      ..quadraticBezierTo(right + 2, topY + 2, right - 2, cuffBottom)
      ..quadraticBezierTo(right + 3, (cuffBottom + bottomY) * 0.52, right - 3, bottomY - 4)
      ..quadraticBezierTo(cx, bottomY + 2, left + 3, bottomY - 4)
      ..quadraticBezierTo(left - 3, (cuffBottom + bottomY) * 0.52, left + 2, cuffBottom)
      ..quadraticBezierTo(left - 2, topY + 2, left + 4, topY)
      ..close();

    canvas.drawPath(sackPath, Paint()..color = spec.primaryColor);
    // Subtle woven sheen highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left + sackW * 0.08,
          cuffBottom + 4,
          sackW * 0.09,
          (bottomY - cuffBottom) * 0.74,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = spec.highlightColor,
    );
    canvas.drawPath(
      sackPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Top stitched seam band
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 2, topY, sackW - 4, cuffBottom - topY),
        const Radius.circular(3),
      ),
      Paint()..color = spec.capColor,
    );
    final stitch = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final dashCount = (sackW / 9).floor().clamp(3, 12);
    final step = (sackW - 14) / dashCount;
    for (var i = 0; i < dashCount; i++) {
      final sx = left + 7 + i * step;
      canvas.drawLine(
        Offset(sx, (topY + cuffBottom) / 2),
        Offset(sx + step * 0.45, (topY + cuffBottom) / 2),
        stitch,
      );
    }

    return Rect.fromLTWH(
      left + sackW * 0.11,
      cuffBottom + (bottomY - cuffBottom) * 0.10,
      sackW * 0.78,
      (bottomY - cuffBottom) * 0.74,
    );
  }

  Rect _paintSeedPacket(Canvas canvas, double w, double h) {
    final cx = w * 0.5;
    final pktW = (h * 0.64).clamp(24.0, w * 0.60);
    final left = cx - pktW / 2;
    final topY = h * 0.11;
    final bodyH = h * 0.77;

    final pktRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, topY, pktW, bodyH),
      const Radius.circular(6),
    );
    canvas.drawRRect(pktRect, Paint()..color = spec.primaryColor);
    // Subtle glossy paper highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left + pktW * 0.07,
          topY + bodyH * 0.17,
          pktW * 0.08,
          bodyH * 0.72,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = spec.highlightColor,
    );
    canvas.drawRRect(
      pktRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Top folded envelope flap
    final flapH = bodyH * 0.15;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left, topY, pktW, flapH),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      ),
      Paint()..color = spec.capColor,
    );

    return Rect.fromLTWH(
      left + pktW * 0.09,
      topY + flapH + bodyH * 0.07,
      pktW * 0.82,
      bodyH * 0.70,
    );
  }

  void _paintLabelPanel(Canvas canvas, Size canvasSize, Rect labelRect) {
    if (labelRect.width < 12 || labelRect.height < 12) return;

    final labelRRect = RRect.fromRectAndRadius(
      labelRect,
      Radius.circular(largeStudio ? 8 : 5),
    );
    canvas.drawRRect(
      labelRRect,
      Paint()..color = const Color(0xFFFFFCF7),
    );
    canvas.drawRRect(
      labelRRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    canvas.save();
    canvas.clipRRect(labelRRect);

    // Top pattern header band
    final bandHeight = (labelRect.height * 0.24).clamp(5.0, 28.0);
    final bandRect = Rect.fromLTWH(
      labelRect.left,
      labelRect.top,
      labelRect.width,
      bandHeight,
    );
    canvas.drawRect(bandRect, Paint()..color = spec.accentColor);
    _paintPatternOverlay(canvas, bandRect);

    final showRichTypography = canvasSize.height >= 72 && labelRect.width >= 34;

    if (!showRichTypography) {
      // Compact icon/thumb mode: clean bar lines + botanical dot + crisp size pill
      final innerLeft = labelRect.left + labelRect.width * 0.14;
      final innerW = labelRect.width * 0.72;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            innerLeft,
            bandRect.bottom + labelRect.height * 0.13,
            innerW,
            3.0,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = spec.primaryColor.withValues(alpha: 0.55),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            innerLeft,
            bandRect.bottom + labelRect.height * 0.28,
            innerW * 0.65,
            2.5,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = AppColors.border,
      );
      _drawPackSizeBadge(
        canvas,
        Rect.fromLTWH(
          labelRect.left + 3,
          labelRect.bottom - 14,
          labelRect.width - 6,
          11,
        ),
        fontSize: 7.5,
      );
      canvas.restore();
      return;
    }

    // Full card / detail label mode: bounded TextPainters inside clip
    final hPad = largeStudio ? 8.0 : 4.5;
    final innerLeft = labelRect.left + hPad;
    final innerWidth = (labelRect.width - hPad * 2).clamp(1.0, labelRect.width);

    // Brand inside top accent band
    _drawBoundedText(
      canvas,
      text: brandName,
      rect: Rect.fromLTWH(
        innerLeft,
        bandRect.top + 1,
        innerWidth,
        bandHeight - 2,
      ),
      style: TextStyle(
        color: Colors.white,
        fontSize: largeStudio ? 9.0 : 6.4,
        fontWeight: FontWeight.w800,
        height: 1.15,
      ),
      maxLines: 1,
      alignCenterVertically: true,
    );

    final badgeH = largeStudio ? 18.0 : 12.0;
    final badgeRect = Rect.fromLTWH(
      innerLeft,
      labelRect.bottom - badgeH - (largeStudio ? 6 : 3),
      innerWidth,
      badgeH,
    );

    var cursorY = bandRect.bottom + (largeStudio ? 5.0 : 3.0);
    final availableMidH =
        (badgeRect.top - cursorY - (largeStudio ? 4 : 2)).clamp(0.0, 200.0);

    if (availableMidH >= 10) {
      final hasIngredient =
          activeIngredient != null && activeIngredient!.trim().isNotEmpty;
      final nameMaxH = hasIngredient
          ? (availableMidH * 0.62)
          : availableMidH;
      final nameHeight = _drawBoundedText(
        canvas,
        text: productName,
        rect: Rect.fromLTWH(innerLeft, cursorY, innerWidth, nameMaxH),
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: largeStudio ? 10.5 : 7.0,
          fontWeight: FontWeight.w800,
          height: 1.18,
        ),
        maxLines: largeStudio ? 2 : 1,
      );
      cursorY += nameHeight + (largeStudio ? 2.5 : 1.5);

      if (hasIngredient && badgeRect.top - cursorY >= 9) {
        _drawBoundedText(
          canvas,
          text: activeIngredient!.trim(),
          rect: Rect.fromLTWH(
            innerLeft,
            cursorY,
            innerWidth,
            (badgeRect.top - cursorY).clamp(1.0, 40.0),
          ),
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: largeStudio ? 8.5 : 5.8,
            fontWeight: FontWeight.w600,
            height: 1.15,
          ),
          maxLines: 1,
        );
      }
    }

    _drawPackSizeBadge(
      canvas,
      badgeRect,
      fontSize: largeStudio ? 9.5 : 6.6,
    );

    canvas.restore();
  }

  void _paintPatternOverlay(Canvas canvas, Rect bandRect) {
    final overlayPaint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    switch (spec.pattern) {
      case PackAccentPattern.diagonalBand:
        canvas.drawPath(
          Path()
            ..moveTo(bandRect.left + bandRect.width * 0.55, bandRect.top)
            ..lineTo(bandRect.right, bandRect.top)
            ..lineTo(bandRect.right, bandRect.bottom)
            ..lineTo(bandRect.left + bandRect.width * 0.35, bandRect.bottom)
            ..close(),
          overlayPaint,
        );
      case PackAccentPattern.chevron:
        final midX = bandRect.center.dx;
        canvas.drawPath(
          Path()
            ..moveTo(bandRect.left, bandRect.bottom)
            ..lineTo(midX, bandRect.top)
            ..lineTo(bandRect.right, bandRect.bottom)
            ..close(),
          overlayPaint,
        );
      case PackAccentPattern.cornerWave:
        canvas.drawCircle(
          Offset(bandRect.right, bandRect.top),
          bandRect.height * 1.15,
          overlayPaint,
        );
      case PackAccentPattern.twinStripe:
        canvas.drawRect(
          Rect.fromLTWH(
            bandRect.left,
            bandRect.bottom - 3,
            bandRect.width,
            2,
          ),
          overlayPaint,
        );
    }
  }

  void _drawPackSizeBadge(
    Canvas canvas,
    Rect badgeRect, {
    required double fontSize,
  }) {
    if (badgeRect.height < 6 || badgeRect.width < 12) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(badgeRect, const Radius.circular(99)),
      Paint()..color = spec.tintBgColor,
    );
    _drawBoundedText(
      canvas,
      text: packSizeText,
      rect: Rect.fromLTWH(
        badgeRect.left + 3,
        badgeRect.top,
        (badgeRect.width - 6).clamp(1.0, badgeRect.width),
        badgeRect.height,
      ),
      style: TextStyle(
        color: AppColors.textPrimary,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        height: 1.1,
      ),
      maxLines: 1,
      textAlign: TextAlign.center,
      alignCenterVertically: true,
      forceLtr: true,
    );
  }

  double _drawBoundedText(
    Canvas canvas, {
    required String text,
    required Rect rect,
    required TextStyle style,
    required int maxLines,
    TextAlign? textAlign,
    bool alignCenterVertically = false,
    bool forceLtr = false,
  }) {
    if (rect.width <= 1 || rect.height <= 1 || text.trim().isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: forceLtr ? TextDirection.ltr : textDirection,
      textAlign: textAlign ??
          (textDirection == TextDirection.rtl ? TextAlign.right : TextAlign.left),
      maxLines: maxLines,
      ellipsis: '...',
    )..layout(maxWidth: rect.width);

    canvas.save();
    canvas.clipRect(rect);
    final dy = alignCenterVertically
        ? rect.top + ((rect.height - painter.height) / 2).clamp(0.0, rect.height)
        : rect.top;
    final dx = textAlign == TextAlign.center
        ? rect.left + ((rect.width - painter.width) / 2).clamp(0.0, rect.width)
        : rect.left;
    painter.paint(canvas, Offset(dx, dy));
    canvas.restore();
    return painter.height.clamp(0.0, rect.height);
  }

  @override
  bool shouldRepaint(covariant _ProductPackArtPainter oldDelegate) =>
      oldDelegate.spec != spec ||
      oldDelegate.brandName != brandName ||
      oldDelegate.productName != productName ||
      oldDelegate.activeIngredient != activeIngredient ||
      oldDelegate.packSizeText != packSizeText ||
      oldDelegate.largeStudio != largeStudio ||
      oldDelegate.textDirection != textDirection;
}
