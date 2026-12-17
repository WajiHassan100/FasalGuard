import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import 'onboarding_providers.dart';

/// Screen 1: Deep emerald startup splash with vector leaf/wheat pattern,
/// vector shield-and-leaf mark, white branding, and thin progress bar.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      ref.read(splashCompletedProvider.notifier).markCompleted();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
            ),
          ),
          const IgnorePointer(
            child: CustomPaint(
              painter: _SplashLeafWheatPatternPainter(),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.spaceLg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _FasalGuardLogoMark(),
                    const SizedBox(height: AppTokens.spaceLg),
                    Text(
                      l10n.appName,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        fontSize: 32,
                        color: Colors.white,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      l10n.appTagline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceXl),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppTokens.pillRadius),
                        child: LinearProgressIndicator(
                          minHeight: 5,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.accent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    Text(
                      l10n.splashLoading,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FasalGuardLogoMark extends StatelessWidget {
  const _FasalGuardLogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 118,
      height: 118,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.accent, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(
            Icons.shield_rounded,
            size: 78,
            color: AppColors.accent,
          ),
          Positioned(
            bottom: 33,
            child: Icon(
              Icons.eco_rounded,
              size: 36,
              color: AppColors.primaryDark.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashLeafWheatPatternPainter extends CustomPainter {
  const _SplashLeafWheatPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final stemPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const spacingX = 76.0;
    const spacingY = 88.0;
    var row = 0;
    for (double y = 16; y < size.height + spacingY; y += spacingY) {
      final offsetX = (row % 2 == 0) ? 0.0 : spacingX / 2;
      for (double x = -spacingX + offsetX;
          x < size.width + spacingX;
          x += spacingX) {
        final center = Offset(x, y);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-math.pi / 10);

        // Subtle wheat-leaf arc pair
        final path = Path()
          ..moveTo(0, 16)
          ..quadraticBezierTo(-11, 2, 0, -14)
          ..quadraticBezierTo(11, 2, 0, 16);
        canvas.drawPath(path, leafPaint);
        canvas.drawLine(const Offset(0, -12), const Offset(0, 20), stemPaint);

        canvas.restore();
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
