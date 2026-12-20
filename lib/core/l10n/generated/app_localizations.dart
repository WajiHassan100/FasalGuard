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
  /// **'Market Reference'**
  String get demoDataBadge;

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
  /// **'Sign In to FasalGuard'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google to keep your farm profile, scans, spray plan, and alerts backed up.'**
  String get loginSubtitle;

  /// No description provided for @loginBenefitBackup.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup across phones and reinstalls'**
  String get loginBenefitBackup;

  /// No description provided for @loginBenefitRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore your existing account in one tap'**
  String get loginBenefitRestore;

  /// No description provided for @loginPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your email stays private and is never shown publicly.'**
  String get loginPrivacyNote;

  /// No description provided for @loginContinueGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get loginContinueGuest;

  /// No description provided for @loginGuestHint.
  ///
  /// In en, this message translates to:
  /// **'Guest data stays only on this phone until you link Google in Profile.'**
  String get loginGuestHint;

  /// No description provided for @phoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'3001234567'**
  String get phoneNumberHint;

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

  /// No description provided for @cartPhoneOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Optional for delivery updates'**
  String get cartPhoneOptionalHint;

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

  /// No description provided for @pricePkr.
  ///
  /// In en, this message translates to:
  /// **'Rs. {amount}'**
  String pricePkr(String amount);

  /// No description provided for @storeDemoStrip.
  ///
  /// In en, this message translates to:
  /// **'Cash-on-Delivery Agri-Store'**
  String get storeDemoStrip;

  /// No description provided for @orderDemoTracking.
  ///
  /// In en, this message translates to:
  /// **'Order Status Tracker'**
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
  /// **'Delivery fee'**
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
  /// **'Confirm Order'**
  String get cartConfirmTitle;

  /// No description provided for @cartConfirmPayLine.
  ///
  /// In en, this message translates to:
  /// **'Pay {total} in cash on delivery'**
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
  /// **'Advance next step'**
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
  /// **'Your Cash-on-Delivery orders will appear here.'**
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
  /// **'Tracking preview step'**
  String get orderSimulatedStepTag;

  /// No description provided for @orderViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all orders'**
  String get orderViewAll;

  /// No description provided for @mandiRatePerMann.
  ///
  /// In en, this message translates to:
  /// **'Rs. {amount} / mann'**
  String mandiRatePerMann(String amount);

  /// No description provided for @mandiPerMannUnit.
  ///
  /// In en, this message translates to:
  /// **'per 40 kg (mann)'**
  String get mandiPerMannUnit;

  /// No description provided for @mandiUpdatedToday.
  ///
  /// In en, this message translates to:
  /// **'Updated today'**
  String get mandiUpdatedToday;

  /// No description provided for @mandiCropLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get mandiCropLabel;

  /// No description provided for @mandiChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Price Trend'**
  String get mandiChartTitle;

  /// No description provided for @mandiSevenDays.
  ///
  /// In en, this message translates to:
  /// **'7 Days'**
  String get mandiSevenDays;

  /// No description provided for @mandiThirtyDays.
  ///
  /// In en, this message translates to:
  /// **'30 Days'**
  String get mandiThirtyDays;

  /// No description provided for @mandiChartMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get mandiChartMin;

  /// No description provided for @mandiChartMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get mandiChartMax;

  /// No description provided for @mandiChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No price history available'**
  String get mandiChartEmpty;

  /// No description provided for @mandiNearestMandisTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearest Mandis'**
  String get mandiNearestMandisTitle;

  /// No description provided for @mandiAllCropsInCityTitle.
  ///
  /// In en, this message translates to:
  /// **'All crops in {city}'**
  String mandiAllCropsInCityTitle(String city);

  /// No description provided for @mandiDistanceZero.
  ///
  /// In en, this message translates to:
  /// **'Your city'**
  String get mandiDistanceZero;

  /// No description provided for @mandiDistanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String mandiDistanceKm(String km);

  /// No description provided for @mandiOpenAdvisorCta.
  ///
  /// In en, this message translates to:
  /// **'Set Target Price / Sell Advisor'**
  String get mandiOpenAdvisorCta;

  /// No description provided for @mandiLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load mandi rates.'**
  String get mandiLoadError;

  /// No description provided for @mandiEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No mandi rates available'**
  String get mandiEmptyTitle;

  /// No description provided for @mandiSimulatedBadge.
  ///
  /// In en, this message translates to:
  /// **'Simulated event'**
  String get mandiSimulatedBadge;

  /// No description provided for @sellAdvisorTitle.
  ///
  /// In en, this message translates to:
  /// **'Sell-Time Advisor'**
  String get sellAdvisorTitle;

  /// No description provided for @sellTargetPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Price (PKR / mann)'**
  String get sellTargetPriceLabel;

  /// No description provided for @sellTargetDecreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Decrease target by 50'**
  String get sellTargetDecreaseTooltip;

  /// No description provided for @sellTargetIncreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Increase target by 50'**
  String get sellTargetIncreaseTooltip;

  /// No description provided for @sellCurrentPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Price'**
  String get sellCurrentPriceLabel;

  /// No description provided for @sellProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Current vs Target'**
  String get sellProgressLabel;

  /// No description provided for @sellGapBelow.
  ///
  /// In en, this message translates to:
  /// **'{amount} below target ({pct}%)'**
  String sellGapBelow(String amount, String pct);

  /// No description provided for @sellGapMetOrAbove.
  ///
  /// In en, this message translates to:
  /// **'Target reached (+{amount})'**
  String sellGapMetOrAbove(String amount);

  /// No description provided for @sellDecisionSellNow.
  ///
  /// In en, this message translates to:
  /// **'SELL NOW'**
  String get sellDecisionSellNow;

  /// No description provided for @sellDecisionHold.
  ///
  /// In en, this message translates to:
  /// **'HOLD'**
  String get sellDecisionHold;

  /// No description provided for @sellDecisionNoConclusion.
  ///
  /// In en, this message translates to:
  /// **'NO CONCLUSION'**
  String get sellDecisionNoConclusion;

  /// No description provided for @sellReasonInsufficientData.
  ///
  /// In en, this message translates to:
  /// **'Not enough recent price history (need at least 5 recorded days in the last 14 days).'**
  String get sellReasonInsufficientData;

  /// No description provided for @sellReasonStaleData.
  ///
  /// In en, this message translates to:
  /// **'Latest recorded price is more than 3 days old — wait for a fresh mandi update before deciding.'**
  String get sellReasonStaleData;

  /// No description provided for @sellReasonInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid positive target price and check market data.'**
  String get sellReasonInvalidInput;

  /// No description provided for @sellReasonTargetReached.
  ///
  /// In en, this message translates to:
  /// **'Today\'s mandi rate has reached or passed your target price.'**
  String get sellReasonTargetReached;

  /// No description provided for @sellReasonNearTargetAndFalling.
  ///
  /// In en, this message translates to:
  /// **'Price is very close to your target (97%+) and trending down — selling now locks in value.'**
  String get sellReasonNearTargetAndFalling;

  /// No description provided for @sellReasonBelowTarget.
  ///
  /// In en, this message translates to:
  /// **'Current mandi price is still {amount} below your target.'**
  String sellReasonBelowTarget(String amount);

  /// No description provided for @sellReasonApproachingTarget.
  ///
  /// In en, this message translates to:
  /// **'Price is within 5% of your target and moving upward.'**
  String get sellReasonApproachingTarget;

  /// No description provided for @sellReasonTrendRising.
  ///
  /// In en, this message translates to:
  /// **'7-day price trend is rising ({slope}% / day).'**
  String sellReasonTrendRising(String slope);

  /// No description provided for @sellReasonTrendFlat.
  ///
  /// In en, this message translates to:
  /// **'7-day price trend is steady ({slope}% / day).'**
  String sellReasonTrendFlat(String slope);

  /// No description provided for @sellReasonTrendFalling.
  ///
  /// In en, this message translates to:
  /// **'7-day price trend is falling ({slope}% / day).'**
  String sellReasonTrendFalling(String slope);

  /// No description provided for @sellNearestMandiLine.
  ///
  /// In en, this message translates to:
  /// **'Nearest mandi: {market} ({distance})'**
  String sellNearestMandiLine(String market, String distance);

  /// No description provided for @sellBetterPriceNearby.
  ///
  /// In en, this message translates to:
  /// **'Better price in {market} (+{delta}, {distance})'**
  String sellBetterPriceNearby(String market, String delta, String distance);

  /// No description provided for @sellSaveAlertCta.
  ///
  /// In en, this message translates to:
  /// **'Save Price Alert'**
  String get sellSaveAlertCta;

  /// No description provided for @sellAlertSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved for {crop} in {city}'**
  String sellAlertSavedSnack(String crop, String city);

  /// No description provided for @sellAlertErrorPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive whole number target price'**
  String get sellAlertErrorPositive;

  /// No description provided for @sellAlertErrorOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Target must be between {min} and {max} (50%–200% of current price)'**
  String sellAlertErrorOutOfRange(String min, String max);

  /// No description provided for @sellAlertErrorMaxActive.
  ///
  /// In en, this message translates to:
  /// **'Maximum 10 active alerts allowed. Cancel or delete one first.'**
  String get sellAlertErrorMaxActive;

  /// No description provided for @sellMyAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Alerts'**
  String get sellMyAlertsTitle;

  /// No description provided for @sellNoAlertsYet.
  ///
  /// In en, this message translates to:
  /// **'No price alerts saved yet'**
  String get sellNoAlertsYet;

  /// No description provided for @sellAlertStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get sellAlertStatusActive;

  /// No description provided for @sellAlertStatusTriggered.
  ///
  /// In en, this message translates to:
  /// **'Triggered'**
  String get sellAlertStatusTriggered;

  /// No description provided for @sellAlertStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get sellAlertStatusCancelled;

  /// No description provided for @sellAlertTriggeredDetail.
  ///
  /// In en, this message translates to:
  /// **'Hit {price} at {time}'**
  String sellAlertTriggeredDetail(String price, String time);

  /// No description provided for @sellAlertCancelTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cancel alert'**
  String get sellAlertCancelTooltip;

  /// No description provided for @sellAlertDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete alert'**
  String get sellAlertDeleteTooltip;

  /// No description provided for @sellSimulatePriceHitCta.
  ///
  /// In en, this message translates to:
  /// **'Simulate Price Hit'**
  String get sellSimulatePriceHitCta;

  /// No description provided for @sellResetSimulationCta.
  ///
  /// In en, this message translates to:
  /// **'Reset Simulation'**
  String get sellResetSimulationCta;

  /// No description provided for @homeTriggeredPriceAlert.
  ///
  /// In en, this message translates to:
  /// **'{crop} reached {price} in {city}: Sell now?'**
  String homeTriggeredPriceAlert(String crop, String price, String city);

  /// No description provided for @homeAlertViewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get homeAlertViewAction;

  /// No description provided for @schedulerTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray Scheduler'**
  String get schedulerTitle;

  /// No description provided for @schedulerLiveWeatherCity.
  ///
  /// In en, this message translates to:
  /// **'Live weather for {city}'**
  String schedulerLiveWeatherCity(String city);

  /// No description provided for @schedulerSimulatedTag.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get schedulerSimulatedTag;

  /// No description provided for @schedulerDosageDemoDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Dosage guidance: confirm with an agri expert'**
  String get schedulerDosageDemoDisclaimer;

  /// No description provided for @schedulerWindowMorning.
  ///
  /// In en, this message translates to:
  /// **'6:00–10:00 AM'**
  String get schedulerWindowMorning;

  /// No description provided for @schedulerWindowEvening.
  ///
  /// In en, this message translates to:
  /// **'4:00–7:00 PM'**
  String get schedulerWindowEvening;

  /// No description provided for @schedulerDayGoodBanner.
  ///
  /// In en, this message translates to:
  /// **'Good day to spray, best time {window}'**
  String schedulerDayGoodBanner(String window);

  /// No description provided for @schedulerDayCautionBanner.
  ///
  /// In en, this message translates to:
  /// **'Caution ({reasons}), preferred window {window}'**
  String schedulerDayCautionBanner(String reasons, String window);

  /// No description provided for @schedulerDayAvoidBanner.
  ///
  /// In en, this message translates to:
  /// **'Avoid spraying ({reasons})'**
  String schedulerDayAvoidBanner(String reasons);

  /// No description provided for @schedulerDayTasksCount.
  ///
  /// In en, this message translates to:
  /// **'{count} planned spray(s) on this day'**
  String schedulerDayTasksCount(int count);

  /// No description provided for @schedulerPlannedSpraysTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned Sprays'**
  String get schedulerPlannedSpraysTitle;

  /// No description provided for @schedulerEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sprays planned yet'**
  String get schedulerEmptyTitle;

  /// No description provided for @schedulerEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your crop spray around safe weather windows.'**
  String get schedulerEmptySubtitle;

  /// No description provided for @schedulerPlanFirstCta.
  ///
  /// In en, this message translates to:
  /// **'Plan your first spray'**
  String get schedulerPlanFirstCta;

  /// No description provided for @schedulerAddSprayCta.
  ///
  /// In en, this message translates to:
  /// **'Add Spray'**
  String get schedulerAddSprayCta;

  /// No description provided for @schedulerManagementReminder.
  ///
  /// In en, this message translates to:
  /// **'Management reminder (no chemical spray)'**
  String get schedulerManagementReminder;

  /// No description provided for @schedulerStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get schedulerStatusScheduled;

  /// No description provided for @schedulerStatusRescheduled.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled'**
  String get schedulerStatusRescheduled;

  /// No description provided for @schedulerStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get schedulerStatusCompleted;

  /// No description provided for @schedulerStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get schedulerStatusCancelled;

  /// No description provided for @schedulerStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get schedulerStatusOverdue;

  /// No description provided for @schedulerStatusNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get schedulerStatusNeedsAttention;

  /// No description provided for @schedulerFarmTotalDosage.
  ///
  /// In en, this message translates to:
  /// **'{medicine} {unit} medicine + {water} L water for {acres} acres'**
  String schedulerFarmTotalDosage(
    String medicine,
    String unit,
    String water,
    String acres,
  );

  /// No description provided for @schedulerFarmMedicineOnlyTotal.
  ///
  /// In en, this message translates to:
  /// **'{medicine} {unit} medicine for {acres} acres'**
  String schedulerFarmMedicineOnlyTotal(
    String medicine,
    String unit,
    String acres,
  );

  /// No description provided for @schedulerPerAcreDosage.
  ///
  /// In en, this message translates to:
  /// **'{amount} {unit}/acre'**
  String schedulerPerAcreDosage(String amount, String unit);

  /// No description provided for @schedulerIntervalDays.
  ///
  /// In en, this message translates to:
  /// **'Every {days} days'**
  String schedulerIntervalDays(int days);

  /// No description provided for @schedulerReasonMovedBanner.
  ///
  /// In en, this message translates to:
  /// **'{reason} on {oldDate}. Rescheduled to {newDate}.'**
  String schedulerReasonMovedBanner(
    String reason,
    String oldDate,
    String newDate,
  );

  /// No description provided for @schedulerNewScheduleStrip.
  ///
  /// In en, this message translates to:
  /// **'New schedule: {date} • {window}'**
  String schedulerNewScheduleStrip(String date, String window);

  /// No description provided for @schedulerRescheduleReasonRain.
  ///
  /// In en, this message translates to:
  /// **'Rain expected'**
  String get schedulerRescheduleReasonRain;

  /// No description provided for @schedulerRescheduleReasonWind.
  ///
  /// In en, this message translates to:
  /// **'Strong wind'**
  String get schedulerRescheduleReasonWind;

  /// No description provided for @schedulerRescheduleReasonHeat.
  ///
  /// In en, this message translates to:
  /// **'High heat'**
  String get schedulerRescheduleReasonHeat;

  /// No description provided for @schedulerRescheduleReasonNoData.
  ///
  /// In en, this message translates to:
  /// **'Weather unavailable'**
  String get schedulerRescheduleReasonNoData;

  /// No description provided for @schedulerRescheduleReasonManual.
  ///
  /// In en, this message translates to:
  /// **'Manually moved'**
  String get schedulerRescheduleReasonManual;

  /// No description provided for @schedulerNeedsAttentionNoSafeDay.
  ///
  /// In en, this message translates to:
  /// **'No safe spray day in the next 7 days. Check again later.'**
  String get schedulerNeedsAttentionNoSafeDay;

  /// No description provided for @schedulerNeedsAttentionMaxMoves.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled 3 times due to bad weather. Review and pick a day manually.'**
  String get schedulerNeedsAttentionMaxMoves;

  /// No description provided for @schedulerCheckAgainCta.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get schedulerCheckAgainCta;

  /// No description provided for @schedulerActionDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get schedulerActionDone;

  /// No description provided for @schedulerActionReschedule.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get schedulerActionReschedule;

  /// No description provided for @schedulerActionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get schedulerActionCancel;

  /// No description provided for @schedulerActionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get schedulerActionDelete;

  /// No description provided for @schedulerTaskRemovedSnack.
  ///
  /// In en, this message translates to:
  /// **'Spray task removed'**
  String get schedulerTaskRemovedSnack;

  /// No description provided for @schedulerTaskCancelledSnack.
  ///
  /// In en, this message translates to:
  /// **'Spray task cancelled'**
  String get schedulerTaskCancelledSnack;

  /// No description provided for @schedulerAddSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan New Spray'**
  String get schedulerAddSheetTitle;

  /// No description provided for @schedulerDiseaseOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Disease / Pest (Optional)'**
  String get schedulerDiseaseOptionalLabel;

  /// No description provided for @schedulerNoneOption.
  ///
  /// In en, this message translates to:
  /// **'General spray / None'**
  String get schedulerNoneOption;

  /// No description provided for @schedulerProductOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Recommended Product (Optional)'**
  String get schedulerProductOptionalLabel;

  /// No description provided for @schedulerChooseDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose Spray Day (7-Day Forecast)'**
  String get schedulerChooseDateLabel;

  /// No description provided for @schedulerPlanButton.
  ///
  /// In en, this message translates to:
  /// **'Plan this spray'**
  String get schedulerPlanButton;

  /// No description provided for @schedulerManualSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose New Spray Day'**
  String get schedulerManualSheetTitle;

  /// No description provided for @schedulerUnsafeDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsafe Weather Day'**
  String get schedulerUnsafeDayTitle;

  /// No description provided for @schedulerUnsafeDayBody.
  ///
  /// In en, this message translates to:
  /// **'Weather conditions on {date} ({reasons}) are risky for spraying. Schedule on this day anyway?'**
  String schedulerUnsafeDayBody(String date, String reasons);

  /// No description provided for @schedulerProceedAnywayCta.
  ///
  /// In en, this message translates to:
  /// **'Schedule anyway'**
  String get schedulerProceedAnywayCta;

  /// No description provided for @schedulerDemoPickDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Simulate rain on'**
  String get schedulerDemoPickDateLabel;

  /// No description provided for @schedulerSimulateRainCta.
  ///
  /// In en, this message translates to:
  /// **'Simulate Rain Alert'**
  String get schedulerSimulateRainCta;

  /// No description provided for @schedulerResetRainCta.
  ///
  /// In en, this message translates to:
  /// **'Reset Simulation'**
  String get schedulerResetRainCta;

  /// No description provided for @schedulerSimulatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Rain simulated for {date}. {count} spray(s) rescheduled.'**
  String schedulerSimulatedSnack(String date, int count);

  /// No description provided for @schedulerLoadError.
  ///
  /// In en, this message translates to:
  /// **'Weather forecast is required to plan safe sprays.'**
  String get schedulerLoadError;

  /// No description provided for @schedulerSuitabilityGoodChip.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get schedulerSuitabilityGoodChip;

  /// No description provided for @schedulerSuitabilityCautionChip.
  ///
  /// In en, this message translates to:
  /// **'Caution'**
  String get schedulerSuitabilityCautionChip;

  /// No description provided for @schedulerSuitabilityAvoidChip.
  ///
  /// In en, this message translates to:
  /// **'Unsafe'**
  String get schedulerSuitabilityAvoidChip;

  /// No description provided for @homeRescheduleAlert.
  ///
  /// In en, this message translates to:
  /// **'{reason} on {oldDate}. {crop} spray moved to {newDate}.'**
  String homeRescheduleAlert(
    String reason,
    String oldDate,
    String crop,
    String newDate,
  );

  /// No description provided for @agentTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent Activity'**
  String get agentTimelineTitle;

  /// No description provided for @agentActionTakenBadge.
  ///
  /// In en, this message translates to:
  /// **'Action taken'**
  String get agentActionTakenBadge;

  /// No description provided for @agentStepGetFarmProfileRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking farm profile...'**
  String get agentStepGetFarmProfileRunning;

  /// No description provided for @agentStepGetFarmProfileDone.
  ///
  /// In en, this message translates to:
  /// **'Checked farm profile'**
  String get agentStepGetFarmProfileDone;

  /// No description provided for @agentStepGetFarmProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read farm profile'**
  String get agentStepGetFarmProfileFailed;

  /// No description provided for @agentStepGetWeatherRunning.
  ///
  /// In en, this message translates to:
  /// **'Fetching weather forecast...'**
  String get agentStepGetWeatherRunning;

  /// No description provided for @agentStepGetWeatherDone.
  ///
  /// In en, this message translates to:
  /// **'Checked 7-day forecast'**
  String get agentStepGetWeatherDone;

  /// No description provided for @agentStepGetWeatherFailed.
  ///
  /// In en, this message translates to:
  /// **'Weather forecast unavailable'**
  String get agentStepGetWeatherFailed;

  /// No description provided for @agentStepCheckSprayRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking spray suitability...'**
  String get agentStepCheckSprayRunning;

  /// No description provided for @agentStepCheckSprayDone.
  ///
  /// In en, this message translates to:
  /// **'Checked spray window'**
  String get agentStepCheckSprayDone;

  /// No description provided for @agentStepCheckSprayFailed.
  ///
  /// In en, this message translates to:
  /// **'Spray suitability check failed'**
  String get agentStepCheckSprayFailed;

  /// No description provided for @agentStepGetTreatmentRunning.
  ///
  /// In en, this message translates to:
  /// **'Looking up treatment & dosage...'**
  String get agentStepGetTreatmentRunning;

  /// No description provided for @agentStepGetTreatmentDone.
  ///
  /// In en, this message translates to:
  /// **'Loaded treatment plan'**
  String get agentStepGetTreatmentDone;

  /// No description provided for @agentStepGetTreatmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Treatment lookup failed'**
  String get agentStepGetTreatmentFailed;

  /// No description provided for @agentStepListProductsRunning.
  ///
  /// In en, this message translates to:
  /// **'Searching Agri-Store products...'**
  String get agentStepListProductsRunning;

  /// No description provided for @agentStepListProductsDone.
  ///
  /// In en, this message translates to:
  /// **'Searched Agri-Store catalog'**
  String get agentStepListProductsDone;

  /// No description provided for @agentStepListProductsFailed.
  ///
  /// In en, this message translates to:
  /// **'Agri-Store search failed'**
  String get agentStepListProductsFailed;

  /// No description provided for @agentStepScheduleSprayRunning.
  ///
  /// In en, this message translates to:
  /// **'Scheduling safe spray day...'**
  String get agentStepScheduleSprayRunning;

  /// No description provided for @agentStepScheduleSprayDone.
  ///
  /// In en, this message translates to:
  /// **'Scheduled spray task'**
  String get agentStepScheduleSprayDone;

  /// No description provided for @agentStepScheduleSprayFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not schedule spray'**
  String get agentStepScheduleSprayFailed;

  /// No description provided for @agentStepAddToCartRunning.
  ///
  /// In en, this message translates to:
  /// **'Adding medicine to cart...'**
  String get agentStepAddToCartRunning;

  /// No description provided for @agentStepAddToCartDone.
  ///
  /// In en, this message translates to:
  /// **'Added medicine to cart for review'**
  String get agentStepAddToCartDone;

  /// No description provided for @agentStepAddToCartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add medicine to cart'**
  String get agentStepAddToCartFailed;

  /// No description provided for @agentStepGetMandiPriceRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking mandi rates...'**
  String get agentStepGetMandiPriceRunning;

  /// No description provided for @agentStepGetMandiPriceDone.
  ///
  /// In en, this message translates to:
  /// **'Checked mandi rates'**
  String get agentStepGetMandiPriceDone;

  /// No description provided for @agentStepGetMandiPriceFailed.
  ///
  /// In en, this message translates to:
  /// **'Mandi rates unavailable'**
  String get agentStepGetMandiPriceFailed;

  /// No description provided for @agentStepGetSellAdviceRunning.
  ///
  /// In en, this message translates to:
  /// **'Evaluating Sell / Hold advice...'**
  String get agentStepGetSellAdviceRunning;

  /// No description provided for @agentStepGetSellAdviceDone.
  ///
  /// In en, this message translates to:
  /// **'Evaluated Sell / Hold decision'**
  String get agentStepGetSellAdviceDone;

  /// No description provided for @agentStepGetSellAdviceFailed.
  ///
  /// In en, this message translates to:
  /// **'Sell advice unavailable'**
  String get agentStepGetSellAdviceFailed;

  /// No description provided for @agentStepCreateAlertRunning.
  ///
  /// In en, this message translates to:
  /// **'Creating mandi price alert...'**
  String get agentStepCreateAlertRunning;

  /// No description provided for @agentStepCreateAlertDone.
  ///
  /// In en, this message translates to:
  /// **'Created mandi price alert'**
  String get agentStepCreateAlertDone;

  /// No description provided for @agentStepCreateAlertFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create price alert'**
  String get agentStepCreateAlertFailed;

  /// No description provided for @agentStepGenericRunning.
  ///
  /// In en, this message translates to:
  /// **'Running {tool}...'**
  String agentStepGenericRunning(String tool);

  /// No description provided for @agentStepGenericDone.
  ///
  /// In en, this message translates to:
  /// **'Completed {tool}'**
  String agentStepGenericDone(String tool);

  /// No description provided for @agentStepGenericFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed {tool}'**
  String agentStepGenericFailed(String tool);

  /// No description provided for @agentErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You appear offline. Please connect to the internet and try again.'**
  String get agentErrorOffline;

  /// No description provided for @agentErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The advisor took too long to respond. Please try again.'**
  String get agentErrorTimeout;

  /// No description provided for @agentErrorQuota.
  ///
  /// In en, this message translates to:
  /// **'AI service is busy right now. Please wait a moment and try again.'**
  String get agentErrorQuota;

  /// No description provided for @agentErrorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'AI advisor is unavailable right now. Please try again later.'**
  String get agentErrorUnavailable;

  /// No description provided for @agentErrorSafety.
  ///
  /// In en, this message translates to:
  /// **'This request could not be answered due to safety guidelines.'**
  String get agentErrorSafety;

  /// No description provided for @agentErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Received an unexpected AI response. Please try again.'**
  String get agentErrorInvalid;

  /// No description provided for @agentErrorCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get agentErrorCancelled;

  /// No description provided for @agentUnverifiedFiguresWarning.
  ///
  /// In en, this message translates to:
  /// **'Some figures in this reply could not be verified directly against tool outputs. Please confirm key numbers in the app.'**
  String get agentUnverifiedFiguresWarning;

  /// No description provided for @agentStepLimitWarning.
  ///
  /// In en, this message translates to:
  /// **'Reached maximum tool steps and summarized progress so far.'**
  String get agentStepLimitWarning;

  /// No description provided for @agentDoneByYouBadge.
  ///
  /// In en, this message translates to:
  /// **'Done by you'**
  String get agentDoneByYouBadge;

  /// No description provided for @agentStepDiagnoseLeafRunning.
  ///
  /// In en, this message translates to:
  /// **'Analyzing leaf photo...'**
  String get agentStepDiagnoseLeafRunning;

  /// No description provided for @agentStepDiagnoseLeafDone.
  ///
  /// In en, this message translates to:
  /// **'Analyzed leaf photo'**
  String get agentStepDiagnoseLeafDone;

  /// No description provided for @agentStepDiagnoseLeafFailed.
  ///
  /// In en, this message translates to:
  /// **'Leaf photo analysis failed'**
  String get agentStepDiagnoseLeafFailed;

  /// No description provided for @cropDoctorFreeScansLeft.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {total} free scans left this month'**
  String cropDoctorFreeScansLeft(int remaining, int total);

  /// No description provided for @cropDoctorGoPro.
  ///
  /// In en, this message translates to:
  /// **'Go Pro'**
  String get cropDoctorGoPro;

  /// No description provided for @cropDoctorProUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Pro Plan: Unlimited leaf scans'**
  String get cropDoctorProUnlimited;

  /// No description provided for @cropDoctorQuotaExhaustedTitle.
  ///
  /// In en, this message translates to:
  /// **'Free monthly scan limit reached'**
  String get cropDoctorQuotaExhaustedTitle;

  /// No description provided for @cropDoctorQuotaExhaustedBody.
  ///
  /// In en, this message translates to:
  /// **'You have used all {total} free scans this month. Upgrade to Pro for unlimited scans.'**
  String cropDoctorQuotaExhaustedBody(int total);

  /// No description provided for @cropDoctorSelectCropLabel.
  ///
  /// In en, this message translates to:
  /// **'Which crop is this leaf from?'**
  String get cropDoctorSelectCropLabel;

  /// No description provided for @cropDoctorViewfinderHint.
  ///
  /// In en, this message translates to:
  /// **'Place one affected leaf inside the frame'**
  String get cropDoctorViewfinderHint;

  /// No description provided for @cropDoctorPhotoTips.
  ///
  /// In en, this message translates to:
  /// **'Use bright daylight, hold steady, and avoid dark shadows or blurry focus.'**
  String get cropDoctorPhotoTips;

  /// No description provided for @cropDoctorCameraFlashNote.
  ///
  /// In en, this message translates to:
  /// **'Flash & focus are controlled in camera'**
  String get cropDoctorCameraFlashNote;

  /// No description provided for @cropDoctorTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get cropDoctorTakePhoto;

  /// No description provided for @cropDoctorChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get cropDoctorChooseGallery;

  /// No description provided for @cropDoctorPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera permission needed'**
  String get cropDoctorPermissionDeniedTitle;

  /// No description provided for @cropDoctorPermissionDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'Camera access is blocked. You can still pick a leaf photo from your gallery.'**
  String get cropDoctorPermissionDeniedBody;

  /// No description provided for @cropDoctorPickError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the selected image. Please try again.'**
  String get cropDoctorPickError;

  /// No description provided for @cropDoctorConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaf Photo Privacy'**
  String get cropDoctorConsentTitle;

  /// No description provided for @cropDoctorConsentBody.
  ///
  /// In en, this message translates to:
  /// **'Your leaf photo is sent to Google\'s AI for analysis. It is not shared with anyone else by FasalGuard.'**
  String get cropDoctorConsentBody;

  /// No description provided for @cropDoctorConsentAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept & Continue'**
  String get cropDoctorConsentAccept;

  /// No description provided for @cropDoctorConsentCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cropDoctorConsentCancel;

  /// No description provided for @cropDoctorRecentScansTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent scans'**
  String get cropDoctorRecentScansTitle;

  /// No description provided for @cropDoctorRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No leaf scans yet. Take a clear photo above to check crop health.'**
  String get cropDoctorRecentEmpty;

  /// No description provided for @cropDoctorDeleteScan.
  ///
  /// In en, this message translates to:
  /// **'Delete scan'**
  String get cropDoctorDeleteScan;

  /// No description provided for @cropDoctorDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this scan?'**
  String get cropDoctorDeleteConfirmTitle;

  /// No description provided for @cropDoctorDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the saved scan and leaf photo from your phone.'**
  String get cropDoctorDeleteConfirmBody;

  /// No description provided for @cropDoctorOutcomeHealthy.
  ///
  /// In en, this message translates to:
  /// **'Looks healthy'**
  String get cropDoctorOutcomeHealthy;

  /// No description provided for @cropDoctorOutcomeNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get cropDoctorOutcomeNotSure;

  /// No description provided for @cropDoctorOutcomeDiseased.
  ///
  /// In en, this message translates to:
  /// **'Disease detected'**
  String get cropDoctorOutcomeDiseased;

  /// No description provided for @cropDoctorResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis & Treatment'**
  String get cropDoctorResultTitle;

  /// No description provided for @cropDoctorScanNotFound.
  ///
  /// In en, this message translates to:
  /// **'Saved scan could not be found.'**
  String get cropDoctorScanNotFound;

  /// No description provided for @cropDoctorBackToCapture.
  ///
  /// In en, this message translates to:
  /// **'Back to Crop Doctor'**
  String get cropDoctorBackToCapture;

  /// No description provided for @cropDoctorAnalyzingTitle.
  ///
  /// In en, this message translates to:
  /// **'Analyzing your leaf...'**
  String get cropDoctorAnalyzingTitle;

  /// No description provided for @cropDoctorPlanningTitle.
  ///
  /// In en, this message translates to:
  /// **'Creating your treatment & spray plan...'**
  String get cropDoctorPlanningTitle;

  /// No description provided for @cropDoctorConfidenceLabel.
  ///
  /// In en, this message translates to:
  /// **'AI confidence (approximate)'**
  String get cropDoctorConfidenceLabel;

  /// No description provided for @cropDoctorSeverityLabel.
  ///
  /// In en, this message translates to:
  /// **'Severity: {severity}'**
  String cropDoctorSeverityLabel(String severity);

  /// No description provided for @cropDoctorSeverityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get cropDoctorSeverityLow;

  /// No description provided for @cropDoctorSeverityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get cropDoctorSeverityMedium;

  /// No description provided for @cropDoctorSeverityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get cropDoctorSeverityHigh;

  /// No description provided for @cropDoctorDemoDosageBanner.
  ///
  /// In en, this message translates to:
  /// **'Dosage guidance: confirm with an agri expert'**
  String get cropDoctorDemoDosageBanner;

  /// No description provided for @cropDoctorTreatmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Treatment Plan'**
  String get cropDoctorTreatmentTitle;

  /// No description provided for @cropDoctorRecommendedMedicine.
  ///
  /// In en, this message translates to:
  /// **'Recommended medicine'**
  String get cropDoctorRecommendedMedicine;

  /// No description provided for @cropDoctorActiveIngredient.
  ///
  /// In en, this message translates to:
  /// **'Active ingredient: {name}'**
  String cropDoctorActiveIngredient(String name);

  /// No description provided for @cropDoctorPerAcreLabel.
  ///
  /// In en, this message translates to:
  /// **'Per acre'**
  String get cropDoctorPerAcreLabel;

  /// No description provided for @cropDoctorFarmTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total for {acres} acres'**
  String cropDoctorFarmTotalLabel(String acres);

  /// No description provided for @cropDoctorDosageValue.
  ///
  /// In en, this message translates to:
  /// **'{amount} {unit}'**
  String cropDoctorDosageValue(String amount, String unit);

  /// No description provided for @cropDoctorWaterVolume.
  ///
  /// In en, this message translates to:
  /// **'Water: {litres} L'**
  String cropDoctorWaterVolume(String litres);

  /// No description provided for @cropDoctorSprayInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval: every {days} days (max {maxApps} sprays)'**
  String cropDoctorSprayInterval(int days, int maxApps);

  /// No description provided for @cropDoctorPreHarvestDays.
  ///
  /// In en, this message translates to:
  /// **'Stop at least {days} days before harvest'**
  String cropDoctorPreHarvestDays(int days);

  /// No description provided for @cropDoctorBestSprayTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Best spray conditions'**
  String get cropDoctorBestSprayTimeTitle;

  /// No description provided for @cropDoctorSafetyNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety notes'**
  String get cropDoctorSafetyNotesTitle;

  /// No description provided for @cropDoctorNoChemicalTitle.
  ///
  /// In en, this message translates to:
  /// **'No chemical spray medicine applies to this condition.'**
  String get cropDoctorNoChemicalTitle;

  /// No description provided for @cropDoctorCulturalAdviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended field management'**
  String get cropDoctorCulturalAdviceTitle;

  /// No description provided for @cropDoctorSymptomsTitle.
  ///
  /// In en, this message translates to:
  /// **'Observed symptoms'**
  String get cropDoctorSymptomsTitle;

  /// No description provided for @cropDoctorAgentSaysTitle.
  ///
  /// In en, this message translates to:
  /// **'FasalGuard says'**
  String get cropDoctorAgentSaysTitle;

  /// No description provided for @cropDoctorAiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI suggestion: confirm with an agri expert before spraying or purchasing inputs.'**
  String get cropDoctorAiDisclaimer;

  /// No description provided for @cropDoctorPartialPlanNotice.
  ///
  /// In en, this message translates to:
  /// **'Some steps could not be completed automatically. Complete them below or retry.'**
  String get cropDoctorPartialPlanNotice;

  /// No description provided for @cropDoctorWeatherUnavailableNotice.
  ///
  /// In en, this message translates to:
  /// **'Treatment shown below, but weather data is unavailable right now for auto-scheduling.'**
  String get cropDoctorWeatherUnavailableNotice;

  /// No description provided for @cropDoctorRetryPlan.
  ///
  /// In en, this message translates to:
  /// **'Retry planning'**
  String get cropDoctorRetryPlan;

  /// No description provided for @cropDoctorRetryScheduling.
  ///
  /// In en, this message translates to:
  /// **'Retry scheduling'**
  String get cropDoctorRetryScheduling;

  /// No description provided for @cropDoctorScheduleSprayNow.
  ///
  /// In en, this message translates to:
  /// **'Schedule spray now'**
  String get cropDoctorScheduleSprayNow;

  /// No description provided for @cropDoctorAddToCartNow.
  ///
  /// In en, this message translates to:
  /// **'Add to cart now'**
  String get cropDoctorAddToCartNow;

  /// No description provided for @cropDoctorApproveAndOrder.
  ///
  /// In en, this message translates to:
  /// **'Approve and Order (Cash on Delivery)'**
  String get cropDoctorApproveAndOrder;

  /// No description provided for @cropDoctorAddMedicineFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Add the recommended medicine to your cart first to continue to Cash on Delivery checkout.'**
  String get cropDoctorAddMedicineFirstHint;

  /// No description provided for @cropDoctorViewSchedule.
  ///
  /// In en, this message translates to:
  /// **'View schedule'**
  String get cropDoctorViewSchedule;

  /// No description provided for @cropDoctorNewScan.
  ///
  /// In en, this message translates to:
  /// **'New scan'**
  String get cropDoctorNewScan;

  /// No description provided for @cropDoctorTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cropDoctorTryAgain;

  /// No description provided for @cropDoctorChooseAnotherPhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose another photo'**
  String get cropDoctorChooseAnotherPhoto;

  /// No description provided for @cropDoctorHealthyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your crop leaf looks healthy'**
  String get cropDoctorHealthyTitle;

  /// No description provided for @cropDoctorHealthyBody.
  ///
  /// In en, this message translates to:
  /// **'No listed disease or pest was detected on this leaf. Keep monitoring regularly and maintain field hygiene.'**
  String get cropDoctorHealthyBody;

  /// No description provided for @cropDoctorNotSureTitle.
  ///
  /// In en, this message translates to:
  /// **'Not sure — could not confirm a disease'**
  String get cropDoctorNotSureTitle;

  /// No description provided for @cropDoctorReasonNotLeaf.
  ///
  /// In en, this message translates to:
  /// **'The photo does not clearly show a plant leaf or crop foliage.'**
  String get cropDoctorReasonNotLeaf;

  /// No description provided for @cropDoctorReasonPoorQuality.
  ///
  /// In en, this message translates to:
  /// **'The image is blurry, dark, or overexposed to inspect clearly.'**
  String get cropDoctorReasonPoorQuality;

  /// No description provided for @cropDoctorReasonLowConfidence.
  ///
  /// In en, this message translates to:
  /// **'Matching symptoms are unclear below safe confidence threshold.'**
  String get cropDoctorReasonLowConfidence;

  /// No description provided for @cropDoctorReasonUnknownLabel.
  ///
  /// In en, this message translates to:
  /// **'Symptoms do not match any curated condition safely.'**
  String get cropDoctorReasonUnknownLabel;

  /// No description provided for @cropDoctorRetakeTipsTitle.
  ///
  /// In en, this message translates to:
  /// **'How to get a clear scan'**
  String get cropDoctorRetakeTipsTitle;

  /// No description provided for @cropDoctorRetakeTipsBody.
  ///
  /// In en, this message translates to:
  /// **'Hold your camera steady 15–20 cm from one leaf in bright daylight, fill the frame cleanly, and avoid shadows. If symptoms spread, consult your local agriculture extension officer.'**
  String get cropDoctorRetakeTipsBody;

  /// No description provided for @homeCropStatusHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get homeCropStatusHealthy;

  /// No description provided for @homeCropStatusNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention: {disease}'**
  String homeCropStatusNeedsAttention(String disease);

  /// No description provided for @splashConnectInternet.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to set up FasalGuard'**
  String get splashConnectInternet;

  /// No description provided for @splashSignInRequiredSubtext.
  ///
  /// In en, this message translates to:
  /// **'Internet is needed once on first launch to set up your private cloud backup.'**
  String get splashSignInRequiredSubtext;

  /// No description provided for @dataOriginLive.
  ///
  /// In en, this message translates to:
  /// **'Live • Updated {time}'**
  String dataOriginLive(String time);

  /// No description provided for @dataOriginCached.
  ///
  /// In en, this message translates to:
  /// **'Offline copy ({time})'**
  String dataOriginCached(String time);

  /// No description provided for @dataOriginBundled.
  ///
  /// In en, this message translates to:
  /// **'Local catalogue'**
  String get dataOriginBundled;

  /// No description provided for @mandiSourceAdminManual.
  ///
  /// In en, this message translates to:
  /// **'Admin entry'**
  String get mandiSourceAdminManual;

  /// No description provided for @mandiSourceDemoGenerator.
  ///
  /// In en, this message translates to:
  /// **'Market archive'**
  String get mandiSourceDemoGenerator;

  /// No description provided for @mandiSourceAmisImport.
  ///
  /// In en, this message translates to:
  /// **'AMIS import'**
  String get mandiSourceAmisImport;

  /// No description provided for @mandiSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}, {date}'**
  String mandiSourceLine(String source, String date);

  /// No description provided for @mandiLastRecordedDate.
  ///
  /// In en, this message translates to:
  /// **'Last recorded {date}'**
  String mandiLastRecordedDate(String date);

  /// No description provided for @mandiStaleWarningBanner.
  ///
  /// In en, this message translates to:
  /// **'Last recorded {date} — over 3 days old (stale). Alerts and Sell advice are paused.'**
  String mandiStaleWarningBanner(String date);

  /// No description provided for @mandiChartIncludesDemo.
  ///
  /// In en, this message translates to:
  /// **'Includes historical market data'**
  String get mandiChartIncludesDemo;

  /// No description provided for @mandiNoPriceRecordedTitle.
  ///
  /// In en, this message translates to:
  /// **'No price recorded'**
  String get mandiNoPriceRecordedTitle;

  /// No description provided for @mandiNoPriceRecordedBody.
  ///
  /// In en, this message translates to:
  /// **'No mandi rate has been recorded for this crop and city yet.'**
  String get mandiNoPriceRecordedBody;

  /// No description provided for @mandiNoRecentPrice.
  ///
  /// In en, this message translates to:
  /// **'No recent price'**
  String get mandiNoRecentPrice;

  /// No description provided for @treatmentVerifiedBy.
  ///
  /// In en, this message translates to:
  /// **'Verified by {name}, {date}'**
  String treatmentVerifiedBy(String name, String date);

  /// No description provided for @debugAdminStatus.
  ///
  /// In en, this message translates to:
  /// **'Admin: {value}'**
  String debugAdminStatus(String value);

  /// No description provided for @debugAdminYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get debugAdminYes;

  /// No description provided for @debugAdminNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get debugAdminNo;

  /// No description provided for @debugCopyUidLabel.
  ///
  /// In en, this message translates to:
  /// **'Copy my UID'**
  String get debugCopyUidLabel;

  /// No description provided for @debugUidCopiedMessage.
  ///
  /// In en, this message translates to:
  /// **'UID copied to clipboard.'**
  String get debugUidCopiedMessage;

  /// No description provided for @debugUidUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Not signed in yet.'**
  String get debugUidUnavailableMessage;

  /// No description provided for @homeAdminToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin tools'**
  String get homeAdminToolsTitle;

  /// No description provided for @homeAdminToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage live mandi rates, catalogue & dosages'**
  String get homeAdminToolsSubtitle;

  /// No description provided for @adminToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Tools'**
  String get adminToolsTitle;

  /// No description provided for @adminToolBadge.
  ///
  /// In en, this message translates to:
  /// **'Admin tool — writes go live to Cloud Firestore'**
  String get adminToolBadge;

  /// No description provided for @adminAccessDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin access required'**
  String get adminAccessDeniedTitle;

  /// No description provided for @adminAccessDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'Your account does not have an active admin entry in Firestore.'**
  String get adminAccessDeniedBody;

  /// No description provided for @adminOfflineOrPermissionError.
  ///
  /// In en, this message translates to:
  /// **'Save failed (offline or permission denied): {details}'**
  String adminOfflineOrPermissionError(String details);

  /// No description provided for @adminMandiSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'1. Daily Mandi Prices'**
  String get adminMandiSectionTitle;

  /// No description provided for @adminMandiSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter verified PKR/maund rates (Asia/Karachi date).'**
  String get adminMandiSectionSubtitle;

  /// No description provided for @adminMandiDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Price date (PKT)'**
  String get adminMandiDateLabel;

  /// No description provided for @adminMandiLastRecordedHint.
  ///
  /// In en, this message translates to:
  /// **'Last: {price} on {date}'**
  String adminMandiLastRecordedHint(String price, String date);

  /// No description provided for @adminMandiNoPreviousHint.
  ///
  /// In en, this message translates to:
  /// **'No previous entry'**
  String get adminMandiNoPreviousHint;

  /// No description provided for @adminMandiSourceNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Source note'**
  String get adminMandiSourceNoteLabel;

  /// No description provided for @adminMandiSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save Today\'s Prices'**
  String get adminMandiSaveButton;

  /// No description provided for @adminMandiInvalidPriceError.
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers between 1 and 1,000,000 PKR (or leave blank to skip).'**
  String get adminMandiInvalidPriceError;

  /// No description provided for @adminMandiNoPricesEntered.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one crop price to save.'**
  String get adminMandiNoPricesEntered;

  /// No description provided for @adminMandiLargeJumpTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm large price change'**
  String get adminMandiLargeJumpTitle;

  /// No description provided for @adminMandiLargeJumpBody.
  ///
  /// In en, this message translates to:
  /// **'These crops differ by more than 30% from the last recorded price:\n{summary}\nSave anyway?'**
  String adminMandiLargeJumpBody(String summary);

  /// No description provided for @adminMandiSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Saved {count} mandi price entries to Firestore.'**
  String adminMandiSavedMessage(int count);

  /// No description provided for @adminBackfillSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'2. Backfill Historical Prices'**
  String get adminBackfillSectionTitle;

  /// No description provided for @adminBackfillSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Generate 30 days of historical baseline prices (ending yesterday) for missing dates only.'**
  String get adminBackfillSectionSubtitle;

  /// No description provided for @adminBackfillAllCrops.
  ///
  /// In en, this message translates to:
  /// **'All crops'**
  String get adminBackfillAllCrops;

  /// No description provided for @adminBackfillButton.
  ///
  /// In en, this message translates to:
  /// **'Backfill 30-Day History'**
  String get adminBackfillButton;

  /// No description provided for @adminBackfillConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Write historical baseline records?'**
  String get adminBackfillConfirmTitle;

  /// No description provided for @adminBackfillConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This writes baseline market records for missing dates in the last 30 days. Existing recorded entries are skipped.'**
  String get adminBackfillConfirmBody;

  /// No description provided for @adminBackfillDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Backfill complete: {written} entries written, {skipped} existing dates skipped.'**
  String adminBackfillDoneMessage(int written, int skipped);

  /// No description provided for @adminBackfillAllButton.
  ///
  /// In en, this message translates to:
  /// **'Backfill ALL Crops & Markets'**
  String get adminBackfillAllButton;

  /// No description provided for @adminBackfillAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Backfill all crops and markets?'**
  String get adminBackfillAllConfirmTitle;

  /// No description provided for @adminBackfillAllConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Pairs: {pairs} ({anchored} anchored to recorded prices)\nDocuments to create: {toCreate}\nExisting skipped: {skipped}\nBatches: {batches}'**
  String adminBackfillAllConfirmBody(
    int pairs,
    int anchored,
    int toCreate,
    int skipped,
    int batches,
  );

  /// No description provided for @adminBackfillAllNothingToWrite.
  ///
  /// In en, this message translates to:
  /// **'All {skipped} dates across {pairs} crop-market pairs already exist. Nothing new to write.'**
  String adminBackfillAllNothingToWrite(int skipped, int pairs);

  /// No description provided for @adminBackfillAllProgress.
  ///
  /// In en, this message translates to:
  /// **'Writing batch {completed} of {total} ({written} records)...'**
  String adminBackfillAllProgress(int completed, int total, int written);

  /// No description provided for @adminBackfillAllDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Backfill ALL complete: {written} written, {skipped} existing skipped ({batches} batches).'**
  String adminBackfillAllDoneMessage(int written, int skipped, int batches);

  /// No description provided for @adminBackfillAllPartialMessage.
  ///
  /// In en, this message translates to:
  /// **'Backfill ALL stopped at batch {failedBatch} of {totalBatches}: {written} written, {skipped} skipped, {remaining} not written. Error: {error}'**
  String adminBackfillAllPartialMessage(
    int failedBatch,
    int totalBatches,
    int written,
    int skipped,
    int remaining,
    String error,
  );

  /// No description provided for @adminPasteSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'3. Import Prices (Paste)'**
  String get adminPasteSectionTitle;

  /// No description provided for @adminPasteSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paste one row per line: cropId, cityId, date (yyyy-MM-dd), pricePerMaund (comma or tab separated).'**
  String get adminPasteSectionSubtitle;

  /// No description provided for @adminPasteCopyTemplateButton.
  ///
  /// In en, this message translates to:
  /// **'Copy template'**
  String get adminPasteCopyTemplateButton;

  /// No description provided for @adminPasteTemplateCopied.
  ///
  /// In en, this message translates to:
  /// **'Paste template copied to clipboard.'**
  String get adminPasteTemplateCopied;

  /// No description provided for @adminPasteSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Record source'**
  String get adminPasteSourceLabel;

  /// No description provided for @adminPasteSourceNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch source note (required, 1–200 chars)'**
  String get adminPasteSourceNoteLabel;

  /// No description provided for @adminPasteSourceNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. AMIS daily bulletin'**
  String get adminPasteSourceNoteHint;

  /// No description provided for @adminPasteSourceNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a source note (1 to 200 characters) for this import.'**
  String get adminPasteSourceNoteRequired;

  /// No description provided for @adminPasteOverwriteSwitch.
  ///
  /// In en, this message translates to:
  /// **'Overwrite existing dates'**
  String get adminPasteOverwriteSwitch;

  /// No description provided for @adminPasteInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Pasted rows'**
  String get adminPasteInputLabel;

  /// No description provided for @adminPasteInputHint.
  ///
  /// In en, this message translates to:
  /// **'wheat,multan,2026-12-18,3950'**
  String get adminPasteInputHint;

  /// No description provided for @adminPasteEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Paste at least one price row first.'**
  String get adminPasteEmptyError;

  /// No description provided for @adminPastePreviewButton.
  ///
  /// In en, this message translates to:
  /// **'Validate & Preview'**
  String get adminPastePreviewButton;

  /// No description provided for @adminPasteImportButton.
  ///
  /// In en, this message translates to:
  /// **'Import {count} Valid Rows'**
  String adminPasteImportButton(int count);

  /// No description provided for @adminPasteSummaryLine.
  ///
  /// In en, this message translates to:
  /// **'Create: {create} • Overwrite: {overwrite} • Skip existing: {skip} • Errors: {errors}'**
  String adminPasteSummaryLine(int create, int overwrite, int skip, int errors);

  /// No description provided for @adminPasteDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Import complete — Created: {created}, Overwritten: {overwritten}, Skipped: {skipped}, Failed: {failed}.'**
  String adminPasteDoneMessage(
    int created,
    int overwritten,
    int skipped,
    int failed,
  );

  /// No description provided for @adminPasteFailedSuffix.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String adminPasteFailedSuffix(String error);

  /// No description provided for @adminSeedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'4. Seed Catalogue'**
  String get adminSeedSectionTitle;

  /// No description provided for @adminSeedSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload validated products, diseases, and treatments to Firestore.'**
  String get adminSeedSectionSubtitle;

  /// No description provided for @adminSeedOverwriteSwitch.
  ///
  /// In en, this message translates to:
  /// **'Overwrite existing documents'**
  String get adminSeedOverwriteSwitch;

  /// No description provided for @adminSeedButton.
  ///
  /// In en, this message translates to:
  /// **'Seed Catalogue to Firestore'**
  String get adminSeedButton;

  /// No description provided for @adminSeedConfirmOverwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite existing catalogue?'**
  String get adminSeedConfirmOverwriteTitle;

  /// No description provided for @adminSeedConfirmOverwriteBody.
  ///
  /// In en, this message translates to:
  /// **'Existing products, diseases, and treatments in Firestore (including treatment verifications) will be overwritten by bundled data. Continue?'**
  String get adminSeedConfirmOverwriteBody;

  /// No description provided for @adminSeedSummary.
  ///
  /// In en, this message translates to:
  /// **'Seed complete — Created: {created}, Overwritten: {overwritten}, Skipped: {skipped}, Failed: {failed}.'**
  String adminSeedSummary(
    int created,
    int overwritten,
    int skipped,
    int failed,
  );

  /// No description provided for @adminVerifySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'5. Treatment Verification'**
  String get adminVerifySectionTitle;

  /// No description provided for @adminVerifySectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark unverified dosages expert-verified after review with qualified agricultural guidance.'**
  String get adminVerifySectionSubtitle;

  /// No description provided for @adminVerifyExpertWarning.
  ///
  /// In en, this message translates to:
  /// **'Confirm active ingredient, dose per acre, water volume, and pre-harvest interval with an agricultural expert before verifying.'**
  String get adminVerifyExpertWarning;

  /// No description provided for @adminVerifyStatusVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified by {name} on {date}'**
  String adminVerifyStatusVerified(String name, String date);

  /// No description provided for @adminVerifyStatusUnverified.
  ///
  /// In en, this message translates to:
  /// **'Pending expert verification'**
  String get adminVerifyStatusUnverified;

  /// No description provided for @adminVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Mark as verified'**
  String get adminVerifyButton;

  /// No description provided for @adminUnverifyButton.
  ///
  /// In en, this message translates to:
  /// **'Remove verification'**
  String get adminUnverifyButton;

  /// No description provided for @adminVerifyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Expert Verification'**
  String get adminVerifyDialogTitle;

  /// No description provided for @adminVerifyDialogNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Expert / verifier name'**
  String get adminVerifyDialogNameLabel;

  /// No description provided for @adminVerifyDialogNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Dr. Ahmad, Agri Extension Multan'**
  String get adminVerifyDialogNameHint;

  /// No description provided for @adminVerifyDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Verify Dosage'**
  String get adminVerifyDialogConfirm;

  /// No description provided for @adminVerifyDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Treatment verification updated in Firestore.'**
  String get adminVerifyDoneMessage;

  /// No description provided for @adminConfirmProceed.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get adminConfirmProceed;

  /// No description provided for @voiceSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice Settings'**
  String get voiceSettingsTitle;

  /// No description provided for @voiceSettingsSilenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Pause before sending'**
  String get voiceSettingsSilenceLabel;

  /// No description provided for @voiceSilenceShort.
  ///
  /// In en, this message translates to:
  /// **'1.5 s'**
  String get voiceSilenceShort;

  /// No description provided for @voiceSilenceDefault.
  ///
  /// In en, this message translates to:
  /// **'2.0 s'**
  String get voiceSilenceDefault;

  /// No description provided for @voiceSilenceLong.
  ///
  /// In en, this message translates to:
  /// **'3.0 s'**
  String get voiceSilenceLong;

  /// No description provided for @voiceSilenceManual.
  ///
  /// In en, this message translates to:
  /// **'Manual only'**
  String get voiceSilenceManual;

  /// No description provided for @voiceSettingsAutoSpeak.
  ///
  /// In en, this message translates to:
  /// **'Speak replies aloud'**
  String get voiceSettingsAutoSpeak;

  /// No description provided for @voiceSettingsSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Speaking speed'**
  String get voiceSettingsSpeedLabel;

  /// No description provided for @voiceSpeedSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get voiceSpeedSlow;

  /// No description provided for @voiceSpeedNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get voiceSpeedNormal;

  /// No description provided for @voiceSettingsQualityLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice quality'**
  String get voiceSettingsQualityLabel;

  /// No description provided for @voiceQualityBetterOnline.
  ///
  /// In en, this message translates to:
  /// **'Better (online)'**
  String get voiceQualityBetterOnline;

  /// No description provided for @voiceQualityPhoneVoice.
  ///
  /// In en, this message translates to:
  /// **'Phone voice'**
  String get voiceQualityPhoneVoice;

  /// No description provided for @voiceClearConversation.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation'**
  String get voiceClearConversation;

  /// No description provided for @voiceClearConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation?'**
  String get voiceClearConfirmTitle;

  /// No description provided for @voiceClearConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the current chat from this screen. Saved alerts, sprays, and cart items stay safe.'**
  String get voiceClearConfirmBody;

  /// No description provided for @voiceViewPrivacyNotice.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get voiceViewPrivacyNotice;

  /// No description provided for @voicePrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice Assistant Privacy'**
  String get voicePrivacyTitle;

  /// No description provided for @voicePrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Your voice is sent to Google\'s AI to understand your question. When \"Better (online)\" voice quality is on, reply text is also sent to Google to be spoken. FasalGuard does not keep recordings.'**
  String get voicePrivacyBody;

  /// No description provided for @voicePrivacyAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept & continue'**
  String get voicePrivacyAccept;

  /// No description provided for @voicePrivacyCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get voicePrivacyCancel;

  /// No description provided for @voiceEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your crop & mandi assistant'**
  String get voiceEmptyTitle;

  /// No description provided for @voiceEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the microphone and speak naturally in Urdu or English. Short thinking pauses will not cut you off.'**
  String get voiceEmptySubtitle;

  /// No description provided for @voiceSuggestionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Try asking'**
  String get voiceSuggestionsLabel;

  /// No description provided for @voiceSuggestionSpray.
  ///
  /// In en, this message translates to:
  /// **'Should I spray tomorrow?'**
  String get voiceSuggestionSpray;

  /// No description provided for @voiceSuggestionWheatRate.
  ///
  /// In en, this message translates to:
  /// **'What is wheat rate in Multan?'**
  String get voiceSuggestionWheatRate;

  /// No description provided for @voiceSuggestionSprayMildew.
  ///
  /// In en, this message translates to:
  /// **'Schedule a spray for wheat leaf rust'**
  String get voiceSuggestionSprayMildew;

  /// No description provided for @voiceSuggestionMedicinePrice.
  ///
  /// In en, this message translates to:
  /// **'How much is propiconazole?'**
  String get voiceSuggestionMedicinePrice;

  /// No description provided for @voiceUrduScriptHint.
  ///
  /// In en, this message translates to:
  /// **'In Roman Urdu mode, voice replies are written and spoken in Urdu script for clearer pronunciation.'**
  String get voiceUrduScriptHint;

  /// No description provided for @voiceYouSaidLabel.
  ///
  /// In en, this message translates to:
  /// **'You said'**
  String get voiceYouSaidLabel;

  /// No description provided for @voiceTypedLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get voiceTypedLabel;

  /// No description provided for @voiceEditResend.
  ///
  /// In en, this message translates to:
  /// **'Wrong? Edit and resend'**
  String get voiceEditResend;

  /// No description provided for @voiceEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit your question'**
  String get voiceEditDialogTitle;

  /// No description provided for @voiceEditDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Fix what you said and send again'**
  String get voiceEditDialogHint;

  /// No description provided for @voiceEditSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get voiceEditSendButton;

  /// No description provided for @voiceAssistantReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'FasalGuard reply'**
  String get voiceAssistantReplyLabel;

  /// No description provided for @voicePlayReply.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get voicePlayReply;

  /// No description provided for @voiceStopPlayback.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get voiceStopPlayback;

  /// No description provided for @voiceListenAnyway.
  ///
  /// In en, this message translates to:
  /// **'Listen anyway'**
  String get voiceListenAnyway;

  /// No description provided for @voiceUnverifiedNotice.
  ///
  /// In en, this message translates to:
  /// **'Reply contains unverified numbers — read carefully before acting.'**
  String get voiceUnverifiedNotice;

  /// No description provided for @voiceWhatIDidTitle.
  ///
  /// In en, this message translates to:
  /// **'What I did ({count})'**
  String voiceWhatIDidTitle(int count);

  /// No description provided for @voiceActionAddedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added to cart for review'**
  String get voiceActionAddedToCart;

  /// No description provided for @voiceActionViewCart.
  ///
  /// In en, this message translates to:
  /// **'Open Cart'**
  String get voiceActionViewCart;

  /// No description provided for @voiceActionSprayScheduled.
  ///
  /// In en, this message translates to:
  /// **'Spray task saved'**
  String get voiceActionSprayScheduled;

  /// No description provided for @voiceActionViewScheduler.
  ///
  /// In en, this message translates to:
  /// **'Open Scheduler'**
  String get voiceActionViewScheduler;

  /// No description provided for @voiceActionAlertCreated.
  ///
  /// In en, this message translates to:
  /// **'Price alert saved'**
  String get voiceActionAlertCreated;

  /// No description provided for @voiceActionViewMandi.
  ///
  /// In en, this message translates to:
  /// **'Open Advisor'**
  String get voiceActionViewMandi;

  /// No description provided for @voiceConfirmAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm price alert'**
  String get voiceConfirmAlertTitle;

  /// No description provided for @voiceConfirmSprayTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm spray schedule'**
  String get voiceConfirmSprayTitle;

  /// No description provided for @voiceConfirmTargetDetail.
  ///
  /// In en, this message translates to:
  /// **'{crop} ({city}) • Target Rs. {target}/maund (current Rs. {current})'**
  String voiceConfirmTargetDetail(
    String crop,
    String city,
    int target,
    int current,
  );

  /// No description provided for @voiceConfirmSprayDetail.
  ///
  /// In en, this message translates to:
  /// **'{crop} • {date} ({window})'**
  String voiceConfirmSprayDetail(String crop, String date, String window);

  /// No description provided for @voiceConfirmSprayUnsafeWarning.
  ///
  /// In en, this message translates to:
  /// **'No ideal window in forecast yet — double-check weather before spraying.'**
  String get voiceConfirmSprayUnsafeWarning;

  /// No description provided for @voiceConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get voiceConfirmButton;

  /// No description provided for @voiceCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get voiceCancelButton;

  /// No description provided for @voiceStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get voiceStatusConfirmed;

  /// No description provided for @voiceStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get voiceStatusCancelled;

  /// No description provided for @voiceStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save'**
  String get voiceStatusFailed;

  /// No description provided for @voiceConfirmationDoneAlert.
  ///
  /// In en, this message translates to:
  /// **'Done! Price alert saved.'**
  String get voiceConfirmationDoneAlert;

  /// No description provided for @voiceConfirmationDoneSpray.
  ///
  /// In en, this message translates to:
  /// **'Done! Spray scheduled.'**
  String get voiceConfirmationDoneSpray;

  /// No description provided for @agentStepWaitingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Waiting for confirmation'**
  String get agentStepWaitingConfirmation;

  /// No description provided for @voiceUrduMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Urdu voice is not installed on this phone. You can still read the answers.'**
  String get voiceUrduMissingTitle;

  /// No description provided for @voiceUrduMissingSteps.
  ///
  /// In en, this message translates to:
  /// **'Open phone Settings -> Accessibility / Text-to-speech -> Google Speech Services -> Install Urdu voice data.'**
  String get voiceUrduMissingSteps;

  /// No description provided for @voiceUrduMissingOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open TTS settings'**
  String get voiceUrduMissingOpenSettings;

  /// No description provided for @voiceUrduMissingRecheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get voiceUrduMissingRecheck;

  /// No description provided for @voicePhaseCheckingPermission.
  ///
  /// In en, this message translates to:
  /// **'Checking microphone access...'**
  String get voicePhaseCheckingPermission;

  /// No description provided for @voicePhaseListening.
  ///
  /// In en, this message translates to:
  /// **'Listening... take your time'**
  String get voicePhaseListening;

  /// No description provided for @voicePhasePausedCountdown.
  ///
  /// In en, this message translates to:
  /// **'Sending in {seconds}s... speak to continue'**
  String voicePhasePausedCountdown(int seconds);

  /// No description provided for @voicePhaseManualHint.
  ///
  /// In en, this message translates to:
  /// **'Tap stop when you finish speaking'**
  String get voicePhaseManualHint;

  /// No description provided for @voicePhaseTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Understanding your voice...'**
  String get voicePhaseTranscribing;

  /// No description provided for @voicePhaseThinking.
  ///
  /// In en, this message translates to:
  /// **'Checking farm tools...'**
  String get voicePhaseThinking;

  /// No description provided for @voicePhaseSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking reply...'**
  String get voicePhaseSpeaking;

  /// No description provided for @voiceStopAndSend.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get voiceStopAndSend;

  /// No description provided for @voiceCancelRecording.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get voiceCancelRecording;

  /// No description provided for @voiceTypeToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Type a question instead'**
  String get voiceTypeToggleLabel;

  /// No description provided for @voiceTypeInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type your question...'**
  String get voiceTypeInputHint;

  /// No description provided for @voiceMicButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Tap to speak'**
  String get voiceMicButtonLabel;

  /// No description provided for @voiceErrMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is needed to use voice. Allow access or type below.'**
  String get voiceErrMicDenied;

  /// No description provided for @voiceErrMicPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is disabled in Settings. Open Settings to enable it, or type below.'**
  String get voiceErrMicPermanentlyDenied;

  /// No description provided for @voiceOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get voiceOpenAppSettings;

  /// No description provided for @voiceErrRecorderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the microphone recorder. Please try again or type below.'**
  String get voiceErrRecorderFailed;

  /// No description provided for @voiceErrTooShort.
  ///
  /// In en, this message translates to:
  /// **'Recording was too short. Please speak clearly and try again.'**
  String get voiceErrTooShort;

  /// No description provided for @voiceErrNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech heard. Move closer to the mic and try again.'**
  String get voiceErrNoSpeech;

  /// No description provided for @voiceErrUnclearAudio.
  ///
  /// In en, this message translates to:
  /// **'Could not clearly hear your question. Please try again or type it.'**
  String get voiceErrUnclearAudio;

  /// No description provided for @voiceErrInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped because another app or call used audio.'**
  String get voiceErrInterrupted;

  /// No description provided for @voiceErrOffline.
  ///
  /// In en, this message translates to:
  /// **'Internet connection needed to understand voice. Check connection and retry.'**
  String get voiceErrOffline;

  /// No description provided for @voiceErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'Voice request timed out. Please try again.'**
  String get voiceErrTimeout;

  /// No description provided for @voiceErrRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Voice service is busy right now. Wait a moment and try again.'**
  String get voiceErrRateLimited;

  /// No description provided for @voiceErrBlocked.
  ///
  /// In en, this message translates to:
  /// **'Could not process that audio. Please rephrase your question.'**
  String get voiceErrBlocked;

  /// No description provided for @voiceErrModelUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice service is temporarily unavailable. Try again shortly.'**
  String get voiceErrModelUnavailable;

  /// No description provided for @voiceErrTranscriptionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not turn audio into text. Please try again.'**
  String get voiceErrTranscriptionFailed;

  /// No description provided for @voiceErrToolFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete that action. Please try again.'**
  String get voiceErrToolFailed;

  /// No description provided for @accountScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountScreenTitle;

  /// No description provided for @accountTemporaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Temporary session'**
  String get accountTemporaryTitle;

  /// No description provided for @accountTemporaryBody.
  ///
  /// In en, this message translates to:
  /// **'Temporary session: your data is only safe on this phone and may be lost on reinstall.'**
  String get accountTemporaryBody;

  /// No description provided for @accountLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Google account linked'**
  String get accountLinkedTitle;

  /// No description provided for @accountLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'Your crops, spray tasks, mandi alerts, cart and scans are backed up to your Google account and restore if you reinstall.'**
  String get accountLinkedBody;

  /// No description provided for @accountContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get accountContinueWithGoogle;

  /// No description provided for @accountSignOutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOutButton;

  /// No description provided for @accountLinkSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Google account linked. Your data stays safe with your account.'**
  String get accountLinkSuccessMessage;

  /// No description provided for @accountSwitchSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Switched to your Google account and restored your saved data.'**
  String get accountSwitchSuccessMessage;

  /// No description provided for @accountSignOutSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Signed out. Started a new empty temporary session on this phone.'**
  String get accountSignOutSuccessMessage;

  /// No description provided for @accountCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in was cancelled.'**
  String get accountCancelledMessage;

  /// No description provided for @accountOfflineError.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Connect to the internet and try again.'**
  String get accountOfflineError;

  /// No description provided for @accountPlayServicesError.
  ///
  /// In en, this message translates to:
  /// **'Google Play Services is unavailable or needs an update on this device.'**
  String get accountPlayServicesError;

  /// No description provided for @accountUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete Google sign-in right now. Please try again.'**
  String get accountUnknownError;

  /// No description provided for @accountSwitchDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to this Google account?'**
  String get accountSwitchDialogTitle;

  /// No description provided for @accountSwitchDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This Google account already has FasalGuard data. Switch to it? Anything saved only under this phone\'s temporary session will be left behind.'**
  String get accountSwitchDialogBody;

  /// No description provided for @accountSwitchDialogDataWarning.
  ///
  /// In en, this message translates to:
  /// **'Your current temporary session has {count} saved items (cart, tasks, alerts, orders, or scans).'**
  String accountSwitchDialogDataWarning(int count);

  /// No description provided for @accountSwitchConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get accountSwitchConfirmButton;

  /// No description provided for @accountSignOutDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get accountSignOutDialogTitle;

  /// No description provided for @accountSignOutDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Your data stays in your Google account. This phone will start a new empty session.'**
  String get accountSignOutDialogBody;

  /// No description provided for @accountInfoBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Why link a Google account?'**
  String get accountInfoBackupTitle;

  /// No description provided for @accountInfoBackupPoint1.
  ///
  /// In en, this message translates to:
  /// **'Linking keeps all data already saved in this phone\'s temporary session under your account.'**
  String get accountInfoBackupPoint1;

  /// No description provided for @accountInfoBackupPoint2.
  ///
  /// In en, this message translates to:
  /// **'On a new phone or after reinstalling FasalGuard, signing in with the same Google account brings your data back.'**
  String get accountInfoBackupPoint2;

  /// No description provided for @profileAccountCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & Cloud Backup'**
  String get profileAccountCardTitle;

  /// No description provided for @profileAccountStatusAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Temporary session (not linked)'**
  String get profileAccountStatusAnonymous;

  /// No description provided for @profileAccountStatusGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google account linked'**
  String get profileAccountStatusGoogle;

  /// No description provided for @debugAccountLine.
  ///
  /// In en, this message translates to:
  /// **'Account: {type}'**
  String debugAccountLine(String type);

  /// No description provided for @debugAccountAnonymous.
  ///
  /// In en, this message translates to:
  /// **'anonymous'**
  String get debugAccountAnonymous;

  /// No description provided for @debugAccountGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get debugAccountGoogle;

  /// No description provided for @notificationsChannelSprayName.
  ///
  /// In en, this message translates to:
  /// **'Spray reminders'**
  String get notificationsChannelSprayName;

  /// No description provided for @notificationsChannelSprayDesc.
  ///
  /// In en, this message translates to:
  /// **'Evening-before and window-opening reminders for planned crop sprays'**
  String get notificationsChannelSprayDesc;

  /// No description provided for @notificationsChannelWeatherName.
  ///
  /// In en, this message translates to:
  /// **'Weather and reschedule alerts'**
  String get notificationsChannelWeatherName;

  /// No description provided for @notificationsChannelWeatherDesc.
  ///
  /// In en, this message translates to:
  /// **'Alerts when rain or unsafe weather moves a planned spray'**
  String get notificationsChannelWeatherDesc;

  /// No description provided for @notificationsChannelPriceName.
  ///
  /// In en, this message translates to:
  /// **'Mandi price alerts'**
  String get notificationsChannelPriceName;

  /// No description provided for @notificationsChannelPriceDesc.
  ///
  /// In en, this message translates to:
  /// **'Alerts when a crop reaches your target mandi price'**
  String get notificationsChannelPriceDesc;

  /// No description provided for @notificationsPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on farm alerts?'**
  String get notificationsPermissionTitle;

  /// No description provided for @notificationsPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Get timely reminders before planned sprays, alerts if rain moves a spray, and updates when your target mandi price is reached.'**
  String get notificationsPermissionBody;

  /// No description provided for @notificationsPermissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get notificationsPermissionAllow;

  /// No description provided for @notificationsPermissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notificationsPermissionNotNow;

  /// No description provided for @notificationsPermissionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get notificationsPermissionOpenSettings;

  /// No description provided for @notificationsPermissionStatusGranted.
  ///
  /// In en, this message translates to:
  /// **'Notifications allowed'**
  String get notificationsPermissionStatusGranted;

  /// No description provided for @notificationsPermissionStatusNotAsked.
  ///
  /// In en, this message translates to:
  /// **'Notifications not turned on yet'**
  String get notificationsPermissionStatusNotAsked;

  /// No description provided for @notificationsPermissionStatusDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get notificationsPermissionStatusDenied;

  /// No description provided for @notificationsPermissionStatusPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications blocked in phone settings'**
  String get notificationsPermissionStatusPermanentlyDenied;

  /// No description provided for @notificationsPermissionDeniedHelper.
  ///
  /// In en, this message translates to:
  /// **'All spray, weather, and price updates will still appear here in the in-app inbox. Turn notifications on anytime in Settings.'**
  String get notificationsPermissionDeniedHelper;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationsSettingsTooltip;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get notificationsClearAll;

  /// No description provided for @notificationsClearConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear notifications?'**
  String get notificationsClearConfirmTitle;

  /// No description provided for @notificationsClearConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Remove all messages from your in-app notification inbox?'**
  String get notificationsClearConfirmBody;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Spray reminders, weather reschedule alerts, and price updates will appear here.'**
  String get notificationsEmptySubtitle;

  /// No description provided for @notificationsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get notificationsLoadError;

  /// No description provided for @notificationsUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String notificationsUnreadCount(int count);

  /// No description provided for @notificationsTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notificationsTodayLabel;

  /// No description provided for @notificationsYesterdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get notificationsYesterdayLabel;

  /// No description provided for @notificationsSimulatedTag.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get notificationsSimulatedTag;

  /// No description provided for @notificationsSampleTag.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get notificationsSampleTag;

  /// No description provided for @notificationsReminderEveningTitle.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: spray {subject}'**
  String notificationsReminderEveningTitle(String subject);

  /// No description provided for @notificationsReminderEveningBody.
  ///
  /// In en, this message translates to:
  /// **'Planned for {windowLabel}. Open FasalGuard to check forecast and steps.'**
  String notificationsReminderEveningBody(String windowLabel);

  /// No description provided for @notificationsReminderTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray window opens at {time} today'**
  String notificationsReminderTodayTitle(String time);

  /// No description provided for @notificationsReminderTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Planned for {subject}. Check FasalGuard before mixing.'**
  String notificationsReminderTodayBody(String subject);

  /// No description provided for @notificationsWindowMorning.
  ///
  /// In en, this message translates to:
  /// **'morning'**
  String get notificationsWindowMorning;

  /// No description provided for @notificationsWindowEvening.
  ///
  /// In en, this message translates to:
  /// **'evening'**
  String get notificationsWindowEvening;

  /// No description provided for @notificationsRescheduleSimTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated rain: spray moved'**
  String get notificationsRescheduleSimTitle;

  /// No description provided for @notificationsRescheduleRealTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather moved your spray'**
  String get notificationsRescheduleRealTitle;

  /// No description provided for @notificationsRescheduleSingleBody.
  ///
  /// In en, this message translates to:
  /// **'{crop} spray moved from {oldDate} to {newDate} ({reason}).'**
  String notificationsRescheduleSingleBody(
    String crop,
    String oldDate,
    String newDate,
    String reason,
  );

  /// No description provided for @notificationsRescheduleBatchSimTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated rain: {count} sprays moved'**
  String notificationsRescheduleBatchSimTitle(int count);

  /// No description provided for @notificationsRescheduleBatchRealTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} sprays rescheduled'**
  String notificationsRescheduleBatchRealTitle(int count);

  /// No description provided for @notificationsRescheduleBatchEntry.
  ///
  /// In en, this message translates to:
  /// **'{crop}: {oldDate} → {newDate}'**
  String notificationsRescheduleBatchEntry(
    String crop,
    String oldDate,
    String newDate,
  );

  /// No description provided for @notificationsAttentionSimTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated rain: spray needs attention'**
  String get notificationsAttentionSimTitle;

  /// No description provided for @notificationsAttentionRealTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray needs your attention'**
  String get notificationsAttentionRealTitle;

  /// No description provided for @notificationsAttentionSingleBody.
  ///
  /// In en, this message translates to:
  /// **'{crop} spray on {oldDate} needs your attention ({reason}).'**
  String notificationsAttentionSingleBody(
    String crop,
    String oldDate,
    String reason,
  );

  /// No description provided for @notificationsAttentionBatchBody.
  ///
  /// In en, this message translates to:
  /// **'{count} planned sprays need your attention ({reason}).'**
  String notificationsAttentionBatchBody(int count, String reason);

  /// No description provided for @notificationsPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'{crop} price target reached'**
  String notificationsPriceTitle(String crop);

  /// No description provided for @notificationsPriceSimTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated price alert: {crop}'**
  String notificationsPriceSimTitle(String crop);

  /// No description provided for @notificationsPriceBody.
  ///
  /// In en, this message translates to:
  /// **'{crop} in {city} reached {price} ({source}, {date})'**
  String notificationsPriceBody(
    String crop,
    String city,
    String price,
    String source,
    String date,
  );

  /// No description provided for @notificationsPriceSourceSample.
  ///
  /// In en, this message translates to:
  /// **'sample data'**
  String get notificationsPriceSourceSample;

  /// No description provided for @notificationsPriceSourceSimulated.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get notificationsPriceSourceSimulated;

  /// No description provided for @notificationsSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationsSettingsTitle;

  /// No description provided for @notificationsMasterToggle.
  ///
  /// In en, this message translates to:
  /// **'All notifications'**
  String get notificationsMasterToggle;

  /// No description provided for @notificationsMasterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off to pause all reminders and alerts on this phone'**
  String get notificationsMasterSubtitle;

  /// No description provided for @notificationsCategoriesHeading.
  ///
  /// In en, this message translates to:
  /// **'Notification types'**
  String get notificationsCategoriesHeading;

  /// No description provided for @notificationsSprayTimingHeading.
  ///
  /// In en, this message translates to:
  /// **'Spray reminder timing'**
  String get notificationsSprayTimingHeading;

  /// No description provided for @notificationsTimingOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notificationsTimingOff;

  /// No description provided for @notificationsTimingMorningOnly.
  ///
  /// In en, this message translates to:
  /// **'Morning only (30 min before)'**
  String get notificationsTimingMorningOnly;

  /// No description provided for @notificationsTimingEveningAndMorning.
  ///
  /// In en, this message translates to:
  /// **'Evening before + morning'**
  String get notificationsTimingEveningAndMorning;

  /// No description provided for @notificationsSendTestButton.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get notificationsSendTestButton;

  /// No description provided for @notificationsTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test notification'**
  String get notificationsTestTitle;

  /// No description provided for @notificationsTestBody.
  ///
  /// In en, this message translates to:
  /// **'This is a sample FasalGuard notification to confirm sound and alerts work on your phone.'**
  String get notificationsTestBody;

  /// No description provided for @notificationsTestSentSnack.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent'**
  String get notificationsTestSentSnack;

  /// No description provided for @notificationsBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Reliable background alerts (Oppo / Realme)'**
  String get notificationsBatteryTitle;

  /// No description provided for @notificationsBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Some phones pause scheduled alerts when battery saver is strict. Allow auto-launch and unrestricted battery for FasalGuard in App settings.'**
  String get notificationsBatteryBody;

  /// No description provided for @notificationsOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get notificationsOpenAppSettings;

  /// No description provided for @profileNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications & alerts'**
  String get profileNotificationsTitle;

  /// No description provided for @profileNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View inbox, channels, and reminder timing'**
  String get profileNotificationsSubtitle;

  /// No description provided for @profileDefaultFarmerName.
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get profileDefaultFarmerName;

  /// No description provided for @profileEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No farm profile yet'**
  String get profileEmptyTitle;

  /// No description provided for @profileEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your city, land size, and crops to get local weather, mandi, and spray advice.'**
  String get profileEmptySubtitle;

  /// No description provided for @profileAddProfileCta.
  ///
  /// In en, this message translates to:
  /// **'Set up farm profile'**
  String get profileAddProfileCta;

  /// No description provided for @profileEditProfileCta.
  ///
  /// In en, this message translates to:
  /// **'Edit farm details'**
  String get profileEditProfileCta;

  /// No description provided for @profileFarmSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Farm profile'**
  String get profileFarmSectionTitle;

  /// No description provided for @profileEditSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit farm profile'**
  String get profileEditSheetTitle;

  /// No description provided for @profileSaveChangesCta.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get profileSaveChangesCta;

  /// No description provided for @profileSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Farm profile updated'**
  String get profileSavedSnack;

  /// No description provided for @profileSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save farm profile right now. Please try again.'**
  String get profileSaveError;

  /// No description provided for @profileCropsRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Select at least one crop'**
  String get profileCropsRequiredError;

  /// No description provided for @profileCityRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Select a city'**
  String get profileCityRequiredError;

  /// No description provided for @profileAcresValue.
  ///
  /// In en, this message translates to:
  /// **'{acres} acres'**
  String profileAcresValue(String acres);

  /// No description provided for @profileQuickLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & preferences'**
  String get profileQuickLinksTitle;

  /// No description provided for @profileVoiceSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice assistant settings'**
  String get profileVoiceSettingsTitle;

  /// No description provided for @profileVoiceSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Silence pause, auto-speak, speed, and voice quality'**
  String get profileVoiceSettingsSubtitle;

  /// No description provided for @profileLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get profileLanguageTitle;

  /// No description provided for @profileAboutDataTitle.
  ///
  /// In en, this message translates to:
  /// **'About this app\'s data'**
  String get profileAboutDataTitle;

  /// No description provided for @profileAboutDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See what is live, cached, sample, or simulated'**
  String get profileAboutDataSubtitle;

  /// No description provided for @profileVersionFooter.
  ///
  /// In en, this message translates to:
  /// **'Version {version} (Build {build})'**
  String profileVersionFooter(String version, String build);

  /// No description provided for @profilePlanSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan & subscription'**
  String get profilePlanSectionTitle;

  /// No description provided for @profilePlanFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get profilePlanFreeTitle;

  /// No description provided for @profilePlanProTitle.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get profilePlanProTitle;

  /// No description provided for @profilePlanProDemoLabel.
  ///
  /// In en, this message translates to:
  /// **'Pro (demo, no payment)'**
  String get profilePlanProDemoLabel;

  /// No description provided for @profilePlanActiveChip.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get profilePlanActiveChip;

  /// No description provided for @profilePlanFreeRule.
  ///
  /// In en, this message translates to:
  /// **'{limit} Crop Doctor scans per month'**
  String profilePlanFreeRule(int limit);

  /// No description provided for @profilePlanProRule.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Crop Doctor scans'**
  String get profilePlanProRule;

  /// No description provided for @profilePlanProPricePlanned.
  ///
  /// In en, this message translates to:
  /// **'Rs {price} per month (planned)'**
  String profilePlanProPricePlanned(int price);

  /// No description provided for @profilePlanUsageLine.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} scans used'**
  String profilePlanUsageLine(int used, int limit);

  /// No description provided for @profilePlanDemoUsageLine.
  ///
  /// In en, this message translates to:
  /// **'{used} scans used this month'**
  String profilePlanDemoUsageLine(int used);

  /// No description provided for @profilePlanUpgradeCta.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro / Try Free'**
  String get profilePlanUpgradeCta;

  /// No description provided for @profilePlanManageCta.
  ///
  /// In en, this message translates to:
  /// **'Manage plan'**
  String get profilePlanManageCta;

  /// No description provided for @profilePlanDemoSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'FasalGuard Pro'**
  String get profilePlanDemoSheetTitle;

  /// No description provided for @profilePlanDemoSheetNotice.
  ///
  /// In en, this message translates to:
  /// **'Or enable local Pro trial on this phone without payment (Cloud Pro unlocks only after WhatsApp verification).'**
  String get profilePlanDemoSheetNotice;

  /// No description provided for @profilePlanDemoTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on Pro (demo)'**
  String get profilePlanDemoTurnOn;

  /// No description provided for @profilePlanDemoTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off demo Pro'**
  String get profilePlanDemoTurnOff;

  /// No description provided for @profilePlanCloudProActiveNote.
  ///
  /// In en, this message translates to:
  /// **'Your account has an active Cloud Pro plan. No changes are needed here.'**
  String get profilePlanCloudProActiveNote;

  /// No description provided for @cropDoctorDemoProUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Pro (demo, no payment): Unlimited scans'**
  String get cropDoctorDemoProUnlimited;

  /// No description provided for @aboutDataTitle.
  ///
  /// In en, this message translates to:
  /// **'About this app\'s data'**
  String get aboutDataTitle;

  /// No description provided for @aboutDataIntro.
  ///
  /// In en, this message translates to:
  /// **'FasalGuard keeps live data separate from sample and simulated items so you always know what is real.'**
  String get aboutDataIntro;

  /// No description provided for @aboutDataWeatherTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather forecast'**
  String get aboutDataWeatherTitle;

  /// No description provided for @aboutDataWeatherDesc.
  ///
  /// In en, this message translates to:
  /// **'Live 7-day forecast fetched from Open-Meteo using your city coordinates. No personal info is sent.'**
  String get aboutDataWeatherDesc;

  /// No description provided for @aboutDataWeatherLive.
  ///
  /// In en, this message translates to:
  /// **'Live from Open-Meteo • Updated {time}'**
  String aboutDataWeatherLive(String time);

  /// No description provided for @aboutDataWeatherCached.
  ///
  /// In en, this message translates to:
  /// **'Offline copy from Open-Meteo • Last updated {time}'**
  String aboutDataWeatherCached(String time);

  /// No description provided for @aboutDataWeatherLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking live Open-Meteo forecast...'**
  String get aboutDataWeatherLoading;

  /// No description provided for @aboutDataWeatherUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Weather unavailable right now (no recent offline copy within 6 hours).'**
  String get aboutDataWeatherUnavailable;

  /// No description provided for @aboutDataMandiTitle.
  ///
  /// In en, this message translates to:
  /// **'Mandi rates & Sell advisor'**
  String get aboutDataMandiTitle;

  /// No description provided for @aboutDataMandiDesc.
  ///
  /// In en, this message translates to:
  /// **'Prices are entered by an admin or imported with a named source and date. Older background history may include sample data.'**
  String get aboutDataMandiDesc;

  /// No description provided for @aboutDataMandiRecorded.
  ///
  /// In en, this message translates to:
  /// **'Latest ({crop}, {city}): {price} on {date} • Source: {source}'**
  String aboutDataMandiRecorded(
    String crop,
    String city,
    String price,
    String date,
    String source,
  );

  /// No description provided for @aboutDataMandiSampleHistoryNote.
  ///
  /// In en, this message translates to:
  /// **'Current chart history includes sample archive points.'**
  String get aboutDataMandiSampleHistoryNote;

  /// No description provided for @aboutDataMandiNoPrice.
  ///
  /// In en, this message translates to:
  /// **'No price recorded for {crop} in {city}.'**
  String aboutDataMandiNoPrice(String crop, String city);

  /// No description provided for @aboutDataMandiLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking latest mandi records...'**
  String get aboutDataMandiLoading;

  /// No description provided for @aboutDataSourceSample.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get aboutDataSourceSample;

  /// No description provided for @aboutDataCatalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop & treatment catalogue'**
  String get aboutDataCatalogTitle;

  /// No description provided for @aboutDataCatalogDesc.
  ///
  /// In en, this message translates to:
  /// **'Products, diseases, and treatments load from Cloud Firestore, an offline copy, or the bundled sample catalogue.'**
  String get aboutDataCatalogDesc;

  /// No description provided for @aboutDataCatalogVerifiedCount.
  ///
  /// In en, this message translates to:
  /// **'Expert-verified treatments: {verified} of {total}'**
  String aboutDataCatalogVerifiedCount(int verified, int total);

  /// No description provided for @aboutDataCatalogUnverifiedNote.
  ///
  /// In en, this message translates to:
  /// **'Dosages not marked expert-verified must be confirmed with an agri expert before use.'**
  String get aboutDataCatalogUnverifiedNote;

  /// No description provided for @aboutDataStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Agri-store & orders'**
  String get aboutDataStoreTitle;

  /// No description provided for @aboutDataStoreDesc.
  ///
  /// In en, this message translates to:
  /// **'Orders are simulated Cash-on-Delivery previews. No payment is charged and nothing is delivered.'**
  String get aboutDataStoreDesc;

  /// No description provided for @aboutDataAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice assistant & Crop Doctor'**
  String get aboutDataAiTitle;

  /// No description provided for @aboutDataAiDesc.
  ///
  /// In en, this message translates to:
  /// **'Voice questions and leaf photos go to Google AI for analysis. Audio recordings are temporary and deleted right after the turn.'**
  String get aboutDataAiDesc;

  /// No description provided for @aboutDataAiBetterVoiceOn.
  ///
  /// In en, this message translates to:
  /// **'Better (online) Urdu voice is on: reply text is sent to Google to speak it.'**
  String get aboutDataAiBetterVoiceOn;

  /// No description provided for @aboutDataAiBetterVoiceOff.
  ///
  /// In en, this message translates to:
  /// **'Phone voice is active: spoken audio runs on your device without sending reply text online.'**
  String get aboutDataAiBetterVoiceOff;

  /// No description provided for @aboutDataAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account, login & plan'**
  String get aboutDataAccountTitle;

  /// No description provided for @aboutDataAccountDesc.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google during setup or later in Account to back up and sync your cloud profile and saved items, or continue as a guest on this device.'**
  String get aboutDataAccountDesc;

  /// No description provided for @aboutDataAccountGoogle.
  ///
  /// In en, this message translates to:
  /// **'Account backup: Google account linked'**
  String get aboutDataAccountGoogle;

  /// No description provided for @aboutDataAccountAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Account backup: Temporary session on this phone only'**
  String get aboutDataAccountAnonymous;

  /// No description provided for @aboutDataStatusPlanLine.
  ///
  /// In en, this message translates to:
  /// **'Current plan: {planLabel}'**
  String aboutDataStatusPlanLine(String planLabel);

  /// No description provided for @adminDemoControlsTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo controls'**
  String get adminDemoControlsTitle;

  /// No description provided for @adminDemoControlsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Admin-only simulation tools for testing weather auto-reschedule, price spike alerts, and notifications away from farmer screens.'**
  String get adminDemoControlsSubtitle;

  /// No description provided for @adminDemoRainTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulate rain in forecast'**
  String get adminDemoRainTitle;

  /// No description provided for @adminDemoRainBody.
  ///
  /// In en, this message translates to:
  /// **'Applies an in-memory heavy rain overlay to the chosen day and evaluates Spray Scheduler auto-reschedule.'**
  String get adminDemoRainBody;

  /// No description provided for @adminDemoRainNoForecast.
  ///
  /// In en, this message translates to:
  /// **'Live weather forecast is unavailable right now; refresh weather before simulating rain.'**
  String get adminDemoRainNoForecast;

  /// No description provided for @adminDemoRainClearedSnack.
  ///
  /// In en, this message translates to:
  /// **'Simulated rain cleared.'**
  String get adminDemoRainClearedSnack;

  /// No description provided for @adminDemoPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulate mandi price spike'**
  String get adminDemoPriceTitle;

  /// No description provided for @adminDemoPriceBody.
  ///
  /// In en, this message translates to:
  /// **'Applies an in-memory simulated price hit for a crop and market and evaluates saved price alerts.'**
  String get adminDemoPriceBody;

  /// No description provided for @adminDemoPriceAppliedSnack.
  ///
  /// In en, this message translates to:
  /// **'Simulated price spike applied for {crop} in {city}.'**
  String adminDemoPriceAppliedSnack(String crop, String city);

  /// No description provided for @adminDemoPriceClearedSnack.
  ///
  /// In en, this message translates to:
  /// **'Simulated price spike cleared.'**
  String get adminDemoPriceClearedSnack;

  /// No description provided for @adminDemoNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Test notification'**
  String get adminDemoNotifTitle;

  /// No description provided for @adminDemoNotifBody.
  ///
  /// In en, this message translates to:
  /// **'Sends one sample notification to test alert sound and in-app inbox delivery on this device.'**
  String get adminDemoNotifBody;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// No description provided for @homeGreetingMorningName.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String homeGreetingMorningName(String name);

  /// No description provided for @homeGreetingAfternoonName.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String homeGreetingAfternoonName(String name);

  /// No description provided for @homeGreetingEveningName.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String homeGreetingEveningName(String name);

  /// No description provided for @homeTodaysFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s focus'**
  String get homeTodaysFocusTitle;

  /// No description provided for @homeFocusPriceAlertBadge.
  ///
  /// In en, this message translates to:
  /// **'Price alert'**
  String get homeFocusPriceAlertBadge;

  /// No description provided for @homeFocusPriceTargetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Target reached for {crop} in {city}. Review Sell-Time Advisor.'**
  String homeFocusPriceTargetSubtitle(String crop, String city);

  /// No description provided for @homeFocusNeedsAttentionBadge.
  ///
  /// In en, this message translates to:
  /// **'Action needed'**
  String get homeFocusNeedsAttentionBadge;

  /// No description provided for @homeFocusSprayTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray planned today: {crop}'**
  String homeFocusSprayTodayTitle(String crop);

  /// No description provided for @homeFocusSprayTomorrowTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray planned tomorrow: {crop}'**
  String homeFocusSprayTomorrowTitle(String crop);

  /// No description provided for @homeFocusSpraySubtitle.
  ///
  /// In en, this message translates to:
  /// **'{window} • Tap to open scheduler'**
  String homeFocusSpraySubtitle(String window);

  /// No description provided for @homeFocusNeedsAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Spray needs attention: {crop}'**
  String homeFocusNeedsAttentionTitle(String crop);

  /// No description provided for @homeFocusNeedsAttentionBody.
  ///
  /// In en, this message translates to:
  /// **'Weather or schedule changed. Review a safe spray window.'**
  String get homeFocusNeedsAttentionBody;

  /// No description provided for @homeFocusWeatherWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather advisory'**
  String get homeFocusWeatherWarningTitle;

  /// No description provided for @homeFocusWeatherWarningCta.
  ///
  /// In en, this message translates to:
  /// **'View schedule'**
  String get homeFocusWeatherWarningCta;

  /// No description provided for @homeFocusAllClearTitle.
  ///
  /// In en, this message translates to:
  /// **'All clear for today'**
  String get homeFocusAllClearTitle;

  /// No description provided for @homeFocusAllClearBody.
  ///
  /// In en, this message translates to:
  /// **'No urgent alerts. Tap Crop Doctor to check a leaf photo.'**
  String get homeFocusAllClearBody;

  /// No description provided for @homeFocusAllClearCta.
  ///
  /// In en, this message translates to:
  /// **'Scan crop'**
  String get homeFocusAllClearCta;

  /// No description provided for @homeQuickStore.
  ///
  /// In en, this message translates to:
  /// **'Agri-Store'**
  String get homeQuickStore;

  /// No description provided for @homeSeeAllAction.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAllAction;

  /// No description provided for @homeAddCropsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your crops'**
  String get homeAddCropsTitle;

  /// No description provided for @homeAddCropsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select wheat, cotton, rice, or other crops for tailored crop health and mandi updates.'**
  String get homeAddCropsSubtitle;

  /// No description provided for @homeAddCropsCta.
  ///
  /// In en, this message translates to:
  /// **'Choose crops'**
  String get homeAddCropsCta;

  /// No description provided for @homeCropStatusNextSpray.
  ///
  /// In en, this message translates to:
  /// **'Spray {date}'**
  String homeCropStatusNextSpray(String date);

  /// No description provided for @homeMandiSnapshotTitle.
  ///
  /// In en, this message translates to:
  /// **'Mandi snapshot'**
  String get homeMandiSnapshotTitle;

  /// No description provided for @homeMandiOpenAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Open advisor'**
  String get homeMandiOpenAdvisor;

  /// No description provided for @homeMandiNoChange.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get homeMandiNoChange;

  /// No description provided for @homeAlertsViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get homeAlertsViewAll;

  /// No description provided for @homeQuickScanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Leaf photo care'**
  String get homeQuickScanSubtitle;

  /// No description provided for @homeQuickVoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask in Urdu or EN'**
  String get homeQuickVoiceSubtitle;

  /// No description provided for @productPackIllustrationCaption.
  ///
  /// In en, this message translates to:
  /// **'Pack illustration, not an actual photo.'**
  String get productPackIllustrationCaption;

  /// No description provided for @paymentJazzCashTitle.
  ///
  /// In en, this message translates to:
  /// **'JazzCash'**
  String get paymentJazzCashTitle;

  /// No description provided for @paymentJazzCashDesc.
  ///
  /// In en, this message translates to:
  /// **'Transfer to merchant account & send screenshot on WhatsApp'**
  String get paymentJazzCashDesc;

  /// No description provided for @paymentEasyPaisaTitle.
  ///
  /// In en, this message translates to:
  /// **'EasyPaisa'**
  String get paymentEasyPaisaTitle;

  /// No description provided for @paymentEasyPaisaDesc.
  ///
  /// In en, this message translates to:
  /// **'Transfer to merchant account & send screenshot on WhatsApp'**
  String get paymentEasyPaisaDesc;

  /// No description provided for @paymentSendToAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Send order total to this account'**
  String get paymentSendToAccountHint;

  /// No description provided for @paymentAccountTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Account Title'**
  String get paymentAccountTitleLabel;

  /// No description provided for @paymentAccountNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Account Number'**
  String get paymentAccountNumberLabel;

  /// No description provided for @paymentCopyNumberButton.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get paymentCopyNumberButton;

  /// No description provided for @paymentAccountCopied.
  ///
  /// In en, this message translates to:
  /// **'Account number copied: {number}'**
  String paymentAccountCopied(String number);

  /// No description provided for @paymentWhatsAppInstruction.
  ///
  /// In en, this message translates to:
  /// **'After payment, send your screenshot on WhatsApp ({whatsapp}) for approval.'**
  String paymentWhatsAppInstruction(String whatsapp);

  /// No description provided for @paymentSendWhatsAppButton.
  ///
  /// In en, this message translates to:
  /// **'Send Screenshot on WhatsApp'**
  String get paymentSendWhatsAppButton;

  /// No description provided for @paymentWhatsAppOpenError.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp could not open. Send screenshot to {whatsapp}.'**
  String paymentWhatsAppOpenError(String whatsapp);

  /// No description provided for @cartPlaceOrderWalletCta.
  ///
  /// In en, this message translates to:
  /// **'Place Order ({method})'**
  String cartPlaceOrderWalletCta(String method);

  /// No description provided for @paymentConfirmWalletLine.
  ///
  /// In en, this message translates to:
  /// **'Transfer {amount} to {method} ({number}) and send the screenshot on WhatsApp after placing this order.'**
  String paymentConfirmWalletLine(String amount, String method, String number);

  /// No description provided for @paymentStatusPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Pending Verification'**
  String get paymentStatusPendingTitle;

  /// No description provided for @paymentStatusPendingBody.
  ///
  /// In en, this message translates to:
  /// **'Send your payment screenshot on WhatsApp. Your order will pack as soon as an admin approves it.'**
  String get paymentStatusPendingBody;

  /// No description provided for @paymentStatusApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Verified & Approved'**
  String get paymentStatusApprovedTitle;

  /// No description provided for @paymentStatusRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Verification Issue'**
  String get paymentStatusRejectedTitle;

  /// No description provided for @paymentStatusRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Please check the admin note below and resend a clear screenshot on WhatsApp.'**
  String get paymentStatusRejectedBody;

  /// No description provided for @orderAdminNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Update from Admin'**
  String get orderAdminNoteLabel;

  /// No description provided for @orderRefreshStatusTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get orderRefreshStatusTooltip;

  /// No description provided for @adminPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Payment Approvals'**
  String get adminPaymentsTitle;

  /// No description provided for @adminPaymentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify JazzCash and EasyPaisa screenshots sent via WhatsApp, add an update note, and approve or advance delivery.'**
  String get adminPaymentsSubtitle;

  /// No description provided for @adminPaymentsRefreshButton.
  ///
  /// In en, this message translates to:
  /// **'Refresh Orders'**
  String get adminPaymentsRefreshButton;

  /// No description provided for @adminPaymentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No JazzCash or EasyPaisa orders awaiting verification yet.'**
  String get adminPaymentsEmpty;

  /// No description provided for @adminPaymentsNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Update message for farmer (optional)'**
  String get adminPaymentsNoteLabel;

  /// No description provided for @adminPaymentsApprovePackButton.
  ///
  /// In en, this message translates to:
  /// **'Approve & Pack'**
  String get adminPaymentsApprovePackButton;

  /// No description provided for @adminPaymentsApproveProButton.
  ///
  /// In en, this message translates to:
  /// **'Approve Pro Plan'**
  String get adminPaymentsApproveProButton;

  /// No description provided for @adminPaymentsProTag.
  ///
  /// In en, this message translates to:
  /// **'Pro Plan Subscription'**
  String get adminPaymentsProTag;

  /// No description provided for @adminPaymentsRejectButton.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminPaymentsRejectButton;

  /// No description provided for @adminPaymentsAdvanceButton.
  ///
  /// In en, this message translates to:
  /// **'Advance Step'**
  String get adminPaymentsAdvanceButton;

  /// No description provided for @adminPaymentsUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Updated payment status for {orderId}.'**
  String adminPaymentsUpdatedSnack(String orderId);

  /// No description provided for @proPaymentSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay via JazzCash or EasyPaisa'**
  String get proPaymentSectionTitle;

  /// No description provided for @proPaymentSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a wallet to unlock Cloud Pro after sending your screenshot on WhatsApp.'**
  String get proPaymentSectionSubtitle;

  /// No description provided for @proRequestWhatsAppCta.
  ///
  /// In en, this message translates to:
  /// **'Request Pro & Send Screenshot on WhatsApp'**
  String get proRequestWhatsAppCta;

  /// No description provided for @proResendWhatsAppShort.
  ///
  /// In en, this message translates to:
  /// **'Send WhatsApp'**
  String get proResendWhatsAppShort;

  /// No description provided for @proPaymentSubmitError.
  ///
  /// In en, this message translates to:
  /// **'Could not submit Pro payment request right now. Check your connection and try again.'**
  String get proPaymentSubmitError;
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
