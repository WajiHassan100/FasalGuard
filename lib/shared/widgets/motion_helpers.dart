import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Plays a subtle ease-out fade and upward slide once on first mount.
///
/// Honors `MediaQuery.disableAnimations` by rendering immediately without motion.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 14,
  });

  final Widget child;
  final int index;
  final double offsetY;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  static const int _staggerMs = 45;
  static const int _maxStaggerSteps = 6;
  static const int _slideMs = 260;

  late final AnimationController _controller;
  late final Animation<double> _curvedProgress;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    final delayMs = widget.index.clamp(0, _maxStaggerSteps) * _staggerMs;
    final totalMs = delayMs + _slideMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    final startFraction = totalMs == 0 ? 0.0 : (delayMs / totalMs);
    _curvedProgress = CurvedAnimation(
      parent: _controller,
      curve: Interval(startFraction, 1.0, curve: AppTokens.motionCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    if (AppTokens.isReducedMotion(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppTokens.isReducedMotion(context) || _controller.isCompleted) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _curvedProgress,
      child: widget.child,
      builder: (context, child) {
        final t = _curvedProgress.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * widget.offsetY),
            child: child,
          ),
        );
      },
    );
  }
}

/// Ease-out count-up animation that always settles on the exact target [value].
///
/// Honors `MediaQuery.disableAnimations` by rendering [value] immediately.
class CountUpNumber extends StatefulWidget {
  const CountUpNumber({
    super.key,
    required this.value,
    required this.builder,
    this.duration = AppTokens.transitionSlow,
  });

  final num value;
  final Widget Function(BuildContext context, num currentValue) builder;
  final Duration duration;

  @override
  State<CountUpNumber> createState() => _CountUpNumberState();
}

class _CountUpNumberState extends State<CountUpNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  num _from = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = Tween<double>(
      begin: 0,
      end: widget.value.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: AppTokens.motionCurve));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppTokens.isReducedMotion(context)) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant CountUpNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = _controller.isCompleted ? oldWidget.value : _animation.value;
      _animation = Tween<double>(
        begin: _from.toDouble(),
        end: widget.value.toDouble(),
      ).animate(
        CurvedAnimation(parent: _controller, curve: AppTokens.motionCurve),
      );
      if (AppTokens.isReducedMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppTokens.isReducedMotion(context) || _controller.isCompleted) {
      return widget.builder(context, widget.value);
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final effectiveValue =
            _controller.isCompleted ? widget.value : _animation.value;
        return widget.builder(context, effectiveValue);
      },
    );
  }
}
