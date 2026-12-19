import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Pure-Flutter shimmer sweep box using [AnimationController] with zero extra packages.
///
/// Renders a calm static placeholder when reduced motion is requested or when
/// animations are paused via [TickerMode].
class ShimmerSkeletonBox extends StatefulWidget {
  const ShimmerSkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.radius = AppTokens.chipRadius,
    this.baseColor,
    this.highlightColor,
    this.animateShimmer,
  });

  final double height;
  final double? width;
  final double radius;
  final Color? baseColor;
  final Color? highlightColor;
  final bool? animateShimmer;

  @override
  State<ShimmerSkeletonBox> createState() => _ShimmerSkeletonBoxState();
}

class _ShimmerSkeletonBoxState extends State<ShimmerSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTokens.shimmerCycle,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowByEnv = widget.animateShimmer ??
        !WidgetsBinding.instance.runtimeType.toString().contains(
          'AutomatedTestWidgetsFlutterBinding',
        );
    final shouldAnimate = allowByEnv &&
        !AppTokens.isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.baseColor ?? AppColors.border.withValues(alpha: 0.48);
    final highlight = widget.highlightColor ?? Colors.white.withValues(alpha: 0.72);
    final borderRadius = BorderRadius.circular(widget.radius);
    final allowByEnv = widget.animateShimmer ??
        !WidgetsBinding.instance.runtimeType.toString().contains(
          'AutomatedTestWidgetsFlutterBinding',
        );

    if (!allowByEnv || AppTokens.isReducedMotion(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: base,
          borderRadius: borderRadius,
        ),
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final slide = (_controller.value * 2.4) - 1.2;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment(slide - 0.8, -0.2),
                end: Alignment(slide + 0.8, 0.2),
                colors: [base, highlight, base],
                stops: const [0.1, 0.5, 0.9],
              ),
            ),
          );
        },
      ),
    );
  }
}
