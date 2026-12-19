import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// High-contrast 56dp filled Emerald call-to-action button with tactile feedback.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = widget.isLoading ? null : widget.onPressed;
    final canAnimate =
        effectiveOnPressed != null && !AppTokens.isReducedMotion(context);

    final Widget content = widget.isLoading
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 22),
                const SizedBox(width: AppTokens.spaceSm),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return Listener(
      onPointerDown: canAnimate ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: canAnimate ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          canAnimate ? (_) => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: canAnimate && _pressed ? 0.98 : 1.0,
        duration: AppTokens.transitionFast,
        curve: AppTokens.motionCurve,
        child: SizedBox(
          width: widget.isFullWidth ? double.infinity : null,
          height: AppTokens.buttonMinHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
              boxShadow: effectiveOnPressed != null
                  ? AppTokens.elevationLow
                  : null,
            ),
            child: FilledButton(
              onPressed: effectiveOnPressed,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// High-contrast 56dp outlined Emerald secondary button with loading and press states.
class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = widget.isLoading ? null : widget.onPressed;
    final canAnimate =
        effectiveOnPressed != null && !AppTokens.isReducedMotion(context);

    return Listener(
      onPointerDown: canAnimate ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: canAnimate ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          canAnimate ? (_) => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: canAnimate && _pressed ? 0.98 : 1.0,
        duration: AppTokens.transitionFast,
        curve: AppTokens.motionCurve,
        child: SizedBox(
          width: widget.isFullWidth ? double.infinity : null,
          height: AppTokens.buttonMinHeight,
          child: OutlinedButton(
            onPressed: effectiveOnPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
              ),
            ),
            child: widget.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, size: 20),
                        const SizedBox(width: AppTokens.spaceSm),
                      ],
                      Flexible(
                        child: Text(
                          widget.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
