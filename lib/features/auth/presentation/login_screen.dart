import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/mock_auth_config.dart';
import '../domain/mock_otp_service.dart';
import '../domain/phone_validator.dart';
import 'auth_session_provider.dart';
import 'widgets/otp_input_boxes.dart';

/// Optional latency override used by automated tests.
final mockAuthLatencyOverrideProvider = Provider<Duration?>((ref) => null);

/// Screen 3: Mocked Pakistani phone number entry and 6-digit OTP verification.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  late final MockOtpService _otpService;

  bool _isOtpStep = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  String _normalizedPhone = '';
  PhoneValidationError? _phoneError;
  String? _otpErrorText;
  int _otpShakeCounter = 0;
  int _resendSecondsLeft = 0;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _otpService = MockOtpService(
      latencyOverride: ref.read(mockAuthLatencyOverrideProvider),
    );
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() {
      _resendSecondsLeft = MockAuthConfig.resendCooldownSeconds;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _resendSecondsLeft = 0);
      } else {
        setState(() => _resendSecondsLeft -= 1);
      }
    });
  }

  Future<void> _onSendOtp() async {
    final result = PakistanPhoneValidator.validateAndNormalize(
      _phoneController.text,
    );
    if (!result.isValid) {
      setState(() => _phoneError = result.error);
      return;
    }

    setState(() {
      _phoneError = null;
      _isSendingOtp = true;
    });

    await _otpService.sendOtp();
    if (!mounted) return;

    setState(() {
      _isSendingOtp = false;
      _isOtpStep = true;
      _normalizedPhone = result.normalizedE164!;
      _otpErrorText = null;
      _otpShakeCounter += 1;
    });
    _startResendCooldown();
  }

  Future<void> _onResendOtp() async {
    if ((_resendSecondsLeft > 0 && !_otpService.isLocked) ||
        _isSendingOtp ||
        _isVerifyingOtp) {
      return;
    }

    setState(() {
      _isSendingOtp = true;
      _otpErrorText = null;
    });
    await _otpService.sendOtp();
    if (!mounted) return;

    setState(() {
      _isSendingOtp = false;
      _otpShakeCounter += 1;
    });
    _startResendCooldown();
  }

  Future<void> _onOtpCompleted(String code) async {
    if (_isVerifyingOtp || _otpService.isLocked) return;

    setState(() {
      _isVerifyingOtp = true;
      _otpErrorText = null;
    });

    final result = await _otpService.verifyOtp(code);
    if (!mounted) return;

    final l10n = context.l10n;
    switch (result.status) {
      case OtpVerifyStatus.success:
        _resendTimer?.cancel();
        await ref
            .read(authSessionProvider.notifier)
            .loginWithPhone(_normalizedPhone);
        if (!mounted) return;
        context.go(AppRoutes.farmSetup);
      case OtpVerifyStatus.wrongCode:
        setState(() {
          _isVerifyingOtp = false;
          _otpErrorText = l10n.otpWrongCode(result.remainingAttempts);
          _otpShakeCounter += 1;
        });
      case OtpVerifyStatus.attemptsExceeded:
        setState(() {
          _isVerifyingOtp = false;
          _otpErrorText = l10n.otpTooManyAttempts;
          _otpShakeCounter += 1;
        });
    }
  }

  void _backToPhoneEntry() {
    _resendTimer?.cancel();
    _otpService.resetAttempts();
    setState(() {
      _isOtpStep = false;
      _isVerifyingOtp = false;
      _otpErrorText = null;
      _resendSecondsLeft = 0;
    });
  }

  String? _resolvePhoneError(AppLocalizations l10n) {
    return switch (_phoneError) {
      null => null,
      PhoneValidationError.empty => l10n.phoneErrorEmpty,
      PhoneValidationError.invalidPrefix => l10n.phoneErrorInvalidPrefix,
      PhoneValidationError.tooShort => l10n.phoneErrorTooShort,
      PhoneValidationError.tooLong => l10n.phoneErrorTooLong,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isOtpStep) {
          _backToPhoneEntry();
        } else {
          context.go(AppRoutes.language);
        }
      },
      child: Scaffold(
        appBar: FasalAppBar.light(
          title: _isOtpStep ? l10n.otpTitle : l10n.loginTitle,
          onBack: _isOtpStep
              ? _backToPhoneEntry
              : () => context.go(AppRoutes.language),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: AnimatedSwitcher(
              duration: AppTokens.transitionMedium,
              child: Column(
                key: ValueKey(_isOtpStep ? 'otp_step' : 'phone_step'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DemoDataLabel(label: l10n.demoLoginNoSms),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  if (!_isOtpStep) ...[
                    Text(
                      l10n.loginTitle,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      l10n.loginSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    AppCard.elevated(
                      elevation: AppElevationLevel.medium,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.phoneNumberLabel,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.soilBrown,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: AppTokens.buttonMinHeight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTokens.spaceSm + 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(
                                      AppTokens.inputRadius,
                                    ),
                                    border: Border.all(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const _VectorPkBadge(),
                                      const SizedBox(width: AppTokens.spaceSm),
                                      Text(
                                        '+92',
                                        style:
                                            theme.textTheme.titleMedium?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppTokens.spaceSm),
                                Expanded(
                                  child: TextField(
                                    key: const ValueKey('phone_input_field'),
                                    controller: _phoneController,
                                    enabled: !_isSendingOtp,
                                    keyboardType: TextInputType.number,
                                    textDirection: TextDirection.ltr,
                                    maxLength: 11,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      prefixIcon: const Icon(
                                        Icons.phone_android_rounded,
                                      ),
                                      hintText: l10n.phoneNumberHint,
                                      counterText: '',
                                      errorText: _resolvePhoneError(l10n),
                                    ),
                                    onChanged: (_) {
                                      if (_phoneError != null) {
                                        setState(() => _phoneError = null);
                                      }
                                    },
                                    onSubmitted: (_) => _onSendOtp(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceLg),
                          PrimaryButton(
                            label: l10n.sendOtpLabel,
                            icon: Icons.sms_outlined,
                            isLoading: _isSendingOtp,
                            onPressed: _onSendOtp,
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Text(
                      l10n.otpTitle,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      l10n.otpSentTo(_normalizedPhone),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _isVerifyingOtp ? null : _backToPhoneEntry,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(l10n.changeNumberLabel),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    AppCard.elevated(
                      elevation: AppElevationLevel.medium,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OtpInputBoxes(
                            onCompleted: _onOtpCompleted,
                            onChanged: (_) {
                              setState(() {
                                if (_otpErrorText != null &&
                                    !_otpService.isLocked) {
                                  _otpErrorText = null;
                                }
                              });
                            },
                            hasError: _otpErrorText != null,
                            enabled: !_isVerifyingOtp && !_otpService.isLocked,
                            resetAndShakeCounter: _otpShakeCounter,
                          ),
                          if (_otpErrorText != null) ...[
                            const SizedBox(height: AppTokens.spaceMd),
                            StatusBanner(
                              tone: StatusBannerTone.warning,
                              message: _otpErrorText!,
                            ),
                          ],
                          if (_isVerifyingOtp) ...[
                            const SizedBox(height: AppTokens.spaceMd),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: AppTokens.spaceSm),
                                Text(l10n.otpVerifying),
                              ],
                            ),
                          ],
                          const SizedBox(height: AppTokens.spaceMd),
                          DemoDataLabel(label: l10n.otpDemoHint),
                          const SizedBox(height: AppTokens.spaceMd),
                          if (_resendSecondsLeft > 0 && !_otpService.isLocked)
                            Center(
                              child: Text(
                                l10n.otpResendCountdown(_resendSecondsLeft),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          else
                            SecondaryButton(
                              label: _otpService.isLocked
                                  ? l10n.sendOtpLabel
                                  : l10n.otpResendAction,
                              icon: Icons.refresh_rounded,
                              onPressed: _isSendingOtp || _isVerifyingOtp
                                  ? null
                                  : _onResendOtp,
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
      ),
    );
  }
}

/// Simple pure-Flutter vector "PK" country badge (no flag image asset).
class _VectorPkBadge extends StatelessWidget {
  const _VectorPkBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 12,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'PK',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
