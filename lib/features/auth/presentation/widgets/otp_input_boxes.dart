import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/mock_auth_config.dart';

/// Custom 6-box numeric OTP input supporting auto-advance, backspace, and paste.
class OtpInputBoxes extends StatefulWidget {
  const OtpInputBoxes({
    super.key,
    required this.onCompleted,
    this.onChanged,
    this.hasError = false,
    this.enabled = true,
    this.resetAndShakeCounter = 0,
  });

  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final bool hasError;
  final bool enabled;
  final int resetAndShakeCounter;

  @override
  State<OtpInputBoxes> createState() => _OtpInputBoxesState();
}

class _OtpInputBoxesState extends State<OtpInputBoxes>
    with SingleTickerProviderStateMixin {
  static const int _length = MockAuthConfig.otpLength;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final List<String> _prevTexts;
  late final AnimationController _shakeController;
  bool _isUpdatingProgrammatically = false;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_length, (_) => TextEditingController());
    _prevTexts = List.filled(_length, '');
    _focusNodes = List.generate(
      _length,
      (index) => FocusNode(
        onKeyEvent: (node, event) => _handleKeyEvent(index, event),
      ),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant OtpInputBoxes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resetAndShakeCounter != oldWidget.resetAndShakeCounter) {
      _clearAndShake();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _currentCode => _controllers.map((c) => c.text).join();

  void _clearAndShake() {
    _isUpdatingProgrammatically = true;
    for (var i = 0; i < _length; i++) {
      _controllers[i].clear();
      _prevTexts[i] = '';
    }
    _isUpdatingProgrammatically = false;
    _shakeController.forward(from: 0);
    if (widget.enabled && mounted) {
      _focusNodes[0].requestFocus();
    }
    widget.onChanged?.call('');
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _isUpdatingProgrammatically = true;
      _controllers[index - 1].clear();
      _prevTexts[index - 1] = '';
      _isUpdatingProgrammatically = false;
      _focusNodes[index - 1].requestFocus();
      widget.onChanged?.call(_currentCode);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleTextChanged(int index, String rawValue) {
    if (_isUpdatingProgrammatically) return;

    final digits = rawValue.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) {
      final wasFilled = _prevTexts[index].isNotEmpty;
      _prevTexts[index] = '';
      widget.onChanged?.call(_currentCode);
      if (wasFilled && index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
      return;
    }

    if (digits.length == 1) {
      _setBoxText(index, digits);
      if (index < _length - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
      final code = _currentCode;
      widget.onChanged?.call(code);
      if (code.length == _length) {
        widget.onCompleted(code);
      }
      return;
    }

    // Handle multi-digit paste (e.g. pasting a 6-digit OTP into any box).
    final startIndex = digits.length >= _length ? 0 : index;
    final count = math.min(digits.length, _length - startIndex);
    for (var offset = 0; offset < count; offset++) {
      _setBoxText(startIndex + offset, digits[offset]);
    }

    final nextFocus = startIndex + count;
    if (nextFocus < _length) {
      _focusNodes[nextFocus].requestFocus();
    } else {
      _focusNodes[_length - 1].unfocus();
    }

    final code = _currentCode;
    widget.onChanged?.call(code);
    if (code.length == _length) {
      widget.onCompleted(code);
    }
  }

  void _setBoxText(int index, String digit) {
    _isUpdatingProgrammatically = true;
    _controllers[index].value = TextEditingValue(
      text: digit,
      selection: TextSelection.collapsed(offset: digit.length),
    );
    _prevTexts[index] = digit;
    _isUpdatingProgrammatically = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          final t = _shakeController.value;
          final dx = math.sin(t * math.pi * 4) * (1 - t) * 8;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: child,
          );
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_length, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: index == 0 || index == _length - 1 ? 2 : 3,
                ),
                child: TextField(
                  key: ValueKey('otp_box_$index'),
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  textInputAction: index == _length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: widget.hasError
                        ? AppColors.warningSoft
                        : _controllers[index].text.isNotEmpty
                            ? AppColors.primarySoft.withValues(alpha: 0.55)
                            : AppColors.card,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: AppTokens.spaceMd,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: widget.hasError
                            ? AppColors.warningRed
                            : _controllers[index].text.isNotEmpty
                                ? AppColors.primary.withValues(alpha: 0.7)
                                : AppColors.border,
                        width: widget.hasError ||
                                _controllers[index].text.isNotEmpty
                            ? 1.8
                            : 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: widget.hasError
                            ? AppColors.warningRed
                            : AppColors.primary,
                        width: 2.2,
                      ),
                    ),
                  ),
                  onChanged: (value) => _handleTextChanged(index, value),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
