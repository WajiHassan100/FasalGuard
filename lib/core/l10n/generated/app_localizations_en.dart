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

  @override
  String get farmSetupTitle => 'Farm Profile';

  @override
  String get farmSetupSubtitle =>
      'Tell us about your farm for personalized advice';

  @override
  String get fullNameLabel => 'Farmer Name';

  @override
  String get fullNameHint => 'e.g. Muhammad Ali';

  @override
  String get fullNameError => 'Enter a name between 2 and 60 characters';

  @override
  String get cityLabel => 'City / District';

  @override
  String get cityHint => 'Select your city';

  @override
  String get landSizeLabel => 'Land Size (Acres)';

  @override
  String get landSizeError => 'Enter land size from 0.5 to 500 acres';

  @override
  String get cropsLabel => 'Active Crops (Select at least 1)';

  @override
  String get cropWheat => 'Wheat';

  @override
  String get cropRice => 'Rice';

  @override
  String get cropCotton => 'Cotton';

  @override
  String get cropSugarcane => 'Sugarcane';

  @override
  String get cropMaize => 'Maize';

  @override
  String get saveAndContinueLabel => 'Save and Continue';

  @override
  String farmerGreeting(String name, String city) {
    return 'Assalam-o-Alaikum, $name ($city)';
  }

  @override
  String get resetOnboardingLabel => 'Reset onboarding';

  @override
  String get navHome => 'Home';

  @override
  String get navCropDoctor => 'Doctor';

  @override
  String get navMandi => 'Mandi';

  @override
  String get navStore => 'Store';

  @override
  String get navProfile => 'Profile';

  @override
  String get cropDoctorFullTitle => 'Crop Doctor';

  @override
  String get mandiRatesTitle => 'Mandi Rates';

  @override
  String get agriStoreTitle => 'Agri-Store';

  @override
  String get farmerProfileTitle => 'My Profile';

  @override
  String get voiceAssistantLabel => 'Voice Assistant';

  @override
  String get voiceComingSoon => 'Voice assistant coming soon (Module 9)';

  @override
  String comingInModule(int module) {
    return 'Coming in Module $module';
  }

  @override
  String greetingFirstName(String name) {
    return 'Assalam o Alaikum, $name';
  }

  @override
  String get todayLabel => 'Today';

  @override
  String get fiveDayForecastTitle => '5-Day Forecast';

  @override
  String get weatherRainChanceLabel => 'Rain';

  @override
  String get weatherWindLabel => 'Wind';

  @override
  String get weatherHumidityLabel => 'Humidity';

  @override
  String weatherLastUpdatedOffline(String time) {
    return 'Last updated $time (offline)';
  }

  @override
  String get weatherUnavailableTitle =>
      'Weather unavailable. Check your internet connection.';

  @override
  String get weatherTimeoutTitle =>
      'Weather request timed out. Please try again.';

  @override
  String get retryLabel => 'Retry';

  @override
  String get weatherClear => 'Clear Sky';

  @override
  String get weatherPartlyCloudy => 'Partly Cloudy';

  @override
  String get weatherCloudy => 'Cloudy';

  @override
  String get weatherFog => 'Fog';

  @override
  String get weatherDrizzle => 'Drizzle';

  @override
  String get weatherRain => 'Rain';

  @override
  String get weatherHeavyRain => 'Heavy Rain';

  @override
  String get weatherThunderstorm => 'Thunderstorm';

  @override
  String get weatherSnow => 'Snow';

  @override
  String get weatherUnknown => 'Unknown Weather';

  @override
  String get spraySafeMorning => 'Safe to spray today (best time 6–10 AM)';

  @override
  String get spraySafeEvening => 'Safe to spray today (best time 4–7 PM)';

  @override
  String sprayCautionPrefix(String reasons) {
    return 'Be careful: $reasons';
  }

  @override
  String sprayAvoidRain(String day) {
    return 'Rain expected $day: avoid spraying';
  }

  @override
  String sprayAvoidGeneral(String reasons) {
    return 'Avoid spraying today: $reasons';
  }

  @override
  String get sprayReasonRain => 'rain chance';

  @override
  String get sprayReasonWind => 'wind';

  @override
  String get sprayReasonHeat => 'heat';

  @override
  String get sprayReasonNoData => 'hourly forecast unavailable';

  @override
  String get weekdayMonShort => 'Mon';

  @override
  String get weekdayTueShort => 'Tue';

  @override
  String get weekdayWedShort => 'Wed';

  @override
  String get weekdayThuShort => 'Thu';

  @override
  String get weekdayFriShort => 'Fri';

  @override
  String get weekdaySatShort => 'Sat';

  @override
  String get weekdaySunShort => 'Sun';

  @override
  String get weekdayMonFull => 'Monday';

  @override
  String get weekdayTueFull => 'Tuesday';

  @override
  String get weekdayWedFull => 'Wednesday';

  @override
  String get weekdayThuFull => 'Thursday';

  @override
  String get weekdayFriFull => 'Friday';

  @override
  String get weekdaySatFull => 'Saturday';

  @override
  String get weekdaySunFull => 'Sunday';

  @override
  String get myCropsTitle => 'My Crops';

  @override
  String get noScansYet => 'No scans yet';

  @override
  String get agentAlertsTitle => 'Agent Alerts';

  @override
  String rainAlertBody(String day, int prob) {
    return 'Rain expected $day ($prob%): avoid spraying that day';
  }

  @override
  String get noAlertsBody =>
      'No alerts right now. FasalGuard watches the weather for you.';

  @override
  String get quickActionsTitle => 'Quick Actions';

  @override
  String get actionScanLeaf => 'Scan Leaf';

  @override
  String get actionMandiRates => 'Mandi Rates';

  @override
  String get actionSpraySchedule => 'Spray Schedule';

  @override
  String get actionVoiceAssistant => 'Voice Assistant';

  @override
  String get sprayScheduleComingSoon => 'Spray Schedule coming soon (Module 6)';
}
