import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/weather_condition.dart';

/// Visual scene family derived strictly from real WMO condition and Karachi time.
enum WeatherSceneType {
  clearDay,
  clearNight,
  partlyCloudyDay,
  partlyCloudyNight,
  overcast,
  rain,
  thunderstorm,
  fog,
}

/// Maps [WeatherCategory] and [instant] (plus optional solar bounds) to a scene.
WeatherSceneType resolveWeatherScene(
  WeatherCategory category,
  DateTime instant, {
  DateTime? sunrise,
  DateTime? sunset,
}) {
  final wallInstant = KarachiTime.wallClock(instant);
  var isNight = wallInstant.hour < 6 || wallInstant.hour >= 18;

  if (sunrise != null && sunset != null) {
    final instantDay = KarachiTime.karachiDay(instant);
    final sunriseDay = KarachiTime.karachiDay(sunrise);
    final sunsetDay = KarachiTime.karachiDay(sunset);
    if (instantDay == sunriseDay && instantDay == sunsetDay) {
      isNight = instant.toUtc().isBefore(sunrise.toUtc()) ||
          !instant.toUtc().isBefore(sunset.toUtc());
    }
  }

  return switch (category) {
    WeatherCategory.clear || WeatherCategory.unknown =>
      isNight ? WeatherSceneType.clearNight : WeatherSceneType.clearDay,
    WeatherCategory.partlyCloudy => isNight
        ? WeatherSceneType.partlyCloudyNight
        : WeatherSceneType.partlyCloudyDay,
    WeatherCategory.cloudy => WeatherSceneType.overcast,
    WeatherCategory.fog => WeatherSceneType.fog,
    WeatherCategory.drizzle ||
    WeatherCategory.rain ||
    WeatherCategory.heavyRain ||
    WeatherCategory.snow =>
      WeatherSceneType.rain,
    WeatherCategory.thunderstorm => WeatherSceneType.thunderstorm,
  };
}

/// Illustrated code-drawn weather sky + emerald crop rows painted behind hero content.
///
/// Uses a [RepaintBoundary] and pauses its slow ambient loop when animations are
/// disabled, the route/tab is hidden (`TickerMode`), or the app is backgrounded.
class WeatherSceneBackdrop extends StatefulWidget {
  const WeatherSceneBackdrop({
    super.key,
    required this.sceneType,
    required this.child,
    this.animateAmbient,
  });

  final WeatherSceneType sceneType;
  final Widget child;

  /// Optional override for subtle ambient motion. When null, runs in app
  /// builds (pausing when hidden/reduced motion) and skips infinite repeat loops
  /// under headless test bindings so `pumpAndSettle` completes cleanly.
  final bool? animateAmbient;

  @override
  State<WeatherSceneBackdrop> createState() => _WeatherSceneBackdropState();
}

class _WeatherSceneBackdropState extends State<WeatherSceneBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _ambientController;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTickerState();
  }

  @override
  void didUpdateWidget(covariant WeatherSceneBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sceneType != widget.sceneType) {
      _syncTickerState();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTickerState();
  }

  void _syncTickerState() {
    final allowByEnv = widget.animateAmbient ??
        !WidgetsBinding.instance.runtimeType.toString().contains(
          'AutomatedTestWidgetsFlutterBinding',
        );
    final shouldRun = allowByEnv &&
        _appResumed &&
        !AppTokens.isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun) {
      if (!_ambientController.isAnimating) {
        _ambientController.repeat();
      }
    } else if (_ambientController.isAnimating) {
      _ambientController.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ambientController.dispose();
    super.dispose();
  }

  List<Color> _skyColors() {
    return switch (widget.sceneType) {
      WeatherSceneType.clearDay => AppColors.weatherSunnySkyGradient,
      WeatherSceneType.partlyCloudyDay => AppColors.weatherClearGradient,
      WeatherSceneType.clearNight ||
      WeatherSceneType.partlyCloudyNight =>
        AppColors.weatherNightGradient,
      WeatherSceneType.overcast ||
      WeatherSceneType.fog =>
        AppColors.weatherOvercastGradient,
      WeatherSceneType.rain => AppColors.weatherRainGradient,
      WeatherSceneType.thunderstorm => AppColors.weatherStormGradient,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final reducedMotion = AppTokens.isReducedMotion(context);

    return DecoratedBox(
      key: ValueKey('weather_hero_scene_${widget.sceneType.name}'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _skyColors(),
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(AppTokens.cardRadiusLg),
        boxShadow: AppTokens.elevationHigh,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.cardRadiusLg),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _ambientController,
                  builder: (context, _) {
                    final phase =
                        reducedMotion ? 0.0 : _ambientController.value;
                    return CustomPaint(
                      painter: _WeatherScenePainter(
                        sceneType: widget.sceneType,
                        phase: phase,
                        isRtl: isRtl,
                      ),
                    );
                  },
                ),
              ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

class _WeatherScenePainter extends CustomPainter {
  const _WeatherScenePainter({
    required this.sceneType,
    required this.phase,
    required this.isRtl,
  });

  final WeatherSceneType sceneType;
  final double phase;
  final bool isRtl;

  static const _gold = AppColors.accent;
  static const _mint = AppColors.primarySoft;
  static const _fieldDark = AppColors.primaryDark;
  static const _fieldMid = AppColors.primary;
  static const _fieldLight = AppColors.primaryLight;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final w = size.width;
    final h = size.height;
    final celestialX = isRtl ? w * 0.18 : w * 0.82;
    final celestialY = h * 0.21;
    final pulse = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);

    switch (sceneType) {
      case WeatherSceneType.clearDay:
        _paintSun(canvas, Offset(celestialX, celestialY), w * 0.085, pulse);
      case WeatherSceneType.clearNight:
        _paintNightSky(canvas, size, Offset(celestialX, celestialY), pulse);
      case WeatherSceneType.partlyCloudyDay:
        _paintSun(canvas, Offset(celestialX, celestialY), w * 0.072, pulse);
        _paintCloudBank(
          canvas,
          Offset(celestialX + (isRtl ? 28 : -28), celestialY + 18),
          scale: 1.0,
          opacity: 0.26,
        );
      case WeatherSceneType.partlyCloudyNight:
        _paintNightSky(canvas, size, Offset(celestialX, celestialY), pulse);
        _paintCloudBank(
          canvas,
          Offset(celestialX + (isRtl ? 24 : -24), celestialY + 20),
          scale: 0.95,
          opacity: 0.22,
        );
      case WeatherSceneType.overcast:
        _paintCloudBank(
          canvas,
          Offset(w * (0.28 + 0.03 * math.sin(phase * 2 * math.pi)), h * 0.19),
          scale: 1.15,
          opacity: 0.20,
        );
        _paintCloudBank(
          canvas,
          Offset(w * (0.72 - 0.03 * math.sin(phase * 2 * math.pi)), h * 0.24),
          scale: 1.35,
          opacity: 0.26,
        );
      case WeatherSceneType.fog:
        _paintFogBands(canvas, size, phase);
      case WeatherSceneType.rain:
        _paintCloudBank(
          canvas,
          Offset(celestialX, celestialY + 4),
          scale: 1.25,
          opacity: 0.28,
        );
        _paintRain(canvas, size, phase, isRtl);
      case WeatherSceneType.thunderstorm:
        _paintCloudBank(
          canvas,
          Offset(celestialX, celestialY + 2),
          scale: 1.3,
          opacity: 0.30,
        );
        _paintRain(canvas, size, phase, isRtl);
        _paintLightningBolt(
          canvas,
          Offset(celestialX, celestialY + 18),
          0.75 + 0.25 * pulse,
        );
    }

    _paintAgriculturalHills(canvas, size, isRtl);
  }

  void _paintSun(Canvas canvas, Offset center, double radius, double pulse) {
    final haloPaint = Paint()
      ..color = _gold.withValues(alpha: 0.16 + 0.06 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(center, radius * 2.0, haloPaint);

    final rayPaint = Paint()
      ..color = _gold.withValues(alpha: 0.38)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    const rayCount = 8;
    for (var i = 0; i < rayCount; i++) {
      final angle = (i / rayCount) * 2 * math.pi + phase * 0.5;
      final inner = radius * 1.25;
      final outer = radius * (1.58 + 0.12 * pulse);
      canvas.drawLine(
        center + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        center + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        rayPaint,
      );
    }

    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.accentSoft,
          _gold,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sunPaint);
  }

  void _paintNightSky(
    Canvas canvas,
    Size size,
    Offset center,
    double pulse,
  ) {
    final glowPaint = Paint()
      ..color = _mint.withValues(alpha: 0.14 + 0.05 * pulse);
    canvas.drawCircle(center, 36, glowPaint);

    final moonRadius = 18.0;
    final moonPaint = Paint()..color = _mint;
    final cutPaint = Paint()..color = AppColors.weatherNightGradient.first;
    canvas.saveLayer(
      Rect.fromCircle(center: center, radius: moonRadius + 4),
      Paint(),
    );
    canvas.drawCircle(center, moonRadius, moonPaint);
    canvas.drawCircle(
      center + Offset(isRtl ? -7.5 : 7.5, -5),
      moonRadius * 0.88,
      cutPaint..blendMode = BlendMode.clear,
    );
    canvas.restore();

    final starPaint = Paint()..color = Colors.white;
    final starOffsets = <Offset>[
      Offset(size.width * 0.25, size.height * 0.14),
      Offset(size.width * 0.48, size.height * 0.10),
      Offset(size.width * 0.63, size.height * 0.22),
      Offset(size.width * 0.15, size.height * 0.30),
      Offset(size.width * 0.54, size.height * 0.31),
    ];
    for (var i = 0; i < starOffsets.length; i++) {
      final twinkle = 0.4 + 0.55 * math.sin((phase * 2 * math.pi) + i * 1.3).abs();
      starPaint.color = Colors.white.withValues(alpha: twinkle.clamp(0.25, 0.9));
      canvas.drawCircle(starOffsets[i], i.isEven ? 2.0 : 1.4, starPaint);
    }
  }

  void _paintCloudBank(
    Canvas canvas,
    Offset center, {
    required double scale,
    required double opacity,
  }) {
    final paint = Paint()..color = Colors.white.withValues(alpha: opacity);
    final baseWidth = 76 * scale;
    final baseHeight = 26 * scale;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: baseWidth, height: baseHeight),
      Radius.circular(14 * scale),
    );
    canvas.drawRRect(rect, paint);
    canvas.drawCircle(
      center + Offset(-16 * scale, -10 * scale),
      18 * scale,
      paint,
    );
    canvas.drawCircle(
      center + Offset(10 * scale, -14 * scale),
      21 * scale,
      paint,
    );
  }

  void _paintFogBands(Canvas canvas, Size size, double phase) {
    final drift = 12 * math.sin(phase * 2 * math.pi);
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6.0;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.18 + i * 0.11);
      final offset = i.isEven ? drift : -drift;
      paint.color = Colors.white.withValues(alpha: 0.14 - i * 0.015);
      canvas.drawLine(
        Offset(size.width * 0.08 + offset, y),
        Offset(size.width * 0.92 + offset, y),
        paint,
      );
    }
  }

  void _paintRain(Canvas canvas, Size size, double phase, bool isRtl) {
    final dropPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final slant = isRtl ? 6.0 : -6.0;
    const cols = 7;
    for (var i = 0; i < cols; i++) {
      final x = size.width * (0.14 + i * 0.12);
      final fall = ((phase + i * 0.19) % 1.0) * size.height * 0.45;
      final yStart = size.height * 0.12 + fall;
      canvas.drawLine(
        Offset(x, yStart),
        Offset(x + slant, yStart + 14),
        dropPaint,
      );
    }
  }

  void _paintLightningBolt(Canvas canvas, Offset topCenter, double opacity) {
    final bolt = Path()
      ..moveTo(topCenter.dx, topCenter.dy)
      ..lineTo(topCenter.dx - 7, topCenter.dy + 15)
      ..lineTo(topCenter.dx + 1, topCenter.dy + 15)
      ..lineTo(topCenter.dx - 5, topCenter.dy + 31)
      ..lineTo(topCenter.dx + 9, topCenter.dy + 11)
      ..lineTo(topCenter.dx + 1, topCenter.dy + 11)
      ..close();

    canvas.drawPath(
      bolt,
      Paint()..color = _gold.withValues(alpha: opacity.clamp(0.4, 0.95)),
    );
  }

  void _paintAgriculturalHills(Canvas canvas, Size size, bool isRtl) {
    final w = size.width;
    final h = size.height;
    final crestY = h * 0.69;

    // Back emerald rolling ridge
    final backHill = Path()
      ..moveTo(0, h)
      ..lineTo(0, crestY + 12)
      ..quadraticBezierTo(w * 0.30, crestY - 12, w * 0.62, crestY + 4)
      ..quadraticBezierTo(w * 0.85, crestY + 14, w, crestY - 4)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backHill, Paint()..color = _fieldLight.withValues(alpha: 0.42));

    // Foreground dark emerald planted field with crop rows
    final frontHill = Path()
      ..moveTo(0, h)
      ..lineTo(0, crestY + 24)
      ..quadraticBezierTo(w * 0.45, crestY + 8, w, crestY + 22)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = _fieldDark.withValues(alpha: 0.58));

    // Stylized perspective crop rows converging toward field horizon
    final furrowPaint = Paint()
      ..color = _mint.withValues(alpha: 0.14)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final horizonX = isRtl ? w * 0.28 : w * 0.72;
    final horizonY = crestY + 12;
    for (var i = 0; i < 5; i++) {
      final bottomX = w * (0.12 + i * 0.20);
      final rowPath = Path()
        ..moveTo(horizonX, horizonY)
        ..quadraticBezierTo(
          (horizonX + bottomX) / 2,
          horizonY + (h - horizonY) * 0.45,
          bottomX,
          h,
        );
      canvas.drawPath(rowPath, furrowPaint);
    }

    // Subtle foreground field highlight curve
    final accentRim = Path()
      ..moveTo(0, crestY + 24)
      ..quadraticBezierTo(w * 0.45, crestY + 8, w, crestY + 22);
    canvas.drawPath(
      accentRim,
      Paint()
        ..color = _fieldMid.withValues(alpha: 0.55)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _WeatherScenePainter oldDelegate) {
    return oldDelegate.sceneType != sceneType ||
        oldDelegate.phase != phase ||
        oldDelegate.isRtl != isRtl;
  }
}

/// Compact custom-painted weather glyph used inside 5-day forecast chips.
class WeatherGlyphIcon extends StatelessWidget {
  const WeatherGlyphIcon({
    super.key,
    required this.category,
    this.size = 28,
    this.highlight = false,
  });

  final WeatherCategory category;
  final double size;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WeatherGlyphPainter(category: category, highlight: highlight),
      ),
    );
  }
}

class _WeatherGlyphPainter extends CustomPainter {
  const _WeatherGlyphPainter({
    required this.category,
    required this.highlight,
  });

  final WeatherCategory category;
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.24;

    switch (category) {
      case WeatherCategory.clear || WeatherCategory.unknown:
        _drawSun(canvas, c, r);
      case WeatherCategory.partlyCloudy:
        _drawSun(canvas, c + Offset(-r * 0.42, -r * 0.35), r * 0.72);
        _drawCloud(canvas, c + Offset(r * 0.2, r * 0.25), r * 1.15);
      case WeatherCategory.cloudy:
        _drawCloud(canvas, c, r * 1.35);
      case WeatherCategory.fog:
        final p = Paint()
          ..color = AppColors.textSecondary
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        for (var i = -1; i <= 1; i++) {
          final y = c.dy + i * 5.0;
          canvas.drawLine(Offset(4, y), Offset(size.width - 4, y), p);
        }
      case WeatherCategory.drizzle ||
          WeatherCategory.rain ||
          WeatherCategory.heavyRain ||
          WeatherCategory.snow:
        _drawCloud(canvas, c + Offset(0, -r * 0.35), r * 1.15);
        final drop = Paint()
          ..color = AppColors.rainBlue
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
        for (var i = -1; i <= 1; i++) {
          final x = c.dx + i * 5.5;
          canvas.drawLine(
            Offset(x, c.dy + r * 0.45),
            Offset(x - 1.5, c.dy + r * 1.25),
            drop,
          );
        }
      case WeatherCategory.thunderstorm:
        _drawCloud(canvas, c + Offset(0, -r * 0.4), r * 1.15, dark: true);
        final bolt = Path()
          ..moveTo(c.dx + 1, c.dy + r * 0.15)
          ..lineTo(c.dx - 3.5, c.dy + r * 0.8)
          ..lineTo(c.dx + 0.5, c.dy + r * 0.8)
          ..lineTo(c.dx - 2, c.dy + r * 1.45);
        canvas.drawPath(
          bolt,
          Paint()
            ..color = AppColors.accent
            ..strokeWidth = 2.2
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  void _drawSun(Canvas canvas, Offset center, double radius) {
    final sunPaint = Paint()..color = AppColors.accent;
    canvas.drawCircle(center, radius, sunPaint);
    final ray = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.78)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = (i / 6) * 2 * math.pi;
      canvas.drawLine(
        center + Offset(math.cos(a) * radius * 1.35, math.sin(a) * radius * 1.35),
        center + Offset(math.cos(a) * radius * 1.75, math.sin(a) * radius * 1.75),
        ray,
      );
    }
  }

  void _drawCloud(Canvas canvas, Offset center, double width, {bool dark = false}) {
    final color = dark
        ? AppColors.textSecondary
        : (highlight ? AppColors.primary : const Color(0xFF7B8E88));
    final paint = Paint()..color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + Offset(0, width * 0.15),
          width: width * 1.75,
          height: width * 0.75,
        ),
        Radius.circular(width * 0.4),
      ),
      paint,
    );
    canvas.drawCircle(
      center + Offset(-width * 0.25, -width * 0.12),
      width * 0.42,
      paint,
    );
    canvas.drawCircle(
      center + Offset(width * 0.22, -width * 0.18),
      width * 0.48,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _WeatherGlyphPainter oldDelegate) =>
      oldDelegate.category != category || oldDelegate.highlight != highlight;
}
