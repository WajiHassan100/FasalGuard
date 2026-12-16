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

  @override
  String get loginTitle => 'فون نمبر سے لاگ ان';

  @override
  String get loginSubtitle =>
      'شروع کرنے کے لیے اپنا پاکستانی موبائل نمبر درج کریں';

  @override
  String get demoLoginNoSms => 'ڈیمو لاگ ان: کوئی ایس ایم ایس نہیں بھیجا جاتا';

  @override
  String get phoneNumberLabel => 'موبائل نمبر';

  @override
  String get phoneNumberHint => '3001234567';

  @override
  String get phoneErrorEmpty => 'براہ کرم اپنا موبائل نمبر درج کریں';

  @override
  String get phoneErrorInvalidPrefix =>
      'موبائل نمبر 3 یا 03 سے شروع ہونا چاہیے';

  @override
  String get phoneErrorTooShort => 'موبائل نمبر نامکمل ہے (10 ہندسے درج کریں)';

  @override
  String get phoneErrorTooLong => 'موبائل نمبر بہت لمبا ہے';

  @override
  String get sendOtpLabel => 'او ٹی پی بھیجیں';

  @override
  String get otpTitle => '6 ہندسوں کا کوڈ درج کریں';

  @override
  String otpSentTo(String phone) {
    return '$phone کے لیے کوڈ تیار ہے';
  }

  @override
  String get otpDemoHint => 'ڈیمو موڈ: کوڈ 123456 استعمال کریں';

  @override
  String otpWrongCode(int remaining) {
    return 'غلط کوڈ۔ $remaining کوششیں باقی ہیں';
  }

  @override
  String get otpTooManyAttempts =>
      'بہت زیادہ غلط کوششیں ہو گئیں۔ دوبارہ او ٹی پی بھیجیں';

  @override
  String otpResendCountdown(int seconds) {
    return '$seconds سیکنڈ میں دوبارہ بھیجیں';
  }

  @override
  String get otpResendAction => 'دوبارہ او ٹی پی بھیجیں';

  @override
  String get changeNumberLabel => 'نمبر تبدیل کریں';

  @override
  String get otpVerifying => 'کوڈ کی تصدیق ہو رہی ہے...';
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

  @override
  String get loginTitle => 'Phone Number se Login';

  @override
  String get loginSubtitle =>
      'Shuru karne ke liye apna Pakistani mobile number likhein';

  @override
  String get demoLoginNoSms => 'Demo login: koi SMS nahi bheja jata';

  @override
  String get phoneNumberLabel => 'Mobile Number';

  @override
  String get phoneNumberHint => '3001234567';

  @override
  String get phoneErrorEmpty => 'Meherbani apna mobile number likhein';

  @override
  String get phoneErrorInvalidPrefix => 'Number 3 ya 03 se shuru hona chahiye';

  @override
  String get phoneErrorTooShort =>
      'Mobile number chhota hai (10 hindse likhein)';

  @override
  String get phoneErrorTooLong => 'Mobile number zyada lamba hai';

  @override
  String get sendOtpLabel => 'OTP Bhejein';

  @override
  String get otpTitle => '6 Hindson ka Code Likhein';

  @override
  String otpSentTo(String phone) {
    return '$phone ke liye code tayyar hai';
  }

  @override
  String get otpDemoHint => 'Demo mode: code 123456 likhein';

  @override
  String otpWrongCode(int remaining) {
    return 'Ghalat code. $remaining koshishein baqi hain';
  }

  @override
  String get otpTooManyAttempts =>
      'Zyada ghalat koshishein ho gayin. Dobara OTP bhejein';

  @override
  String otpResendCountdown(int seconds) {
    return '$seconds second mein dobara bhejein';
  }

  @override
  String get otpResendAction => 'Dobara OTP Bhejein';

  @override
  String get changeNumberLabel => 'Number Tabdeel Karein';

  @override
  String get otpVerifying => 'Code check ho raha hai...';
}
