import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
    Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'FasalGuard'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Your Smart AI Crop Advisor'**
  String get appTagline;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @langUrdu.
  ///
  /// In en, this message translates to:
  /// **'اردو'**
  String get langUrdu;

  /// No description provided for @langRomanUrdu.
  ///
  /// In en, this message translates to:
  /// **'Roman Urdu'**
  String get langRomanUrdu;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @selectLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Language'**
  String get selectLanguageTitle;

  /// No description provided for @sharedWidgetsSection.
  ///
  /// In en, this message translates to:
  /// **'UI Components'**
  String get sharedWidgetsSection;

  /// No description provided for @sampleCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Wheat Leaf Check'**
  String get sampleCardTitle;

  /// No description provided for @sampleCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Safe spray window ready for tomorrow morning'**
  String get sampleCardSubtitle;

  /// No description provided for @statusHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get statusHealthy;

  /// No description provided for @statusAttention.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get statusAttention;

  /// No description provided for @statusWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get statusWarning;

  /// No description provided for @sponsoredPartner.
  ///
  /// In en, this message translates to:
  /// **'Sponsored / Verified Partner'**
  String get sponsoredPartner;

  /// No description provided for @demoDataBadge.
  ///
  /// In en, this message translates to:
  /// **'Demo Data (Not Live)'**
  String get demoDataBadge;

  /// No description provided for @firebaseStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'System Status'**
  String get firebaseStatusLabel;

  /// No description provided for @firebaseConnectedSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Firebase: connected / anonymous user signed in'**
  String get firebaseConnectedSignedIn;

  /// No description provided for @firebaseOffline.
  ///
  /// In en, this message translates to:
  /// **'Firebase: unavailable or offline'**
  String get firebaseOffline;

  /// No description provided for @foundationReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'Foundation check ready!'**
  String get foundationReadyMessage;

  /// No description provided for @splashLoading.
  ///
  /// In en, this message translates to:
  /// **'Preparing your farm advisor...'**
  String get splashLoading;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the language you are most comfortable with'**
  String get languageSubtitle;

  /// No description provided for @langEnglishHint.
  ///
  /// In en, this message translates to:
  /// **'English interface'**
  String get langEnglishHint;

  /// No description provided for @langUrduHint.
  ///
  /// In en, this message translates to:
  /// **'Urdu script (Right-to-Left)'**
  String get langUrduHint;

  /// No description provided for @langRomanUrduHint.
  ///
  /// In en, this message translates to:
  /// **'Urdu written in English letters'**
  String get langRomanUrduHint;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone Login'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your Pakistani mobile number to get started'**
  String get loginSubtitle;

  /// No description provided for @demoLoginNoSms.
  ///
  /// In en, this message translates to:
  /// **'Demo login: no SMS is sent'**
  String get demoLoginNoSms;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get phoneNumberLabel;

  /// No description provided for @phoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'3001234567'**
  String get phoneNumberHint;

  /// No description provided for @phoneErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your mobile number'**
  String get phoneErrorEmpty;

  /// No description provided for @phoneErrorInvalidPrefix.
  ///
  /// In en, this message translates to:
  /// **'Number must start with 3 or 03'**
  String get phoneErrorInvalidPrefix;

  /// No description provided for @phoneErrorTooShort.
  ///
  /// In en, this message translates to:
  /// **'Mobile number is too short (enter 10 digits)'**
  String get phoneErrorTooShort;

  /// No description provided for @phoneErrorTooLong.
  ///
  /// In en, this message translates to:
  /// **'Mobile number is too long'**
  String get phoneErrorTooLong;

  /// No description provided for @sendOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtpLabel;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-Digit Code'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Code ready for {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpDemoHint.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: use code 123456'**
  String get otpDemoHint;

  /// No description provided for @otpWrongCode.
  ///
  /// In en, this message translates to:
  /// **'Wrong code. {remaining} attempts left'**
  String otpWrongCode(int remaining);

  /// No description provided for @otpTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong attempts. Tap Send OTP again'**
  String get otpTooManyAttempts;

  /// No description provided for @otpResendCountdown.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP in {seconds}s'**
  String otpResendCountdown(int seconds);

  /// No description provided for @otpResendAction.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get otpResendAction;

  /// No description provided for @changeNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumberLabel;

  /// No description provided for @otpVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying code...'**
  String get otpVerifying;

  /// No description provided for @farmSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Farm Profile'**
  String get farmSetupTitle;

  /// No description provided for @farmSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about your farm for personalized advice'**
  String get farmSetupSubtitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Farmer Name'**
  String get fullNameLabel;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Muhammad Ali'**
  String get fullNameHint;

  /// No description provided for @fullNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a name between 2 and 60 characters'**
  String get fullNameError;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'City / District'**
  String get cityLabel;

  /// No description provided for @cityHint.
  ///
  /// In en, this message translates to:
  /// **'Select your city'**
  String get cityHint;

  /// No description provided for @landSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Land Size (Acres)'**
  String get landSizeLabel;

  /// No description provided for @landSizeError.
  ///
  /// In en, this message translates to:
  /// **'Enter land size from 0.5 to 500 acres'**
  String get landSizeError;

  /// No description provided for @cropsLabel.
  ///
  /// In en, this message translates to:
  /// **'Active Crops (Select at least 1)'**
  String get cropsLabel;

  /// No description provided for @cropWheat.
  ///
  /// In en, this message translates to:
  /// **'Wheat'**
  String get cropWheat;

  /// No description provided for @cropRice.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get cropRice;

  /// No description provided for @cropCotton.
  ///
  /// In en, this message translates to:
  /// **'Cotton'**
  String get cropCotton;

  /// No description provided for @cropSugarcane.
  ///
  /// In en, this message translates to:
  /// **'Sugarcane'**
  String get cropSugarcane;

  /// No description provided for @cropMaize.
  ///
  /// In en, this message translates to:
  /// **'Maize'**
  String get cropMaize;

  /// No description provided for @saveAndContinueLabel.
  ///
  /// In en, this message translates to:
  /// **'Save and Continue'**
  String get saveAndContinueLabel;

  /// No description provided for @farmerGreeting.
  ///
  /// In en, this message translates to:
  /// **'Assalam-o-Alaikum, {name} ({city})'**
  String farmerGreeting(String name, String city);

  /// No description provided for @resetOnboardingLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset onboarding'**
  String get resetOnboardingLabel;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navCropDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get navCropDoctor;

  /// No description provided for @navMandi.
  ///
  /// In en, this message translates to:
  /// **'Mandi'**
  String get navMandi;

  /// No description provided for @navStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get navStore;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @cropDoctorFullTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Doctor'**
  String get cropDoctorFullTitle;

  /// No description provided for @mandiRatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Mandi Rates'**
  String get mandiRatesTitle;

  /// No description provided for @agriStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Agri-Store'**
  String get agriStoreTitle;

  /// No description provided for @farmerProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get farmerProfileTitle;

  /// No description provided for @voiceAssistantLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice Assistant'**
  String get voiceAssistantLabel;

  /// No description provided for @voiceComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Voice assistant coming soon (Module 9)'**
  String get voiceComingSoon;

  /// No description provided for @comingInModule.
  ///
  /// In en, this message translates to:
  /// **'Coming in Module {module}'**
  String comingInModule(int module);

  /// No description provided for @greetingFirstName.
  ///
  /// In en, this message translates to:
  /// **'Assalam o Alaikum, {name}'**
  String greetingFirstName(String name);

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @fiveDayForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'5-Day Forecast'**
  String get fiveDayForecastTitle;

  /// No description provided for @weatherRainChanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get weatherRainChanceLabel;

  /// No description provided for @weatherWindLabel.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get weatherWindLabel;

  /// No description provided for @weatherHumidityLabel.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get weatherHumidityLabel;

  /// No description provided for @weatherLastUpdatedOffline.
  ///
  /// In en, this message translates to:
  /// **'Last updated {time} (offline)'**
  String weatherLastUpdatedOffline(String time);

  /// No description provided for @weatherUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather unavailable. Check your internet connection.'**
  String get weatherUnavailableTitle;

  /// No description provided for @weatherTimeoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather request timed out. Please try again.'**
  String get weatherTimeoutTitle;

  /// No description provided for @retryLabel.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryLabel;

  /// No description provided for @weatherClear.
  ///
  /// In en, this message translates to:
  /// **'Clear Sky'**
  String get weatherClear;

  /// No description provided for @weatherPartlyCloudy.
  ///
  /// In en, this message translates to:
  /// **'Partly Cloudy'**
  String get weatherPartlyCloudy;

  /// No description provided for @weatherCloudy.
  ///
  /// In en, this message translates to:
  /// **'Cloudy'**
  String get weatherCloudy;

  /// No description provided for @weatherFog.
  ///
  /// In en, this message translates to:
  /// **'Fog'**
  String get weatherFog;

  /// No description provided for @weatherDrizzle.
  ///
  /// In en, this message translates to:
  /// **'Drizzle'**
  String get weatherDrizzle;

  /// No description provided for @weatherRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get weatherRain;

  /// No description provided for @weatherHeavyRain.
  ///
  /// In en, this message translates to:
  /// **'Heavy Rain'**
  String get weatherHeavyRain;

  /// No description provided for @weatherThunderstorm.
  ///
  /// In en, this message translates to:
  /// **'Thunderstorm'**
  String get weatherThunderstorm;

  /// No description provided for @weatherSnow.
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get weatherSnow;

  /// No description provided for @weatherUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown Weather'**
  String get weatherUnknown;

  /// No description provided for @spraySafeMorning.
  ///
  /// In en, this message translates to:
  /// **'Safe to spray today (best time 6–10 AM)'**
  String get spraySafeMorning;

  /// No description provided for @spraySafeEvening.
  ///
  /// In en, this message translates to:
  /// **'Safe to spray today (best time 4–7 PM)'**
  String get spraySafeEvening;

  /// No description provided for @sprayCautionPrefix.
  ///
  /// In en, this message translates to:
  /// **'Be careful: {reasons}'**
  String sprayCautionPrefix(String reasons);

  /// No description provided for @sprayAvoidRain.
  ///
  /// In en, this message translates to:
  /// **'Rain expected {day}: avoid spraying'**
  String sprayAvoidRain(String day);

  /// No description provided for @sprayAvoidGeneral.
  ///
  /// In en, this message translates to:
  /// **'Avoid spraying today: {reasons}'**
  String sprayAvoidGeneral(String reasons);

  /// No description provided for @sprayReasonRain.
  ///
  /// In en, this message translates to:
  /// **'rain chance'**
  String get sprayReasonRain;

  /// No description provided for @sprayReasonWind.
  ///
  /// In en, this message translates to:
  /// **'wind'**
  String get sprayReasonWind;

  /// No description provided for @sprayReasonHeat.
  ///
  /// In en, this message translates to:
  /// **'heat'**
  String get sprayReasonHeat;

  /// No description provided for @sprayReasonNoData.
  ///
  /// In en, this message translates to:
  /// **'hourly forecast unavailable'**
  String get sprayReasonNoData;

  /// No description provided for @weekdayMonShort.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMonShort;

  /// No description provided for @weekdayTueShort.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTueShort;

  /// No description provided for @weekdayWedShort.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWedShort;

  /// No description provided for @weekdayThuShort.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThuShort;

  /// No description provided for @weekdayFriShort.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFriShort;

  /// No description provided for @weekdaySatShort.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySatShort;

  /// No description provided for @weekdaySunShort.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySunShort;

  /// No description provided for @weekdayMonFull.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMonFull;

  /// No description provided for @weekdayTueFull.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get weekdayTueFull;

  /// No description provided for @weekdayWedFull.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get weekdayWedFull;

  /// No description provided for @weekdayThuFull.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get weekdayThuFull;

  /// No description provided for @weekdayFriFull.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get weekdayFriFull;

  /// No description provided for @weekdaySatFull.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get weekdaySatFull;

  /// No description provided for @weekdaySunFull.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySunFull;

  /// No description provided for @myCropsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Crops'**
  String get myCropsTitle;

  /// No description provided for @noScansYet.
  ///
  /// In en, this message translates to:
  /// **'No scans yet'**
  String get noScansYet;

  /// No description provided for @agentAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent Alerts'**
  String get agentAlertsTitle;

  /// No description provided for @rainAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Rain expected {day} ({prob}%): avoid spraying that day'**
  String rainAlertBody(String day, int prob);

  /// No description provided for @noAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'No alerts right now. FasalGuard watches the weather for you.'**
  String get noAlertsBody;

  /// No description provided for @quickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActionsTitle;

  /// No description provided for @actionScanLeaf.
  ///
  /// In en, this message translates to:
  /// **'Scan Leaf'**
  String get actionScanLeaf;

  /// No description provided for @actionMandiRates.
  ///
  /// In en, this message translates to:
  /// **'Mandi Rates'**
  String get actionMandiRates;

  /// No description provided for @actionSpraySchedule.
  ///
  /// In en, this message translates to:
  /// **'Spray Schedule'**
  String get actionSpraySchedule;

  /// No description provided for @actionVoiceAssistant.
  ///
  /// In en, this message translates to:
  /// **'Voice Assistant'**
  String get actionVoiceAssistant;

  /// No description provided for @sprayScheduleComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Spray Schedule coming soon (Module 6)'**
  String get sprayScheduleComingSoon;

  /// No description provided for @pricePkr.
  ///
  /// In en, this message translates to:
  /// **'Rs. {amount}'**
  String pricePkr(String amount);

  /// No description provided for @storeDemoStrip.
  ///
  /// In en, this message translates to:
  /// **'Demo store: no real orders, nothing is charged or delivered'**
  String get storeDemoStrip;

  /// No description provided for @orderDemoTracking.
  ///
  /// In en, this message translates to:
  /// **'Demo tracking'**
  String get orderDemoTracking;

  /// No description provided for @storeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search inputs or active ingredients...'**
  String get storeSearchHint;

  /// No description provided for @storeCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get storeCategoryAll;

  /// No description provided for @storeCategoryPesticides.
  ///
  /// In en, this message translates to:
  /// **'Pesticides'**
  String get storeCategoryPesticides;

  /// No description provided for @storeCategoryFertilizers.
  ///
  /// In en, this message translates to:
  /// **'Fertilizers'**
  String get storeCategoryFertilizers;

  /// No description provided for @storeCategorySeeds.
  ///
  /// In en, this message translates to:
  /// **'Seeds'**
  String get storeCategorySeeds;

  /// No description provided for @storeForMyCrops.
  ///
  /// In en, this message translates to:
  /// **'For my crops'**
  String get storeForMyCrops;

  /// No description provided for @storeSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get storeSortLabel;

  /// No description provided for @storeSortRelevance.
  ///
  /// In en, this message translates to:
  /// **'Relevance'**
  String get storeSortRelevance;

  /// No description provided for @storeSortPriceLowHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: Low to High'**
  String get storeSortPriceLowHigh;

  /// No description provided for @storeSortPriceHighLow.
  ///
  /// In en, this message translates to:
  /// **'Price: High to Low'**
  String get storeSortPriceHighLow;

  /// No description provided for @storeSortRating.
  ///
  /// In en, this message translates to:
  /// **'Highest Rated'**
  String get storeSortRating;

  /// No description provided for @storeFeaturedPartners.
  ///
  /// In en, this message translates to:
  /// **'Featured partners'**
  String get storeFeaturedPartners;

  /// No description provided for @storeAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get storeAddButton;

  /// No description provided for @storeOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get storeOutOfStock;

  /// No description provided for @storeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No products found'**
  String get storeEmptyTitle;

  /// No description provided for @storeClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get storeClearFilters;

  /// No description provided for @storeLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load store catalog.'**
  String get storeLoadError;

  /// No description provided for @storeCartAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get storeCartAdded;

  /// No description provided for @storeMaxQtyReached.
  ///
  /// In en, this message translates to:
  /// **'Maximum 10 per item allowed'**
  String get storeMaxQtyReached;

  /// No description provided for @storeCartTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get storeCartTooltip;

  /// No description provided for @storeMyOrdersTooltip.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get storeMyOrdersTooltip;

  /// No description provided for @productActiveIngredient.
  ///
  /// In en, this message translates to:
  /// **'Active ingredient'**
  String get productActiveIngredient;

  /// No description provided for @productPackSize.
  ///
  /// In en, this message translates to:
  /// **'Pack size'**
  String get productPackSize;

  /// No description provided for @productBrandLabel.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get productBrandLabel;

  /// No description provided for @productDeliveryOneDay.
  ///
  /// In en, this message translates to:
  /// **'Estimated delivery: 1 day'**
  String get productDeliveryOneDay;

  /// No description provided for @productDeliveryDays.
  ///
  /// In en, this message translates to:
  /// **'Estimated delivery: {days} days'**
  String productDeliveryDays(int days);

  /// No description provided for @productGoodFor.
  ///
  /// In en, this message translates to:
  /// **'Good for'**
  String get productGoodFor;

  /// No description provided for @productSafetyWarning.
  ///
  /// In en, this message translates to:
  /// **'Read the label. Wear gloves and a mask. Keep away from children and water sources.'**
  String get productSafetyWarning;

  /// No description provided for @productAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get productAddToCart;

  /// No description provided for @productQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get productQuantityLabel;

  /// No description provided for @productLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load product details.'**
  String get productLoadError;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'My Cart'**
  String get cartTitle;

  /// No description provided for @myOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get myOrdersTitle;

  /// No description provided for @cartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get cartEmptyTitle;

  /// No description provided for @cartEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse seeds, fertilizers, and crop protection medicines.'**
  String get cartEmptySubtitle;

  /// No description provided for @cartBrowseStore.
  ///
  /// In en, this message translates to:
  /// **'Browse store'**
  String get cartBrowseStore;

  /// No description provided for @cartAddedByAgent.
  ///
  /// In en, this message translates to:
  /// **'Added by FasalGuard agent'**
  String get cartAddedByAgent;

  /// No description provided for @cartReviewBeforeOrdering.
  ///
  /// In en, this message translates to:
  /// **'Review before ordering'**
  String get cartReviewBeforeOrdering;

  /// No description provided for @cartNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'No longer available'**
  String get cartNoLongerAvailable;

  /// No description provided for @cartRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cartRemoveItem;

  /// No description provided for @cartItemRemoved.
  ///
  /// In en, this message translates to:
  /// **'Item removed from cart'**
  String get cartItemRemoved;

  /// No description provided for @cartUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get cartUndo;

  /// No description provided for @cartDeliveryDetails.
  ///
  /// In en, this message translates to:
  /// **'Delivery Details'**
  String get cartDeliveryDetails;

  /// No description provided for @cartCityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cartCityLabel;

  /// No description provided for @cartAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Delivery Address'**
  String get cartAddressLabel;

  /// No description provided for @cartAddressHint.
  ///
  /// In en, this message translates to:
  /// **'House, chak, village, or nearest landmark'**
  String get cartAddressHint;

  /// No description provided for @cartAddressError.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 5 characters for your delivery address'**
  String get cartAddressError;

  /// No description provided for @cartPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact Number'**
  String get cartPhoneLabel;

  /// No description provided for @cartPaymentMethodTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get cartPaymentMethodTitle;

  /// No description provided for @cartCashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cash on Delivery'**
  String get cartCashOnDelivery;

  /// No description provided for @cartCashOnDeliveryDesc.
  ///
  /// In en, this message translates to:
  /// **'Pay in cash when your parcel arrives'**
  String get cartCashOnDeliveryDesc;

  /// No description provided for @cartSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Price Summary'**
  String get cartSummaryTitle;

  /// No description provided for @cartSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get cartSubtotal;

  /// No description provided for @cartDeliveryFeeDemo.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee (demo)'**
  String get cartDeliveryFeeDemo;

  /// No description provided for @cartFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get cartFree;

  /// No description provided for @cartFreeDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} more for free delivery'**
  String cartFreeDeliveryHint(String amount);

  /// No description provided for @cartTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cartTotal;

  /// No description provided for @cartPlaceOrderCta.
  ///
  /// In en, this message translates to:
  /// **'Place Order (Cash on Delivery)'**
  String get cartPlaceOrderCta;

  /// No description provided for @cartInvalidRemoveUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Remove unavailable items to place order'**
  String get cartInvalidRemoveUnavailable;

  /// No description provided for @cartInvalidOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Remove out-of-stock items to place order'**
  String get cartInvalidOutOfStock;

  /// No description provided for @cartInvalidCity.
  ///
  /// In en, this message translates to:
  /// **'Complete your farm city first to place order'**
  String get cartInvalidCity;

  /// No description provided for @cartConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Demo Order'**
  String get cartConfirmTitle;

  /// No description provided for @cartConfirmPayLine.
  ///
  /// In en, this message translates to:
  /// **'Pay {total} in cash on delivery (demo)'**
  String cartConfirmPayLine(String total);

  /// No description provided for @cartConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm Order'**
  String get cartConfirmButton;

  /// No description provided for @cartCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cartCancelButton;

  /// No description provided for @orderPlacedHeader.
  ///
  /// In en, this message translates to:
  /// **'Order placed'**
  String get orderPlacedHeader;

  /// No description provided for @orderIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Order ID'**
  String get orderIdLabel;

  /// No description provided for @orderStatusPlaced.
  ///
  /// In en, this message translates to:
  /// **'Placed'**
  String get orderStatusPlaced;

  /// No description provided for @orderStatusPacked.
  ///
  /// In en, this message translates to:
  /// **'Packed'**
  String get orderStatusPacked;

  /// No description provided for @orderStatusOutForDelivery.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get orderStatusOutForDelivery;

  /// No description provided for @orderStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderStatusDelivered;

  /// No description provided for @orderSkipNextStepDemo.
  ///
  /// In en, this message translates to:
  /// **'Skip to next step (demo)'**
  String get orderSkipNextStepDemo;

  /// No description provided for @orderItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Items'**
  String get orderItemsTitle;

  /// No description provided for @orderEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get orderEmptyTitle;

  /// No description provided for @orderEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your Cash-on-Delivery demo orders will appear here.'**
  String get orderEmptySubtitle;

  /// No description provided for @orderSingleItemCount.
  ///
  /// In en, this message translates to:
  /// **'1 item'**
  String get orderSingleItemCount;

  /// No description provided for @orderMultipleItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String orderMultipleItemsCount(int count);

  /// No description provided for @orderNotFound.
  ///
  /// In en, this message translates to:
  /// **'Order not found'**
  String get orderNotFound;

  /// No description provided for @orderSimulatedStepTag.
  ///
  /// In en, this message translates to:
  /// **'Simulated step (demo)'**
  String get orderSimulatedStepTag;

  /// No description provided for @orderViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all orders'**
  String get orderViewAll;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'ur':
      {
        switch (locale.scriptCode) {
          case 'Latn':
            return AppLocalizationsUrLatn();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
