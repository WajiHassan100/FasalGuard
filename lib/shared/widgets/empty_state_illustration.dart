import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Semantic illustration variants for [EmptyStateCard].
enum EmptyIllustrationKind {
  cart,
  orders,
  scans,
  tasks,
  alerts,
  price,
  store,
}

/// Code-drawn vector empty-state artwork wrapped in a [RepaintBoundary].
class EmptyStateIllustration extends StatelessWidget {
  const EmptyStateIllustration({
    super.key,
    required this.kind,
    this.width = 116,
    this.height = 92,
  });

  final EmptyIllustrationKind kind;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: ValueKey('empty_illustration_${kind.name}'),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _EmptyStateIllustrationPainter(kind: kind),
        ),
      ),
    );
  }
}

class _EmptyStateIllustrationPainter extends CustomPainter {
  const _EmptyStateIllustrationPainter({required this.kind});

  final EmptyIllustrationKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft organic background blob shared across empty scenes
    final blobPaint = Paint()
      ..color = kind == EmptyIllustrationKind.price
          ? AppColors.surfaceTint
          : AppColors.primarySoft.withValues(alpha: 0.85);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.54),
        width: w * 0.84,
        height: h * 0.72,
      ),
      blobPaint,
    );

    // Ground ellipse shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.85),
        width: w * 0.52,
        height: h * 0.08,
      ),
      Paint()..color = AppColors.shadowEmerald.withValues(alpha: 0.08),
    );

    // Calm ambient dots
    final dotPaint = Paint()..color = AppColors.accent.withValues(alpha: 0.55);
    canvas.drawCircle(Offset(w * 0.16, h * 0.28), 3.0, dotPaint);
    canvas.drawCircle(Offset(w * 0.84, h * 0.34), 2.5, dotPaint);
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.70),
      2.0,
      Paint()..color = AppColors.primary.withValues(alpha: 0.35),
    );

    switch (kind) {
      case EmptyIllustrationKind.cart:
        _paintCart(canvas, w, h);
      case EmptyIllustrationKind.orders:
        _paintOrders(canvas, w, h);
      case EmptyIllustrationKind.scans:
        _paintScans(canvas, w, h);
      case EmptyIllustrationKind.tasks:
        _paintTasks(canvas, w, h);
      case EmptyIllustrationKind.alerts:
        _paintAlerts(canvas, w, h);
      case EmptyIllustrationKind.price:
        _paintPrice(canvas, w, h);
      case EmptyIllustrationKind.store:
        _paintStore(canvas, w, h);
    }
  }

  void _paintCart(Canvas canvas, double w, double h) {
    // Leaf sprig inside basket
    final leafPaint = Paint()..color = AppColors.primaryLight;
    canvas.save();
    canvas.translate(w * 0.44, h * 0.42);
    canvas.rotate(-0.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.16, height: h * 0.12),
      leafPaint,
    );
    canvas.restore();

    // Basket body
    final bodyPath = Path()
      ..moveTo(w * 0.28, h * 0.48)
      ..lineTo(w * 0.72, h * 0.48)
      ..lineTo(w * 0.66, h * 0.78)
      ..lineTo(w * 0.34, h * 0.78)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = AppColors.accentSoft);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = AppColors.soilBrown
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );

    // Basket weave lines & rim
    final stroke = Paint()
      ..color = AppColors.soilBrown
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(w * 0.25, h * 0.48), Offset(w * 0.75, h * 0.48), stroke);
    final innerLine = Paint()
      ..color = AppColors.soilBrown.withValues(alpha: 0.45)
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(w * 0.44, h * 0.54), Offset(w * 0.45, h * 0.73), innerLine);
    canvas.drawLine(Offset(w * 0.56, h * 0.54), Offset(w * 0.55, h * 0.73), innerLine);

    // Arch handle
    final handle = Path()
      ..moveTo(w * 0.36, h * 0.48)
      ..quadraticBezierTo(w * 0.5, h * 0.22, w * 0.64, h * 0.48);
    canvas.drawPath(handle, stroke);
  }

  void _paintOrders(Canvas canvas, double w, double h) {
    final docRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.32, h * 0.22, w * 0.36, h * 0.56),
      const Radius.circular(8),
    );
    canvas.drawRRect(docRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      docRect,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final linePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.38)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.39, h * 0.38), Offset(w * 0.61, h * 0.38), linePaint);
    canvas.drawLine(Offset(w * 0.39, h * 0.49), Offset(w * 0.57, h * 0.49), linePaint);
    canvas.drawLine(Offset(w * 0.39, h * 0.60), Offset(w * 0.53, h * 0.60), linePaint);

    // Gold tag badge bottom-right
    canvas.drawCircle(
      Offset(w * 0.67, h * 0.68),
      11,
      Paint()..color = AppColors.accentSoft,
    );
    canvas.drawCircle(
      Offset(w * 0.67, h * 0.68),
      11,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(
      Offset(w * 0.67, h * 0.68),
      3,
      Paint()..color = AppColors.soilBrown,
    );
  }

  void _paintScans(Canvas canvas, double w, double h) {
    // Leaf inside reticle frame
    final leafPath = Path()
      ..moveTo(w * 0.50, h * 0.72)
      ..quadraticBezierTo(w * 0.32, h * 0.56, w * 0.46, h * 0.31)
      ..quadraticBezierTo(w * 0.68, h * 0.42, w * 0.50, h * 0.72)
      ..close();
    canvas.drawPath(leafPath, Paint()..color = AppColors.primaryLight);
    canvas.drawPath(
      leafPath,
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.72),
      Offset(w * 0.49, h * 0.42),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Camera viewfinder corner brackets
    final bracket = Paint()
      ..color = AppColors.primaryDark
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const arm = 10.0;
    final left = w * 0.28;
    final right = w * 0.72;
    final top = h * 0.22;
    final bottom = h * 0.78;
    canvas.drawPath(
      Path()
        ..moveTo(left, top + arm)
        ..lineTo(left, top)
        ..lineTo(left + arm, top)
        ..moveTo(right - arm, top)
        ..lineTo(right, top)
        ..lineTo(right, top + arm)
        ..moveTo(left, bottom - arm)
        ..lineTo(left, bottom)
        ..lineTo(left + arm, bottom)
        ..moveTo(right - arm, bottom)
        ..lineTo(right, bottom)
        ..lineTo(right, bottom - arm),
      bracket,
    );
  }

  void _paintTasks(Canvas canvas, double w, double h) {
    final calRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.29, h * 0.26, w * 0.42, h * 0.52),
      const Radius.circular(10),
    );
    canvas.drawRRect(calRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.29, h * 0.26, w * 0.42, h * 0.14),
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
      ),
      Paint()..color = AppColors.primary,
    );
    canvas.drawRRect(
      calRect,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Binding rings
    final ringPaint = Paint()
      ..color = AppColors.primaryDark
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.40, h * 0.21), Offset(w * 0.40, h * 0.30), ringPaint);
    canvas.drawLine(Offset(w * 0.60, h * 0.21), Offset(w * 0.60, h * 0.30), ringPaint);

    // Calm spray droplet inside sheet
    final drop = Path()
      ..moveTo(w * 0.50, h * 0.47)
      ..quadraticBezierTo(w * 0.59, h * 0.60, w * 0.50, h * 0.67)
      ..quadraticBezierTo(w * 0.41, h * 0.60, w * 0.50, h * 0.47)
      ..close();
    canvas.drawPath(drop, Paint()..color = AppColors.rainSoft);
    canvas.drawPath(
      drop,
      Paint()
        ..color = AppColors.rainBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _paintAlerts(Canvas canvas, double w, double h) {
    // Calm bell shape
    final bellBody = Path()
      ..moveTo(w * 0.50, h * 0.25)
      ..cubicTo(w * 0.36, h * 0.26, w * 0.34, h * 0.46, w * 0.31, h * 0.63)
      ..lineTo(w * 0.69, h * 0.63)
      ..cubicTo(w * 0.66, h * 0.46, w * 0.64, h * 0.26, w * 0.50, h * 0.25)
      ..close();
    canvas.drawPath(bellBody, Paint()..color = Colors.white);
    canvas.drawPath(
      bellBody,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.70),
      5.0,
      Paint()..color = AppColors.accent,
    );

    // Soft check badge overlay
    canvas.drawCircle(
      Offset(w * 0.67, h * 0.32),
      11,
      Paint()..color = AppColors.primary,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.625, h * 0.32)
        ..lineTo(w * 0.66, h * 0.36)
        ..lineTo(w * 0.715, h * 0.28),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintPrice(Canvas canvas, double w, double h) {
    // Empty chart pedestal + dashed neutral baseline (no fake data points!)
    final card = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.25, h * 0.26, w * 0.50, h * 0.48),
      const Radius.circular(10),
    );
    canvas.drawRRect(card, Paint()..color = Colors.white);
    canvas.drawRRect(
      card,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final dashPaint = Paint()
      ..color = AppColors.soilBrown.withValues(alpha: 0.45)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final x = w * (0.33 + i * 0.10);
      canvas.drawLine(Offset(x, h * 0.56), Offset(x + 5, h * 0.56), dashPaint);
    }

    // Hollow price tag icon inside
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.42),
      9,
      Paint()
        ..color = AppColors.soilBrown
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(w * 0.50 + 6.5 * math.cos(0.75), h * 0.42 + 6.5 * math.sin(0.75)),
      Offset(w * 0.59, h * 0.51),
      Paint()
        ..color = AppColors.soilBrown
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintStore(Canvas canvas, double w, double h) {
    // Crate / store shelf + search lens
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.30, h * 0.34, w * 0.40, h * 0.40),
      const Radius.circular(9),
    );
    canvas.drawRRect(boxRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      boxRect,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(w * 0.30, h * 0.46),
      Offset(w * 0.70, h * 0.46),
      Paint()
        ..color = AppColors.accent
        ..strokeWidth = 3.0,
    );
    canvas.drawCircle(
      Offset(w * 0.65, h * 0.63),
      10,
      Paint()..color = AppColors.primarySoft,
    );
    canvas.drawCircle(
      Offset(w * 0.65, h * 0.63),
      10,
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(w * 0.72, h * 0.70),
      Offset(w * 0.79, h * 0.77),
      Paint()
        ..color = AppColors.primaryDark
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyStateIllustrationPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
