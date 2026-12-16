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
}
