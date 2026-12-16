// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appName => 'فصل گارڈ';

  @override
  String get appTagline => 'آپ کی فصل کا ذہین اے آئی مشیر';

  @override
  String get langEnglish => 'English';

  @override
  String get langUrdu => 'اردو';

  @override
  String get langRomanUrdu => 'Roman Urdu';

  @override
  String get continueLabel => 'آگے بڑھیں';

  @override
  String get selectLanguageTitle => 'زبان منتخب کریں';

  @override
  String get sharedWidgetsSection => 'یو آئی اجزاء';

  @override
  String get sampleCardTitle => 'گندم کے پتے کا معائنہ';

  @override
  String get sampleCardSubtitle => 'کل صبح اسپرے کے لیے محفوظ وقت موجود ہے';

  @override
  String get statusHealthy => 'صحت مند';

  @override
  String get statusAttention => 'توجہ درکار';

  @override
  String get statusWarning => 'انتباہ';

  @override
  String get sponsoredPartner => 'تصدیق شدہ اسپانسر پارٹنر';

  @override
  String get demoDataBadge => 'ڈیمو ڈیٹا (لائیو نہیں)';

  @override
  String get firebaseStatusLabel => 'سسٹم کی صورتحال';

  @override
  String get firebaseConnectedSignedIn =>
      'فائر بیس: منسلک / گمنام صارف لاگ ان ہے';

  @override
  String get firebaseOffline => 'فائر بیس: دستیاب نہیں یا آف لائن';

  @override
  String get foundationReadyMessage => 'بنیادی جانچ مکمل ہے!';

  @override
  String get splashLoading => 'آپ کا زرعی مشیر تیار ہو رہا ہے...';

  @override
  String get languageSubtitle =>
      'وہ زبان منتخب کریں جو آپ آسانی سے پڑھ اور سمجھ سکیں';

  @override
  String get langEnglishHint => 'انگریزی زبان';

  @override
  String get langUrduHint => 'آسان اردو تحریر';

  @override
  String get langRomanUrduHint => 'رومن حروف میں اردو';
}

/// The translations for Urdu, using the Latin script (`ur_Latn`).
class AppLocalizationsUrLatn extends AppLocalizationsUr {
  AppLocalizationsUrLatn() : super('ur_Latn');

  @override
  String get appName => 'FasalGuard';

  @override
  String get appTagline => 'Aap ki fasal ka zaheen AI mashwara';

  @override
  String get langEnglish => 'English';

  @override
  String get langUrdu => 'اردو';

  @override
  String get langRomanUrdu => 'Roman Urdu';

  @override
  String get continueLabel => 'Aagay Barhein';

  @override
  String get selectLanguageTitle => 'Zuban Chunein';

  @override
  String get sharedWidgetsSection => 'UI Components';

  @override
  String get sampleCardTitle => 'Gandum ke Pattay ka Muaina';

  @override
  String get sampleCardSubtitle =>
      'Kal subah spray ke liye mehfooz waqt mojood hai';

  @override
  String get statusHealthy => 'Sehatmand';

  @override
  String get statusAttention => 'Tawajjoh Zaroori';

  @override
  String get statusWarning => 'Khatra / Alert';

  @override
  String get sponsoredPartner => 'Sponsored / Verified Partner';

  @override
  String get demoDataBadge => 'Demo Data (Live Nahi)';

  @override
  String get firebaseStatusLabel => 'System Status';

  @override
  String get firebaseConnectedSignedIn =>
      'Firebase: connected / anonymous user signed in';

  @override
  String get firebaseOffline => 'Firebase: offline ya connected nahi';

  @override
  String get foundationReadyMessage => 'Foundation check tayyar hai!';

  @override
  String get splashLoading => 'Aap ka zarai mashwara tayyar ho raha hai...';

  @override
  String get languageSubtitle =>
      'Woh zuban chunein jo aap aasani se parh aur samajh sakein';

  @override
  String get langEnglishHint => 'English zuban';

  @override
  String get langUrduHint => 'Asli Urdu likhai';

  @override
  String get langRomanUrduHint => 'English huroof mein aasan Urdu';
}
