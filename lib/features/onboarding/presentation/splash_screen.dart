import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/cloud_sync_service.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/services/firebase_startup_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import 'onboarding_providers.dart';

/// Screen 1: Deep emerald startup splash with vector leaf/wheat pattern,
/// vector shield-and-leaf mark, white branding, thin progress bar, and
/// first-launch anonymous sign-in offline gate with Retry.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;
  bool _minTimeElapsed = false;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _minTimeElapsed = true);
      unawaited(_maybeAdvance());
    });
  }

  Future<void> _maybeAdvance() async {
    if (!mounted || !_minTimeElapsed) return;
    final requiresAuthGate = ref.read(requiresCloudAuthGateProvider);
    final uid = ref.read(currentUidProvider);
    final isSignedIn = uid != null && uid.trim().isNotEmpty;

    if (!requiresAuthGate || isSignedIn) {
      if (isSignedIn) {
        await ref
            .read(cloudSyncControllerProvider.notifier)
            .syncForCurrentUser()
            .timeout(const Duration(seconds: 8), onTimeout: () {});
      }
      if (!mounted) return;
      ref.read(splashCompletedProvider.notifier).markCompleted();
    }
  }

  Future<void> _retrySignIn() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      final ok = await ref
          .read(firebaseStartupControllerProvider.notifier)
          .retryAnonymousSignIn();
      if (!mounted) return;
      if (ok) {
        await ref.read(cloudSyncControllerProvider.notifier).syncForCurrentUser();
        if (!mounted) return;
        ref.read(splashCompletedProvider.notifier).markCompleted();
      }
    } finally {
      if (mounted) {
        setState(() => _retrying = false);
      }
    }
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
    final requiresAuthGate = ref.watch(requiresCloudAuthGateProvider);
    final uid = ref.watch(currentUidProvider);
    final isSignedIn = uid != null && uid.trim().isNotEmpty;
    final showOfflineGate = _minTimeElapsed && requiresAuthGate && !isSignedIn;

    ref.listen<String?>(currentUidProvider, (_, next) {
      if (next != null && next.trim().isNotEmpty) {
        unawaited(_maybeAdvance());
      }
    });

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
              child: SingleChildScrollView(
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
                    if (!showOfflineGate) ...[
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
                    ] else ...[
                      Container(
                        key: const ValueKey('splash_offline_gate_card'),
                        constraints: const BoxConstraints(maxWidth: 360),
                        padding: const EdgeInsets.all(AppTokens.spaceMd),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius:
                              BorderRadius.circular(AppTokens.cardRadius),
                          boxShadow: AppTokens.elevationHigh,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: IconBadge(
                                icon: Icons.wifi_off_rounded,
                                color: AppColors.soilBrown,
                                backgroundColor: AppColors.accentSoft,
                                borderColor: AppColors.accent.withValues(
                                  alpha: 0.4,
                                ),
                                size: IconBadgeSize.lg,
                              ),
                            ),
                            const SizedBox(height: AppTokens.spaceSm + 4),
                            Text(
                              l10n.splashConnectInternet,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppTokens.spaceSm),
                            Text(
                              l10n.splashSignInRequiredSubtext,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppTokens.spaceMd),
                            PrimaryButton(
                              key: const ValueKey('splash_retry_signin_btn'),
                              label: l10n.retryLabel,
                              icon: Icons.refresh_rounded,
                              isLoading: _retrying,
                              onPressed: _retrySignIn,
                            ),
                          ],
                        ),
                      ),
                    ],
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
