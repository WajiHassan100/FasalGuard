// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'FasalGuard';

  @override
  String get appTagline => 'Your Smart AI Crop Advisor';

  @override
  String get langEnglish => 'English';

  @override
  String get langUrdu => 'اردو';

  @override
  String get langRomanUrdu => 'Roman Urdu';

  @override
  String get continueLabel => 'Continue';

  @override
  String get selectLanguageTitle => 'Choose Language';

  @override
  String get sharedWidgetsSection => 'UI Components';

  @override
  String get sampleCardTitle => 'Wheat Leaf Check';

  @override
  String get sampleCardSubtitle =>
      'Safe spray window ready for tomorrow morning';

  @override
  String get statusHealthy => 'Healthy';

  @override
  String get statusAttention => 'Attention';

  @override
  String get statusWarning => 'Warning';

  @override
  String get sponsoredPartner => 'Sponsored / Verified Partner';

  @override
  String get demoDataBadge => 'Demo Data (Not Live)';

  @override
  String get firebaseStatusLabel => 'System Status';

  @override
  String get firebaseConnectedSignedIn =>
      'Firebase: connected / anonymous user signed in';

  @override
  String get firebaseOffline => 'Firebase: unavailable or offline';

  @override
  String get foundationReadyMessage => 'Foundation check ready!';

  @override
  String get splashLoading => 'Preparing your farm advisor...';

  @override
  String get languageSubtitle =>
      'Choose the language you are most comfortable with';

  @override
  String get langEnglishHint => 'English interface';

  @override
  String get langUrduHint => 'Urdu script (Right-to-Left)';

  @override
  String get langRomanUrduHint => 'Urdu written in English letters';

  @override
  String get loginTitle => 'Phone Login';

  @override
  String get loginSubtitle =>
      'Enter your Pakistani mobile number to get started';

  @override
  String get demoLoginNoSms => 'Demo login: no SMS is sent';

  @override
  String get phoneNumberLabel => 'Mobile Number';

  @override
  String get phoneNumberHint => '3001234567';

  @override
  String get phoneErrorEmpty => 'Please enter your mobile number';

  @override
  String get phoneErrorInvalidPrefix => 'Number must start with 3 or 03';

  @override
  String get phoneErrorTooShort =>
      'Mobile number is too short (enter 10 digits)';

  @override
  String get phoneErrorTooLong => 'Mobile number is too long';

  @override
  String get sendOtpLabel => 'Send OTP';

  @override
  String get otpTitle => 'Enter 6-Digit Code';

  @override
  String otpSentTo(String phone) {
    return 'Code ready for $phone';
  }

  @override
  String get otpDemoHint => 'Demo mode: use code 123456';

  @override
  String otpWrongCode(int remaining) {
    return 'Wrong code. $remaining attempts left';
  }

  @override
  String get otpTooManyAttempts =>
      'Too many wrong attempts. Tap Send OTP again';

  @override
  String otpResendCountdown(int seconds) {
    return 'Resend OTP in ${seconds}s';
  }

  @override
  String get otpResendAction => 'Resend OTP';

  @override
  String get changeNumberLabel => 'Change number';

  @override
  String get otpVerifying => 'Verifying code...';
}
