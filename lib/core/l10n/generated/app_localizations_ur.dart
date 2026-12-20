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
  String get statusHealthy => 'صحت مند';

  @override
  String get statusAttention => 'توجہ درکار';

  @override
  String get statusWarning => 'انتباہ';

  @override
  String get sponsoredPartner => 'تصدیق شدہ اسپانسر پارٹنر';

  @override
  String get demoDataBadge => 'مارکیٹ ریفرنس';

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
  String get loginTitle => 'فصل گارڈ میں سائن ان کریں';

  @override
  String get loginSubtitle =>
      'اپنے کھیت کی تفصیل، فصل اسکین، اسپرے پلان اور الرٹس محفوظ رکھنے کے لیے گوگل سے سائن ان کریں۔';

  @override
  String get loginBenefitBackup =>
      'نیا فون یا ایپ دوبارہ انسٹال کرنے پر ڈیٹا محفوظ';

  @override
  String get loginBenefitRestore => 'اپنا پرانا اکاؤنٹ ایک ٹیپ میں واپس پائیں';

  @override
  String get loginPrivacyNote =>
      'آپ کا ای میل نجی رہتا ہے اور کسی اور کو نہیں دکھایا جاتا۔';

  @override
  String get loginContinueGuest => 'بطور مہمان جاری رکھیں';

  @override
  String get loginGuestHint =>
      'مہمان کا ڈیٹا صرف اس فون پر رہے گا جب تک آپ پروفائل میں گوگل لنک نہ کریں۔';

  @override
  String get phoneNumberHint => '3001234567';

  @override
  String get phoneErrorInvalidPrefix =>
      'موبائل نمبر 3 یا 03 سے شروع ہونا چاہیے';

  @override
  String get phoneErrorTooShort => 'موبائل نمبر نامکمل ہے (10 ہندسے درج کریں)';

  @override
  String get phoneErrorTooLong => 'موبائل نمبر بہت لمبا ہے';

  @override
  String get cartPhoneOptionalHint => 'ڈلیوری رابطے کے لیے (اختیاری)';

  @override
  String get farmSetupTitle => 'کھیت کی تفصیلات';

  @override
  String get farmSetupSubtitle =>
      'بہتر مشورے کے لیے اپنی زمین اور فصل کی تفصیل درج کریں';

  @override
  String get fullNameLabel => 'کسان کا نام';

  @override
  String get fullNameHint => 'مثال: محمد علی';

  @override
  String get fullNameError => 'نام 2 سے 60 حروف کے درمیان درج کریں';

  @override
  String get cityLabel => 'شہر / ضلع';

  @override
  String get cityHint => 'اپنا شہر منتخب کریں';

  @override
  String get landSizeLabel => 'زمین کا رقبہ (ایکڑ)';

  @override
  String get landSizeError => 'رقبہ 0.5 سے 500 ایکڑ کے درمیان درج کریں';

  @override
  String get cropsLabel => 'موجودہ فصلیں (کم از کم 1 منتخب کریں)';

  @override
  String get cropWheat => 'گندم';

  @override
  String get cropRice => 'چاول';

  @override
  String get cropCotton => 'کپاس';

  @override
  String get cropSugarcane => 'گنا';

  @override
  String get cropMaize => 'مکئی';

  @override
  String get saveAndContinueLabel => 'محفوظ کریں اور آگے بڑھیں';

  @override
  String get resetOnboardingLabel => 'آن بورڈنگ ری سیٹ کریں';

  @override
  String get navHome => 'ہوم';

  @override
  String get navCropDoctor => 'ڈاکٹر';

  @override
  String get navMandi => 'منڈی';

  @override
  String get navStore => 'اسٹور';

  @override
  String get navProfile => 'پروفائل';

  @override
  String get cropDoctorFullTitle => 'فصل ڈاکٹر';

  @override
  String get mandiRatesTitle => 'منڈی ریٹ';

  @override
  String get agriStoreTitle => 'زرعی اسٹور';

  @override
  String get farmerProfileTitle => 'میری پروفائل';

  @override
  String get voiceAssistantLabel => 'آواز سے مدد';

  @override
  String comingInModule(int module) {
    return 'ماڈیول $module میں دستیاب ہوگا';
  }

  @override
  String greetingFirstName(String name) {
    return 'السلام علیکم، $name';
  }

  @override
  String get todayLabel => 'آج';

  @override
  String get fiveDayForecastTitle => '5 دن کا موسم';

  @override
  String get weatherRainChanceLabel => 'بارش';

  @override
  String get weatherWindLabel => 'ہوا';

  @override
  String get weatherHumidityLabel => 'نمی';

  @override
  String weatherLastUpdatedOffline(String time) {
    return 'آخری اپڈیٹ $time (آف لائن)';
  }

  @override
  String get weatherUnavailableTitle =>
      'موسم دستیاب نہیں۔ اپنا انٹرنیٹ کنکشن چیک کریں۔';

  @override
  String get weatherTimeoutTitle =>
      'موسم کی معلومات میں تاخیر ہو رہی ہے۔ دوبارہ کوشش کریں۔';

  @override
  String get retryLabel => 'دوبارہ کوشش کریں';

  @override
  String get weatherClear => 'صاف آسمان';

  @override
  String get weatherPartlyCloudy => 'جزوی ابر آلود';

  @override
  String get weatherCloudy => 'ابر آلود';

  @override
  String get weatherFog => 'دھند';

  @override
  String get weatherDrizzle => 'ہلکی بوندا باندی';

  @override
  String get weatherRain => 'بارش';

  @override
  String get weatherHeavyRain => 'تیز بارش';

  @override
  String get weatherThunderstorm => 'آندھی اور گرج چمک';

  @override
  String get weatherSnow => 'برف باری';

  @override
  String get weatherUnknown => 'نامعلوم موسم';

  @override
  String get spraySafeMorning =>
      'آج اسپرے محفوظ ہے (بہترین وقت صبح 6 تا 10 بجے)';

  @override
  String get spraySafeEvening =>
      'آج اسپرے محفوظ ہے (بہترین وقت شام 4 تا 7 بجے)';

  @override
  String sprayCautionPrefix(String reasons) {
    return 'احتیاط کریں: $reasons';
  }

  @override
  String sprayAvoidRain(String day) {
    return '$day کو بارش متوقع ہے: اسپرے نہ کریں';
  }

  @override
  String sprayAvoidGeneral(String reasons) {
    return 'آج اسپرے نہ کریں: $reasons';
  }

  @override
  String get sprayReasonRain => 'بارش کا امکان';

  @override
  String get sprayReasonWind => 'تیز ہوا';

  @override
  String get sprayReasonHeat => 'تیز گرمی';

  @override
  String get sprayReasonNoData => 'گھنٹوں کا موسم دستیاب نہیں';

  @override
  String get weekdayMonShort => 'پیر';

  @override
  String get weekdayTueShort => 'منگل';

  @override
  String get weekdayWedShort => 'بدھ';

  @override
  String get weekdayThuShort => 'جمعرات';

  @override
  String get weekdayFriShort => 'جمعہ';

  @override
  String get weekdaySatShort => 'ہفتہ';

  @override
  String get weekdaySunShort => 'اتوار';

  @override
  String get weekdayMonFull => 'پیر';

  @override
  String get weekdayTueFull => 'منگل';

  @override
  String get weekdayWedFull => 'بدھ';

  @override
  String get weekdayThuFull => 'جمعرات';

  @override
  String get weekdayFriFull => 'جمعہ';

  @override
  String get weekdaySatFull => 'ہفتہ';

  @override
  String get weekdaySunFull => 'اتوار';

  @override
  String get myCropsTitle => 'میری فصلیں';

  @override
  String get noScansYet => 'ابھی کوئی معائنہ نہیں';

  @override
  String get agentAlertsTitle => 'ایجنٹ الرٹس';

  @override
  String rainAlertBody(String day, int prob) {
    return '$day کو بارش کا امکان ($prob%): اس دن اسپرے نہ کریں';
  }

  @override
  String get noAlertsBody =>
      'اس وقت کوئی الرٹ نہیں۔ فصل گارڈ موسم پر نظر رکھے ہوئے ہے۔';

  @override
  String get quickActionsTitle => 'فوری کام';

  @override
  String get actionScanLeaf => 'پتہ اسکین کریں';

  @override
  String get actionMandiRates => 'منڈی ریٹ';

  @override
  String get actionSpraySchedule => 'اسپرے شیڈول';

  @override
  String get actionVoiceAssistant => 'آواز سے پوچھیں';

  @override
  String pricePkr(String amount) {
    return 'روپے $amount';
  }

  @override
  String get storeDemoStrip => 'کیش آن ڈیلیوری ایگری اسٹور';

  @override
  String get orderDemoTracking => 'آرڈر اسٹیٹس ٹریکنگ';

  @override
  String get storeSearchHint => 'دوائیں، کھاد، بیج یا اجزاء تلاش کریں...';

  @override
  String get storeCategoryAll => 'سب';

  @override
  String get storeCategoryPesticides => 'زرعی دوائیں';

  @override
  String get storeCategoryFertilizers => 'کھادیں';

  @override
  String get storeCategorySeeds => 'بیج';

  @override
  String get storeForMyCrops => 'میری فصلوں کے لیے';

  @override
  String get storeSortLabel => 'ترتیب';

  @override
  String get storeSortRelevance => 'موزوں ترین';

  @override
  String get storeSortPriceLowHigh => 'قیمت: کم سے زیادہ';

  @override
  String get storeSortPriceHighLow => 'قیمت: زیادہ سے کم';

  @override
  String get storeSortRating => 'بہترین ریٹنگ';

  @override
  String get storeFeaturedPartners => 'نمایاں پارٹنرز';

  @override
  String get storeAddButton => 'شامل کریں';

  @override
  String get storeOutOfStock => 'اسٹاک ختم';

  @override
  String get storeEmptyTitle => 'کوئی پراڈکٹ نہیں ملا';

  @override
  String get storeClearFilters => 'فلٹر صاف کریں';

  @override
  String get storeLoadError => 'اسٹور کی فہرست لوڈ نہیں ہو سکی۔';

  @override
  String get storeCartAdded => 'کارٹ میں شامل ہو گیا';

  @override
  String get storeMaxQtyReached => 'فی آئٹم زیادہ سے زیادہ 10 کی اجازت ہے';

  @override
  String get storeCartTooltip => 'کارٹ';

  @override
  String get storeMyOrdersTooltip => 'میرے آرڈرز';

  @override
  String get productActiveIngredient => 'مؤثر جزو';

  @override
  String get productPackSize => 'پیک سائز';

  @override
  String get productBrandLabel => 'برانڈ';

  @override
  String get productDeliveryOneDay => 'متوقع ڈیلیوری: 1 دن';

  @override
  String productDeliveryDays(int days) {
    return 'متوقع ڈیلیوری: $days دن';
  }

  @override
  String get productGoodFor => 'مفید برائے';

  @override
  String get productSafetyWarning =>
      'لیبل پڑھیں۔ دستانے اور ماسک پہنیں۔ بچوں اور پانی کے ذرائع سے دور رکھیں۔';

  @override
  String get productAddToCart => 'کارٹ میں شامل کریں';

  @override
  String get productQuantityLabel => 'تعداد';

  @override
  String get productLoadError => 'پراڈکٹ کی تفصیل لوڈ نہیں ہو سکی۔';

  @override
  String get cartTitle => 'میرا کارٹ';

  @override
  String get myOrdersTitle => 'میرے آرڈرز';

  @override
  String get cartEmptyTitle => 'آپ کا کارٹ خالی ہے';

  @override
  String get cartEmptySubtitle => 'بیج، کھاد اور فصل کی حفاظتی دوائیں دیکھیں۔';

  @override
  String get cartBrowseStore => 'اسٹور دیکھیں';

  @override
  String get cartAddedByAgent => 'فصل گارڈ ایجنٹ کی تجویز';

  @override
  String get cartReviewBeforeOrdering => 'آرڈر سے پہلے جائزہ لیں';

  @override
  String get cartNoLongerAvailable => 'اب دستیاب نہیں';

  @override
  String get cartRemoveItem => 'ہٹائیں';

  @override
  String get cartItemRemoved => 'آئٹم کارٹ سے ہٹا دیا گیا';

  @override
  String get cartUndo => 'واپس لائیں';

  @override
  String get cartDeliveryDetails => 'ڈیلیوری کی تفصیلات';

  @override
  String get cartCityLabel => 'شہر';

  @override
  String get cartAddressLabel => 'ڈیلیوری کا پتہ';

  @override
  String get cartAddressHint => 'گھر، چک، گاؤں یا قریبی مشہور جگہ لکھیں';

  @override
  String get cartAddressError => 'براہ کرم کم از کم 5 حروف کا پتہ لکھیں';

  @override
  String get cartPhoneLabel => 'رابطہ نمبر';

  @override
  String get cartPaymentMethodTitle => 'ادائیگی کا طریقہ';

  @override
  String get cartCashOnDelivery => 'کیش آن ڈیلیوری (نقد ادائیگی)';

  @override
  String get cartCashOnDeliveryDesc => 'پارسل ملنے پر نقد رقم ادا کریں';

  @override
  String get cartSummaryTitle => 'قیمت کا خلاصہ';

  @override
  String get cartSubtotal => 'ذیلی کل';

  @override
  String get cartDeliveryFeeDemo => 'ڈیلیوری فیس';

  @override
  String get cartFree => 'مفت';

  @override
  String cartFreeDeliveryHint(String amount) {
    return 'مفت ڈیلیوری کے لیے $amount مزید شامل کریں';
  }

  @override
  String get cartTotal => 'کل رقم';

  @override
  String get cartPlaceOrderCta => 'آرڈر کریں (کیش آن ڈیلیوری)';

  @override
  String get cartInvalidRemoveUnavailable =>
      'آرڈر کرنے سے پہلے غیر دستیاب آئٹمز ہٹائیں';

  @override
  String get cartInvalidOutOfStock =>
      'آرڈر کرنے سے پہلے اسٹاک ختم آئٹمز ہٹائیں';

  @override
  String get cartInvalidCity => 'آرڈر کرنے سے پہلے اپنا شہر منتخب کریں';

  @override
  String get cartConfirmTitle => 'آرڈر کی تصدیق کریں';

  @override
  String cartConfirmPayLine(String total) {
    return 'ڈیلیوری پر $total نقد ادا کریں';
  }

  @override
  String get cartConfirmButton => 'آرڈر پکا کریں';

  @override
  String get cartCancelButton => 'منسوخ کریں';

  @override
  String get orderPlacedHeader => 'آرڈر درج ہو گیا';

  @override
  String get orderIdLabel => 'آرڈر آئی ڈی';

  @override
  String get orderStatusPlaced => 'آرڈر درج';

  @override
  String get orderStatusPacked => 'پیک ہو گیا';

  @override
  String get orderStatusOutForDelivery => 'ڈیلیوری کے لیے روانہ';

  @override
  String get orderStatusDelivered => 'ڈیلیور ہو گیا';

  @override
  String get orderSkipNextStepDemo => 'اگلے مرحلے پر جائیں';

  @override
  String get orderItemsTitle => 'آرڈر کے آئٹمز';

  @override
  String get orderEmptyTitle => 'ابھی کوئی آرڈر نہیں';

  @override
  String get orderEmptySubtitle =>
      'آپ کے کیش آن ڈیلیوری آرڈرز یہاں نظر آئیں گے۔';

  @override
  String get orderSingleItemCount => '1 آئٹم';

  @override
  String orderMultipleItemsCount(int count) {
    return '$count آئٹمز';
  }

  @override
  String get orderNotFound => 'آرڈر نہیں ملا';

  @override
  String get orderSimulatedStepTag => 'اسٹیٹس مرحلہ';

  @override
  String get orderViewAll => 'تمام آرڈرز دیکھیں';

  @override
  String mandiRatePerMann(String amount) {
    return 'Rs. $amount / من';
  }

  @override
  String get mandiPerMannUnit => 'فی 40 کلوگرام (من)';

  @override
  String get mandiUpdatedToday => 'آج اپڈیٹ ہوا';

  @override
  String get mandiCropLabel => 'فصل';

  @override
  String get mandiChartTitle => 'قیمت کا رجحان';

  @override
  String get mandiSevenDays => '7 دن';

  @override
  String get mandiThirtyDays => '30 دن';

  @override
  String get mandiChartMin => 'کم از کم';

  @override
  String get mandiChartMax => 'زیادہ سے زیادہ';

  @override
  String get mandiChartEmpty => 'قیمت کی تاریخ دستیاب نہیں';

  @override
  String get mandiNearestMandisTitle => 'قریبی منڈیاں';

  @override
  String mandiAllCropsInCityTitle(String city) {
    return '$city میں تمام فصلیں';
  }

  @override
  String get mandiDistanceZero => 'آپ کا شہر';

  @override
  String mandiDistanceKm(String km) {
    return '$km کلومیٹر دور';
  }

  @override
  String get mandiOpenAdvisorCta => 'ہدف کی قیمت / فروخت مشورہ';

  @override
  String get mandiLoadError => 'منڈی ریٹس لوڈ نہیں ہو سکے۔';

  @override
  String get mandiEmptyTitle => 'منڈی ریٹس دستیاب نہیں';

  @override
  String get mandiSimulatedBadge => 'ٹیسٹ ایونٹ';

  @override
  String get sellAdvisorTitle => 'فروخت کا بہترین وقت';

  @override
  String get sellTargetPriceLabel => 'ہدف کی قیمت (روپے / من)';

  @override
  String get sellTargetDecreaseTooltip => 'ہدف 50 کم کریں';

  @override
  String get sellTargetIncreaseTooltip => 'ہدف 50 بڑھائیں';

  @override
  String get sellCurrentPriceLabel => 'موجودہ قیمت';

  @override
  String get sellProgressLabel => 'موجودہ بمقابلہ ہدف';

  @override
  String sellGapBelow(String amount, String pct) {
    return 'ہدف سے $amount کم ($pct%)';
  }

  @override
  String sellGapMetOrAbove(String amount) {
    return 'ہدف پورا ہو گیا (+$amount)';
  }

  @override
  String get sellDecisionSellNow => 'ابھی بیچیں';

  @override
  String get sellDecisionHold => 'انتظار کریں';

  @override
  String get sellDecisionNoConclusion => 'کوئی حتمی نتیجہ نہیں';

  @override
  String get sellReasonInsufficientData =>
      'فیصلے کے لیے پچھلے 14 دنوں میں کم از کم 5 دن کی قیمتوں کا ریکارڈ درکار ہے۔';

  @override
  String get sellReasonStaleData =>
      'آخری درج شدہ قیمت 3 دن سے زیادہ پرانی ہے — فیصلے سے پہلے نیا منڈی ریٹ آنے دیں۔';

  @override
  String get sellReasonInvalidInput =>
      'درست مثبت ہدف قیمت درج کریں اور منڈی ڈیٹا چیک کریں۔';

  @override
  String get sellReasonTargetReached =>
      'آج کا منڈی ریٹ آپ کی ہدف قیمت تک پہنچ گیا یا اس سے بڑھ گیا ہے۔';

  @override
  String get sellReasonNearTargetAndFalling =>
      'قیمت ہدف کے بالکل قریب (97%+) ہے اور نیچے آ رہی ہے — ابھی بیچنا بہتر ہے۔';

  @override
  String sellReasonBelowTarget(String amount) {
    return 'موجودہ منڈی ریٹ ابھی آپ کے ہدف سے $amount کم ہے۔';
  }

  @override
  String get sellReasonApproachingTarget =>
      'قیمت آپ کے ہدف کے 5% کے اندر ہے اور اوپر جا رہی ہے۔';

  @override
  String sellReasonTrendRising(String slope) {
    return '7 دن کا رجحان اوپر کی طرف ہے ($slope% / دن)۔';
  }

  @override
  String sellReasonTrendFlat(String slope) {
    return '7 دن کا رجحان مستحکم ہے ($slope% / دن)۔';
  }

  @override
  String sellReasonTrendFalling(String slope) {
    return '7 دن کا رجحان نیچے کی طرف ہے ($slope% / دن)۔';
  }

  @override
  String sellNearestMandiLine(String market, String distance) {
    return 'قریبی منڈی: $market ($distance)';
  }

  @override
  String sellBetterPriceNearby(String market, String delta, String distance) {
    return '$market میں بہتر ریٹ دستیاب ہے (+$delta، $distance)';
  }

  @override
  String get sellSaveAlertCta => 'قیمت الرٹ محفوظ کریں';

  @override
  String sellAlertSavedSnack(String crop, String city) {
    return '$city میں $crop کا الرٹ محفوظ ہو گیا';
  }

  @override
  String get sellAlertErrorPositive => 'صفر سے زیادہ پوری رقم درج کریں';

  @override
  String sellAlertErrorOutOfRange(String min, String max) {
    return 'ہدف $min سے $max کے درمیان ہونا چاہیے (موجودہ قیمت کا 50% سے 200%)';
  }

  @override
  String get sellAlertErrorMaxActive =>
      'زیادہ سے زیادہ 10 فعال الرٹس کی اجازت ہے۔ پہلے کوئی پرانا الرٹ ختم کریں۔';

  @override
  String get sellMyAlertsTitle => 'میرے الرٹس';

  @override
  String get sellNoAlertsYet => 'ابھی کوئی قیمت الرٹ موجود نہیں';

  @override
  String get sellAlertStatusActive => 'فعال';

  @override
  String get sellAlertStatusTriggered => 'ہدف پورا';

  @override
  String get sellAlertStatusCancelled => 'منسوخ';

  @override
  String sellAlertTriggeredDetail(String price, String time) {
    return '$time پر $price تک پہنچا';
  }

  @override
  String get sellAlertCancelTooltip => 'الرٹ منسوخ کریں';

  @override
  String get sellAlertDeleteTooltip => 'الرٹ حذف کریں';

  @override
  String get sellSimulatePriceHitCta => 'قیمت ہدف الرٹ چلائیں';

  @override
  String get sellResetSimulationCta => 'ری سیٹ کریں';

  @override
  String homeTriggeredPriceAlert(String crop, String price, String city) {
    return '$city میں $crop کی قیمت $price تک پہنچ گئی: ابھی بیچیں؟';
  }

  @override
  String get homeAlertViewAction => 'دیکھیں';

  @override
  String get schedulerTitle => 'سپرے شیڈیولر';

  @override
  String schedulerLiveWeatherCity(String city) {
    return '$city کا لائیو موسم';
  }

  @override
  String get schedulerSimulatedTag => 'فرضی';

  @override
  String get schedulerDosageDemoDisclaimer =>
      'مقدار کی رہنمائی: ماہرِ زراعت سے تصدیق ضرور کریں';

  @override
  String get schedulerWindowMorning => 'صبح 6:00–10:00';

  @override
  String get schedulerWindowEvening => 'شام 4:00–7:00';

  @override
  String schedulerDayGoodBanner(String window) {
    return 'سپرے کے لیے اچھا دن، بہترین وقت $window';
  }

  @override
  String schedulerDayCautionBanner(String reasons, String window) {
    return 'احتیاط ($reasons)، بہتر وقت $window';
  }

  @override
  String schedulerDayAvoidBanner(String reasons) {
    return 'سپرے سے پرہیز کریں ($reasons)';
  }

  @override
  String schedulerDayTasksCount(int count) {
    return 'اس دن $count سپرے شیڈیول ہیں';
  }

  @override
  String get schedulerPlannedSpraysTitle => 'طے شدہ سپرے';

  @override
  String get schedulerEmptyTitle => 'ابھی کوئی سپرے شیڈیول نہیں';

  @override
  String get schedulerEmptySubtitle =>
      'موسم کے محفوظ اوقات کے مطابق اپنا سپرے شیڈیول بنائیں۔';

  @override
  String get schedulerPlanFirstCta => 'پہلا سپرے شیڈیول کریں';

  @override
  String get schedulerAddSprayCta => 'نیا سپرے شامل کریں';

  @override
  String get schedulerManagementReminder =>
      'بیماری سے بچاؤ کی یاد دہانی (بغیر کیمیکل سپرے)';

  @override
  String get schedulerStatusScheduled => 'شیڈیول';

  @override
  String get schedulerStatusRescheduled => 'تبدیل شدہ';

  @override
  String get schedulerStatusCompleted => 'مکمل';

  @override
  String get schedulerStatusCancelled => 'منسوخ';

  @override
  String get schedulerStatusOverdue => 'تاخیر شدہ';

  @override
  String get schedulerStatusNeedsAttention => 'توجہ درکار';

  @override
  String schedulerFarmTotalDosage(
    String medicine,
    String unit,
    String water,
    String acres,
  ) {
    return '$acres ایکڑ کے لیے $medicine $unit دوا + $water لیٹر پانی';
  }

  @override
  String schedulerFarmMedicineOnlyTotal(
    String medicine,
    String unit,
    String acres,
  ) {
    return '$acres ایکڑ کے لیے $medicine $unit دوا';
  }

  @override
  String schedulerPerAcreDosage(String amount, String unit) {
    return '$amount $unit/ایکڑ';
  }

  @override
  String schedulerIntervalDays(int days) {
    return 'ہر $days دن بعد';
  }

  @override
  String schedulerReasonMovedBanner(
    String reason,
    String oldDate,
    String newDate,
  ) {
    return '$oldDate کو $reason، سپرے $newDate پر منتقل کر دیا گیا۔';
  }

  @override
  String schedulerNewScheduleStrip(String date, String window) {
    return 'نیا شیڈیول: $date • $window';
  }

  @override
  String get schedulerRescheduleReasonRain => 'بارش متوقع';

  @override
  String get schedulerRescheduleReasonWind => 'تیز ہوا';

  @override
  String get schedulerRescheduleReasonHeat => 'شدید گرمی';

  @override
  String get schedulerRescheduleReasonNoData => 'موسمی ڈیٹا دستیاب نہیں';

  @override
  String get schedulerRescheduleReasonManual => 'خود تبدیل کیا گیا';

  @override
  String get schedulerNeedsAttentionNoSafeDay =>
      'اگلے 7 دن میں سپرے کے لیے کوئی محفوظ دن نہیں ملا۔ بعد میں دوبارہ چیک کریں۔';

  @override
  String get schedulerNeedsAttentionMaxMoves =>
      'خراب موسم کی وجہ سے 3 بار تبدیل ہو چکا ہے۔ براہ کرم خود دن منتخب کریں۔';

  @override
  String get schedulerCheckAgainCta => 'دوبارہ چیک کریں';

  @override
  String get schedulerActionDone => 'مکمل کریں';

  @override
  String get schedulerActionReschedule => 'تاریخ بدلیں';

  @override
  String get schedulerActionCancel => 'منسوخ';

  @override
  String get schedulerActionDelete => 'حذف کریں';

  @override
  String get schedulerTaskRemovedSnack => 'سپرے شیڈیول ہٹا دیا گیا';

  @override
  String get schedulerTaskCancelledSnack => 'سپرے منسوخ کر دیا گیا';

  @override
  String get schedulerAddSheetTitle => 'نیا سپرے شیڈیول کریں';

  @override
  String get schedulerDiseaseOptionalLabel => 'بیماری / کیڑا (اختیاری)';

  @override
  String get schedulerNoneOption => 'عام سپرے / کوئی خاص نہیں';

  @override
  String get schedulerProductOptionalLabel => 'تجویز کردہ دوا (اختیاری)';

  @override
  String get schedulerChooseDateLabel => 'سپرے کا دن منتخب کریں (7 دن)';

  @override
  String get schedulerPlanButton => 'یہ سپرے شیڈیول کریں';

  @override
  String get schedulerManualSheetTitle => 'سپرے کا نیا دن چنیں';

  @override
  String get schedulerUnsafeDayTitle => 'غیر محفوظ موسمی دن';

  @override
  String schedulerUnsafeDayBody(String date, String reasons) {
    return '$date کو موسم ($reasons) سپرے کے لیے غیر محفوظ ہے۔ کیا آپ پھر بھی اسی دن رکھنا چاہتے ہیں؟';
  }

  @override
  String get schedulerProceedAnywayCta => 'پھر بھی شیڈیول کریں';

  @override
  String get schedulerDemoPickDateLabel => 'بارش کی تاریخ منتخب کریں';

  @override
  String get schedulerSimulateRainCta => 'بارش الرٹ چلائیں';

  @override
  String get schedulerResetRainCta => 'ری سیٹ کریں';

  @override
  String schedulerSimulatedSnack(String date, int count) {
    return '$date پر فرضی بارش فعال۔ $count سپرے منتقل ہو گئے۔';
  }

  @override
  String get schedulerLoadError =>
      'محفوظ سپرے کے لیے موسم کی پیشن گوئی درکار ہے۔';

  @override
  String get schedulerSuitabilityGoodChip => 'محفوظ';

  @override
  String get schedulerSuitabilityCautionChip => 'احتیاط';

  @override
  String get schedulerSuitabilityAvoidChip => 'غیر محفوظ';

  @override
  String homeRescheduleAlert(
    String reason,
    String oldDate,
    String crop,
    String newDate,
  ) {
    return '$oldDate کو $reason: $crop کا سپرے $newDate پر منتقل ہو گیا۔';
  }

  @override
  String get agentTimelineTitle => 'ایجنٹ کی کارروائی';

  @override
  String get agentActionTakenBadge => 'عمل مکمل';

  @override
  String get agentStepGetFarmProfileRunning => 'فارم پروفائل دیکھ رہے ہیں...';

  @override
  String get agentStepGetFarmProfileDone => 'فارم پروفائل چیک کر لیا';

  @override
  String get agentStepGetFarmProfileFailed => 'فارم پروفائل نہیں مل سکی';

  @override
  String get agentStepGetWeatherRunning => 'موسم کی پیشگوئی دیکھ رہے ہیں...';

  @override
  String get agentStepGetWeatherDone => '7 دن کے موسم کا جائزہ لے لیا';

  @override
  String get agentStepGetWeatherFailed => 'موسم کا ڈیٹا دستیاب نہیں';

  @override
  String get agentStepCheckSprayRunning => 'سپرے کا وقت جانچ رہے ہیں...';

  @override
  String get agentStepCheckSprayDone => 'سپرے کی موزونیت جانچ لی';

  @override
  String get agentStepCheckSprayFailed => 'سپرے کا وقت چیک نہ ہو سکا';

  @override
  String get agentStepGetTreatmentRunning =>
      'علاج اور مقدار تلاش کر رہے ہیں...';

  @override
  String get agentStepGetTreatmentDone => 'علاج اور مقدار دیکھ لی';

  @override
  String get agentStepGetTreatmentFailed => 'علاج کا ریکارڈ نہیں ملا';

  @override
  String get agentStepListProductsRunning =>
      'ایگری سٹور میں دوائیں تلاش کر رہے ہیں...';

  @override
  String get agentStepListProductsDone => 'ایگری سٹور کی فہرست دیکھ لی';

  @override
  String get agentStepListProductsFailed => 'ایگری سٹور سرچ ناکام رہا';

  @override
  String get agentStepScheduleSprayRunning =>
      'محفوظ سپرے کا دن طے کر رہے ہیں...';

  @override
  String get agentStepScheduleSprayDone => 'سپرے شیڈیول کر دیا گیا';

  @override
  String get agentStepScheduleSprayFailed => 'سپرے شیڈیول نہ ہو سکا';

  @override
  String get agentStepAddToCartRunning => 'دوا کارٹ میں شامل کر رہے ہیں...';

  @override
  String get agentStepAddToCartDone => 'دوا نظر ثانی کے لیے کارٹ میں ڈال دی';

  @override
  String get agentStepAddToCartFailed => 'دوا کارٹ میں شامل نہ ہو سکی';

  @override
  String get agentStepGetMandiPriceRunning => 'منڈی کے ریٹ دیکھ رہے ہیں...';

  @override
  String get agentStepGetMandiPriceDone => 'منڈی کے ریٹ دیکھ لیے';

  @override
  String get agentStepGetMandiPriceFailed => 'منڈی کا ریٹ دستیاب نہیں';

  @override
  String get agentStepGetSellAdviceRunning =>
      'فروخت یا انتظار کا مشورہ جانچ رہے ہیں...';

  @override
  String get agentStepGetSellAdviceDone => 'فروخت یا انتظار کا فیصلہ جانچ لیا';

  @override
  String get agentStepGetSellAdviceFailed => 'فروخت کا مشورہ مکمل نہ ہو سکا';

  @override
  String get agentStepCreateAlertRunning => 'منڈی قیمت الرٹ سیٹ کر رہے ہیں...';

  @override
  String get agentStepCreateAlertDone => 'قیمت کا الرٹ بنا دیا گیا';

  @override
  String get agentStepCreateAlertFailed => 'قیمت الرٹ نہ بن سکا';

  @override
  String agentStepGenericRunning(String tool) {
    return '$tool چل رہا ہے...';
  }

  @override
  String agentStepGenericDone(String tool) {
    return '$tool مکمل ہوا';
  }

  @override
  String agentStepGenericFailed(String tool) {
    return '$tool ناکام رہا';
  }

  @override
  String get agentErrorOffline =>
      'انٹرنیٹ دستیاب نہیں۔ کنکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get agentErrorTimeout =>
      'جواب میں زیادہ وقت لگ گیا۔ براہِ کرم دوبارہ کوشش کریں۔';

  @override
  String get agentErrorQuota =>
      'اے آئی سروس اس وقت مصروف ہے۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get agentErrorUnavailable =>
      'اے آئی مشیر ابھی دستیاب نہیں ہے۔ براہِ کرم بعد میں کوشش کریں۔';

  @override
  String get agentErrorSafety =>
      'حفاظتی اصولوں کی وجہ سے اس سوال کا جواب نہیں دیا جا سکتا۔';

  @override
  String get agentErrorInvalid =>
      'غیر متوقع جواب موصول ہوا۔ براہِ کرم دوبارہ پوچھیں۔';

  @override
  String get agentErrorCancelled => 'درخواست منسوخ کر دی گئی۔';

  @override
  String get agentUnverifiedFiguresWarning =>
      'اس جواب میں کچھ اعداد براہِ راست ٹول ڈیٹا سے تصدیق نہیں ہو سکے۔ براہِ کرم اہم اعداد ایپ میں چیک کریں۔';

  @override
  String get agentStepLimitWarning =>
      'ایجنٹ نے زیادہ سے زیادہ مراحل مکمل کر کے اب تک کا خلاصہ پیش کیا ہے۔';

  @override
  String get agentDoneByYouBadge => 'آپ نے مکمل کیا';

  @override
  String get agentStepDiagnoseLeafRunning =>
      'پتے کی تصویر کا معائنہ جاری ہے...';

  @override
  String get agentStepDiagnoseLeafDone => 'پتے کی تصویر کا معائنہ مکمل';

  @override
  String get agentStepDiagnoseLeafFailed => 'پتے کی تصویر کا معائنہ ناکام';

  @override
  String cropDoctorFreeScansLeft(int remaining, int total) {
    return 'اس ماہ $total میں سے $remaining مفت اسکین باقی';
  }

  @override
  String get cropDoctorGoPro => 'پرو بنیں';

  @override
  String get cropDoctorProUnlimited => 'پرو پلان: لامحدود پتے اسکین';

  @override
  String get cropDoctorQuotaExhaustedTitle =>
      'ماہانہ مفت اسکین کی حد پوری ہو گئی';

  @override
  String cropDoctorQuotaExhaustedBody(int total) {
    return 'آپ اس ماہ کے تمام $total مفت اسکین استعمال کر چکے ہیں۔ لامحدود اسکین کے لیے پرو پلان لیں۔';
  }

  @override
  String get cropDoctorSelectCropLabel => 'یہ پتہ کس فصل کا ہے؟';

  @override
  String get cropDoctorViewfinderHint => 'متاثرہ پتہ فریم کے اندر واضح رکھیں';

  @override
  String get cropDoctorPhotoTips =>
      'روشن دن کی روشنی میں کیمرہ ہلائے بغیر صاف تصویر لیں۔';

  @override
  String get cropDoctorCameraFlashNote => 'فلیش اور فوکس کیمرے میں دستیاب ہیں';

  @override
  String get cropDoctorTakePhoto => 'تصویر کھینچیں';

  @override
  String get cropDoctorChooseGallery => 'گیلری سے چنیں';

  @override
  String get cropDoctorPermissionDeniedTitle => 'کیمرے کی اجازت درکار ہے';

  @override
  String get cropDoctorPermissionDeniedBody =>
      'کیمرے کی اجازت بند ہے۔ آپ گیلری سے پتے کی تصویر منتخب کر سکتے ہیں۔';

  @override
  String get cropDoctorPickError =>
      'منتخب تصویر کھولی نہ جا سکی۔ براہِ کرم دوبارہ کوشش کریں۔';

  @override
  String get cropDoctorConsentTitle => 'پتے کی تصویر کی رازداری';

  @override
  String get cropDoctorConsentBody =>
      'آپ کے پتے کی تصویر تجزیے کے لیے گوگل کے اے آئی کو بھیجی جاتی ہے۔ فصل گارڈ اسے کسی اور کے ساتھ شیئر نہیں کرتا۔';

  @override
  String get cropDoctorConsentAccept => 'قبول کریں اور جاری رکھیں';

  @override
  String get cropDoctorConsentCancel => 'منسوخ کریں';

  @override
  String get cropDoctorRecentScansTitle => 'حالیہ اسکین';

  @override
  String get cropDoctorRecentEmpty =>
      'ابھی تک کوئی اسکین نہیں۔ فصل کی صحت جانچنے کے لیے تصویر لیں۔';

  @override
  String get cropDoctorDeleteScan => 'اسکین حذف کریں';

  @override
  String get cropDoctorDeleteConfirmTitle => 'کیا یہ اسکین حذف کریں؟';

  @override
  String get cropDoctorDeleteConfirmBody =>
      'اس سے محفوظ اسکین اور پتے کی تصویر فون سے ختم ہو جائے گی۔';

  @override
  String get cropDoctorOutcomeHealthy => 'فصل صحت مند ہے';

  @override
  String get cropDoctorOutcomeNotSure => 'یقینی نہیں';

  @override
  String get cropDoctorOutcomeDiseased => 'بیماری کی علامت';

  @override
  String get cropDoctorResultTitle => 'تشخیص اور علاج';

  @override
  String get cropDoctorScanNotFound => 'محفوظ شدہ اسکین نہیں مل سکا۔';

  @override
  String get cropDoctorBackToCapture => 'کراپ ڈاکٹر پر واپس جائیں';

  @override
  String get cropDoctorAnalyzingTitle => 'آپ کے پتے کی جانچ جاری ہے...';

  @override
  String get cropDoctorPlanningTitle =>
      'علاج اور سپرے کا پلان تیار ہو رہا ہے...';

  @override
  String get cropDoctorConfidenceLabel => 'اے آئی کا اندازہ (تقریبی)';

  @override
  String cropDoctorSeverityLabel(String severity) {
    return 'شدت: $severity';
  }

  @override
  String get cropDoctorSeverityLow => 'کم';

  @override
  String get cropDoctorSeverityMedium => 'درمیانی';

  @override
  String get cropDoctorSeverityHigh => 'زیادہ';

  @override
  String get cropDoctorDemoDosageBanner =>
      'خوراک کی رہنمائی: اصل استعمال سے پہلے زرعی ماہر سے تصدیق کریں';

  @override
  String get cropDoctorTreatmentTitle => 'علاج کا پلان';

  @override
  String get cropDoctorRecommendedMedicine => 'تجویز کردہ دوا';

  @override
  String cropDoctorActiveIngredient(String name) {
    return 'فعال جزو: $name';
  }

  @override
  String get cropDoctorPerAcreLabel => 'فی ایکڑ';

  @override
  String cropDoctorFarmTotalLabel(String acres) {
    return 'کل $acres ایکڑ کے لیے';
  }

  @override
  String cropDoctorDosageValue(String amount, String unit) {
    return '$amount $unit';
  }

  @override
  String cropDoctorWaterVolume(String litres) {
    return 'پانی: $litres لیٹر';
  }

  @override
  String cropDoctorSprayInterval(int days, int maxApps) {
    return 'وقفہ: ہر $days دن بعد (زیادہ سے زیادہ $maxApps سپرے)';
  }

  @override
  String cropDoctorPreHarvestDays(int days) {
    return 'کٹائی سے کم از کم $days دن پہلے سپرے روک دیں';
  }

  @override
  String get cropDoctorBestSprayTimeTitle => 'سپرے کے بہترین حالات';

  @override
  String get cropDoctorSafetyNotesTitle => 'حفاظتی ہدایات';

  @override
  String get cropDoctorNoChemicalTitle =>
      'اس بیماری کے لیے کیمیائی سپرے کی دوا تجویز نہیں کی جاتی۔';

  @override
  String get cropDoctorCulturalAdviceTitle => 'کھیت کی دیکھ بھال اور احتیاط';

  @override
  String get cropDoctorSymptomsTitle => 'ظاہری علامات';

  @override
  String get cropDoctorAgentSaysTitle => 'فصل گارڈ کا مشورہ';

  @override
  String get cropDoctorAiDisclaimer =>
      'اے آئی کا مشورہ: سپرے کرنے یا دوا خریدنے سے پہلے زرعی ماہر سے تصدیق ضرور کریں۔';

  @override
  String get cropDoctorPartialPlanNotice =>
      'کچھ مراحل خودکار طور پر مکمل نہ ہو سکے۔ نیچے سے مکمل کریں یا دوبارہ کوشش کریں۔';

  @override
  String get cropDoctorWeatherUnavailableNotice =>
      'علاج کا پلان نیچے موجود ہے، لیکن خودکار شیڈولنگ کے لیے موسم دستیاب نہیں۔';

  @override
  String get cropDoctorRetryPlan => 'پلان دوبارہ چلائیں';

  @override
  String get cropDoctorRetryScheduling => 'شیڈول دوبارہ چلائیں';

  @override
  String get cropDoctorScheduleSprayNow => 'ابھی سپرے شیڈیول کریں';

  @override
  String get cropDoctorAddToCartNow => 'ابھی کارٹ میں شامل کریں';

  @override
  String get cropDoctorApproveAndOrder =>
      'منظور کریں اور آرڈر دیں (کیش آن ڈیلیوری)';

  @override
  String get cropDoctorAddMedicineFirstHint =>
      'آرڈر جاری رکھنے کے لیے پہلے تجویز کردہ دوا کارٹ میں شامل کریں۔';

  @override
  String get cropDoctorViewSchedule => 'شیڈول دیکھیں';

  @override
  String get cropDoctorNewScan => 'نیا اسکین';

  @override
  String get cropDoctorTryAgain => 'دوبارہ کوشش کریں';

  @override
  String get cropDoctorChooseAnotherPhoto => 'دوسری تصویر منتخب کریں';

  @override
  String get cropDoctorHealthyTitle => 'پتہ صحت مند نظر آتا ہے';

  @override
  String get cropDoctorHealthyBody =>
      'اس پتے پر کوئی درج شدہ بیماری یا کیڑا ظاہر نہیں ہوا۔ باقاعدہ معائنہ جاری رکھیں۔';

  @override
  String get cropDoctorNotSureTitle => 'یقینی نہیں — بیماری کی تصدیق نہ ہو سکی';

  @override
  String get cropDoctorReasonNotLeaf =>
      'تصویر میں فصل کا پتہ واضح نظر نہیں آ رہا۔';

  @override
  String get cropDoctorReasonPoorQuality =>
      'تصویر دھندلی، تاریک یا غیر واضح ہے، اس لیے جانچ ممکن نہیں۔';

  @override
  String get cropDoctorReasonLowConfidence =>
      'علامات واضح نہیں ہیں اور یقین کی سطح کم ہے۔';

  @override
  String get cropDoctorReasonUnknownLabel =>
      'علامات ہماری فہرست کی بیماریوں سے واضح طور پر میل نہیں کھاتیں۔';

  @override
  String get cropDoctorRetakeTipsTitle => 'صاف تصویر لینے کے طریقے';

  @override
  String get cropDoctorRetakeTipsBody =>
      'دن کی روشنی میں ایک پتے کے قریب کیمرہ رکھ کر بغیر ہلائے صاف تصویر لیں۔ مسئلہ برقرار رہے تو مقامی زرعی افسر سے مشورہ کریں۔';

  @override
  String get homeCropStatusHealthy => 'صحت مند';

  @override
  String homeCropStatusNeedsAttention(String disease) {
    return 'توجہ درکار: $disease';
  }

  @override
  String get splashConnectInternet =>
      'فصل گارڈ سیٹ اپ کرنے کے لیے انٹرنیٹ سے منسلک ہوں';

  @override
  String get splashSignInRequiredSubtext =>
      'آپ کا محفوظ کلاؤڈ بیک اپ بنانے کے لیے پہلی بار انٹرنیٹ درکار ہے۔';

  @override
  String dataOriginLive(String time) {
    return 'لائیو • اپڈیٹ $time';
  }

  @override
  String dataOriginCached(String time) {
    return 'آف لائن کاپی ($time)';
  }

  @override
  String get dataOriginBundled => 'مقامی فہرست';

  @override
  String get mandiSourceAdminManual => 'ایڈمن اندراج';

  @override
  String get mandiSourceDemoGenerator => 'منڈی ریکارڈ';

  @override
  String get mandiSourceAmisImport => 'اے ایم آئی ایس درآمد';

  @override
  String mandiSourceLine(String source, String date) {
    return 'ذریعہ: $source، $date';
  }

  @override
  String mandiLastRecordedDate(String date) {
    return 'آخری ریکارڈ $date';
  }

  @override
  String mandiStaleWarningBanner(String date) {
    return 'آخری ریکارڈ $date — قیمت 3 دن سے زیادہ پرانی ہے۔ الرٹ اور فروخت کا مشورہ عارضی طور پر بند ہے۔';
  }

  @override
  String get mandiChartIncludesDemo => 'چارٹ میں تاریخی مارکیٹ ڈیٹا شامل ہے';

  @override
  String get mandiNoPriceRecordedTitle => 'کوئی قیمت درج نہیں';

  @override
  String get mandiNoPriceRecordedBody =>
      'اس فصل اور شہر کے لیے ابھی تک منڈی کی قیمت درج نہیں کی گئی۔';

  @override
  String get mandiNoRecentPrice => 'حالیہ قیمت دستیاب نہیں';

  @override
  String treatmentVerifiedBy(String name, String date) {
    return 'تصدیق شدہ: $name، $date';
  }

  @override
  String debugAdminStatus(String value) {
    return 'ایڈمن: $value';
  }

  @override
  String get debugAdminYes => 'ہاں';

  @override
  String get debugAdminNo => 'نہیں';

  @override
  String get debugCopyUidLabel => 'Copy my UID';

  @override
  String get debugUidCopiedMessage => 'UID copied to clipboard.';

  @override
  String get debugUidUnavailableMessage => 'Not signed in yet.';

  @override
  String get homeAdminToolsTitle => 'ایڈمن ٹولز';

  @override
  String get homeAdminToolsSubtitle =>
      'لائیو منڈی ریٹ، فہرست اور خوراک اپڈیٹ کریں';

  @override
  String get adminToolsTitle => 'Admin Tools';

  @override
  String get adminToolBadge => 'Admin tool — writes go live to Cloud Firestore';

  @override
  String get adminAccessDeniedTitle => 'Admin access required';

  @override
  String get adminAccessDeniedBody =>
      'Your account does not have an active admin entry in Firestore.';

  @override
  String adminOfflineOrPermissionError(String details) {
    return 'Save failed (offline or permission denied): $details';
  }

  @override
  String get adminMandiSectionTitle => '1. Daily Mandi Prices';

  @override
  String get adminMandiSectionSubtitle =>
      'Enter verified PKR/maund rates (Asia/Karachi date).';

  @override
  String get adminMandiDateLabel => 'Price date (PKT)';

  @override
  String adminMandiLastRecordedHint(String price, String date) {
    return 'Last: $price on $date';
  }

  @override
  String get adminMandiNoPreviousHint => 'No previous entry';

  @override
  String get adminMandiSourceNoteLabel => 'Source note';

  @override
  String get adminMandiSaveButton => 'Save Today\'s Prices';

  @override
  String get adminMandiInvalidPriceError =>
      'Enter whole numbers between 1 and 1,000,000 PKR (or leave blank to skip).';

  @override
  String get adminMandiNoPricesEntered =>
      'Enter at least one crop price to save.';

  @override
  String get adminMandiLargeJumpTitle => 'Confirm large price change';

  @override
  String adminMandiLargeJumpBody(String summary) {
    return 'These crops differ by more than 30% from the last recorded price:\n$summary\nSave anyway?';
  }

  @override
  String adminMandiSavedMessage(int count) {
    return 'Saved $count mandi price entries to Firestore.';
  }

  @override
  String get adminBackfillSectionTitle => '2. Backfill Historical Prices';

  @override
  String get adminBackfillSectionSubtitle =>
      'Generate 30 days of historical baseline prices (ending yesterday) for missing dates only.';

  @override
  String get adminBackfillAllCrops => 'All crops';

  @override
  String get adminBackfillButton => 'Backfill 30-Day History';

  @override
  String get adminBackfillConfirmTitle => 'Write historical baseline records?';

  @override
  String get adminBackfillConfirmBody =>
      'This writes baseline market records for missing dates in the last 30 days. Existing recorded entries are skipped.';

  @override
  String adminBackfillDoneMessage(int written, int skipped) {
    return 'Backfill complete: $written entries written, $skipped existing dates skipped.';
  }

  @override
  String get adminBackfillAllButton => 'Backfill ALL Crops & Markets';

  @override
  String get adminBackfillAllConfirmTitle => 'Backfill all crops and markets?';

  @override
  String adminBackfillAllConfirmBody(
    int pairs,
    int anchored,
    int toCreate,
    int skipped,
    int batches,
  ) {
    return 'Pairs: $pairs ($anchored anchored to recorded prices)\nDocuments to create: $toCreate\nExisting skipped: $skipped\nBatches: $batches';
  }

  @override
  String adminBackfillAllNothingToWrite(int skipped, int pairs) {
    return 'All $skipped dates across $pairs crop-market pairs already exist. Nothing new to write.';
  }

  @override
  String adminBackfillAllProgress(int completed, int total, int written) {
    return 'Writing batch $completed of $total ($written records)...';
  }

  @override
  String adminBackfillAllDoneMessage(int written, int skipped, int batches) {
    return 'Backfill ALL complete: $written written, $skipped existing skipped ($batches batches).';
  }

  @override
  String adminBackfillAllPartialMessage(
    int failedBatch,
    int totalBatches,
    int written,
    int skipped,
    int remaining,
    String error,
  ) {
    return 'Backfill ALL stopped at batch $failedBatch of $totalBatches: $written written, $skipped skipped, $remaining not written. Error: $error';
  }

  @override
  String get adminPasteSectionTitle => '3. Import Prices (Paste)';

  @override
  String get adminPasteSectionSubtitle =>
      'Paste one row per line: cropId, cityId, date (yyyy-MM-dd), pricePerMaund (comma or tab separated).';

  @override
  String get adminPasteCopyTemplateButton => 'Copy template';

  @override
  String get adminPasteTemplateCopied => 'Paste template copied to clipboard.';

  @override
  String get adminPasteSourceLabel => 'Record source';

  @override
  String get adminPasteSourceNoteLabel =>
      'Batch source note (required, 1–200 chars)';

  @override
  String get adminPasteSourceNoteHint => 'e.g. AMIS daily bulletin';

  @override
  String get adminPasteSourceNoteRequired =>
      'Enter a source note (1 to 200 characters) for this import.';

  @override
  String get adminPasteOverwriteSwitch => 'Overwrite existing dates';

  @override
  String get adminPasteInputLabel => 'Pasted rows';

  @override
  String get adminPasteInputHint => 'wheat,multan,2026-12-18,3950';

  @override
  String get adminPasteEmptyError => 'Paste at least one price row first.';

  @override
  String get adminPastePreviewButton => 'Validate & Preview';

  @override
  String adminPasteImportButton(int count) {
    return 'Import $count Valid Rows';
  }

  @override
  String adminPasteSummaryLine(
    int create,
    int overwrite,
    int skip,
    int errors,
  ) {
    return 'Create: $create • Overwrite: $overwrite • Skip existing: $skip • Errors: $errors';
  }

  @override
  String adminPasteDoneMessage(
    int created,
    int overwritten,
    int skipped,
    int failed,
  ) {
    return 'Import complete — Created: $created, Overwritten: $overwritten, Skipped: $skipped, Failed: $failed.';
  }

  @override
  String adminPasteFailedSuffix(String error) {
    return 'Error: $error';
  }

  @override
  String get adminSeedSectionTitle => '4. Seed Catalogue';

  @override
  String get adminSeedSectionSubtitle =>
      'Upload validated products, diseases, and treatments to Firestore.';

  @override
  String get adminSeedOverwriteSwitch => 'Overwrite existing documents';

  @override
  String get adminSeedButton => 'Seed Catalogue to Firestore';

  @override
  String get adminSeedConfirmOverwriteTitle => 'Overwrite existing catalogue?';

  @override
  String get adminSeedConfirmOverwriteBody =>
      'Existing products, diseases, and treatments in Firestore (including treatment verifications) will be overwritten by bundled data. Continue?';

  @override
  String adminSeedSummary(
    int created,
    int overwritten,
    int skipped,
    int failed,
  ) {
    return 'Seed complete — Created: $created, Overwritten: $overwritten, Skipped: $skipped, Failed: $failed.';
  }

  @override
  String get adminVerifySectionTitle => '5. Treatment Verification';

  @override
  String get adminVerifySectionSubtitle =>
      'Mark unverified dosages expert-verified after review with qualified agricultural guidance.';

  @override
  String get adminVerifyExpertWarning =>
      'Confirm active ingredient, dose per acre, water volume, and pre-harvest interval with an agricultural expert before verifying.';

  @override
  String adminVerifyStatusVerified(String name, String date) {
    return 'Verified by $name on $date';
  }

  @override
  String get adminVerifyStatusUnverified => 'Pending expert verification';

  @override
  String get adminVerifyButton => 'Mark as verified';

  @override
  String get adminUnverifyButton => 'Remove verification';

  @override
  String get adminVerifyDialogTitle => 'Confirm Expert Verification';

  @override
  String get adminVerifyDialogNameLabel => 'Expert / verifier name';

  @override
  String get adminVerifyDialogNameHint =>
      'e.g. Dr. Ahmad, Agri Extension Multan';

  @override
  String get adminVerifyDialogConfirm => 'Verify Dosage';

  @override
  String get adminVerifyDoneMessage =>
      'Treatment verification updated in Firestore.';

  @override
  String get adminConfirmProceed => 'Confirm';

  @override
  String get voiceSettingsTitle => 'آواز کی ترتیبات';

  @override
  String get voiceSettingsSilenceLabel => 'بھیجنے سے پہلے وقفہ';

  @override
  String get voiceSilenceShort => '1.5 سیکنڈ';

  @override
  String get voiceSilenceDefault => '2.0 سیکنڈ';

  @override
  String get voiceSilenceLong => '3.0 سیکنڈ';

  @override
  String get voiceSilenceManual => 'صرف دستی';

  @override
  String get voiceSettingsAutoSpeak => 'جواب آواز سے سنائیں';

  @override
  String get voiceSettingsSpeedLabel => 'بولنے کی رفتار';

  @override
  String get voiceSpeedSlow => 'آہستہ';

  @override
  String get voiceSpeedNormal => 'عام';

  @override
  String get voiceSettingsQualityLabel => 'آواز کا معیار';

  @override
  String get voiceQualityBetterOnline => 'بہتر (آن لائن)';

  @override
  String get voiceQualityPhoneVoice => 'فون کی آواز';

  @override
  String get voiceClearConversation => 'گفتگو صاف کریں';

  @override
  String get voiceClearConfirmTitle => 'گفتگو صاف کریں؟';

  @override
  String get voiceClearConfirmBody =>
      'اس اسکرین کی حالیہ گفتگو ہٹ جائے گی۔ آپ کے محفوظ الرٹ، اسپرے اور کارٹ محفوظ رہیں گے۔';

  @override
  String get voiceViewPrivacyNotice => 'رازداری کا نوٹس';

  @override
  String get voicePrivacyTitle => 'وائس اسسٹنٹ رازداری';

  @override
  String get voicePrivacyBody =>
      'آپ کا سوال سمجھنے کے لیے آپ کی آواز گوگل اے آئی کو بھیجی جاتی ہے۔ جب \"بہتر (آن لائن)\" آواز کا معیار آن ہو تو جواب کا متن بھی بولنے کے لیے گوگل کو بھیجا جاتا ہے۔ فصل گارڈ ریکارڈنگ محفوظ نہیں رکھتا۔';

  @override
  String get voicePrivacyAccept => 'منظور کریں اور جاری رکھیں';

  @override
  String get voicePrivacyCancel => 'منسوخ کریں';

  @override
  String get voiceEmptyTitle => 'اپنے کھیت اور منڈی کا سوال پوچھیں';

  @override
  String get voiceEmptySubtitle =>
      'مائیک دبائیں اور اردو یا انگریزی میں آرام سے بولیں۔ سوچنے کا مختصر وقفہ بات نہیں کاٹے گا۔';

  @override
  String get voiceSuggestionsLabel => 'مثال کے سوالات';

  @override
  String get voiceSuggestionSpray => 'کیا کل اسپرے کرنا صحیح رہے گا؟';

  @override
  String get voiceSuggestionWheatRate => 'ملتان میں گندم کا ریٹ کیا ہے؟';

  @override
  String get voiceSuggestionSprayMildew =>
      'گندم کی پتی کے زنگ کے لیے اسپرے طے کریں';

  @override
  String get voiceSuggestionMedicinePrice => 'پروپیکونازول کی قیمت کیا ہے؟';

  @override
  String get voiceUrduScriptHint =>
      'رومن اردو میں واضح تلفظ کے لیے آواز کے جواب اردو رسم الخط میں لکھے اور سنائے جاتے ہیں۔';

  @override
  String get voiceYouSaidLabel => 'آپ نے کہا';

  @override
  String get voiceTypedLabel => 'آپ';

  @override
  String get voiceEditResend => 'غلط لکھا گیا؟ درست کر کے دوبارہ بھیجیں';

  @override
  String get voiceEditDialogTitle => 'اپنا سوال درست کریں';

  @override
  String get voiceEditDialogHint => 'لکھائی درست کر کے دوبارہ بھیجیں';

  @override
  String get voiceEditSendButton => 'بھیجیں';

  @override
  String get voiceAssistantReplyLabel => 'فصل گارڈ کا جواب';

  @override
  String get voicePlayReply => 'سنیں';

  @override
  String get voiceStopPlayback => 'روکیں';

  @override
  String get voiceListenAnyway => 'پھر بھی سنیں';

  @override
  String get voiceUnverifiedNotice =>
      'جواب میں غیر تصدیق شدہ نمبر شامل ہیں — عمل سے پہلے دھیان سے پڑھیں۔';

  @override
  String voiceWhatIDidTitle(int count) {
    return 'میں نے کیا کیا ($count)';
  }

  @override
  String get voiceActionAddedToCart => 'منظوری کے لیے کارٹ میں شامل';

  @override
  String get voiceActionViewCart => 'کارٹ دیکھیں';

  @override
  String get voiceActionSprayScheduled => 'اسپرے شیڈول محفوظ ہو گیا';

  @override
  String get voiceActionViewScheduler => 'شیڈولر کھولیں';

  @override
  String get voiceActionAlertCreated => 'قیمت کا الرٹ محفوظ ہو گیا';

  @override
  String get voiceActionViewMandi => 'ایڈوائزر کھولیں';

  @override
  String get voiceConfirmAlertTitle => 'قیمت الرٹ کی تصدیق کریں';

  @override
  String get voiceConfirmSprayTitle => 'اسپرے شیڈول کی تصدیق کریں';

  @override
  String voiceConfirmTargetDetail(
    String crop,
    String city,
    int target,
    int current,
  ) {
    return '$crop ($city) • ہدف $target روپے فی من (موجودہ $current روپے)';
  }

  @override
  String voiceConfirmSprayDetail(String crop, String date, String window) {
    return '$crop • $date ($window)';
  }

  @override
  String get voiceConfirmSprayUnsafeWarning =>
      'موسم میں ابھی موزوں وقت نہیں ملا — اسپرے سے پہلے موسم دوبارہ چیک کریں۔';

  @override
  String get voiceConfirmButton => 'تصدیق کریں';

  @override
  String get voiceCancelButton => 'منسوخ کریں';

  @override
  String get voiceStatusConfirmed => 'تصدیق ہو گئی';

  @override
  String get voiceStatusCancelled => 'منسوخ کر دیا گیا';

  @override
  String get voiceStatusFailed => 'محفوظ نہ ہو سکا';

  @override
  String get voiceConfirmationDoneAlert => 'ہو گیا! قیمت کا الرٹ محفوظ ہو گیا۔';

  @override
  String get voiceConfirmationDoneSpray => 'ہو گیا! اسپرے شیڈول کر دیا گیا۔';

  @override
  String get agentStepWaitingConfirmation => 'آپ کی تصدیق کا انتظار ہے';

  @override
  String get voiceUrduMissingTitle =>
      'اس فون پر اردو آواز انسٹال نہیں ہے۔ آپ جواب پڑھ کر دیکھ سکتے ہیں۔';

  @override
  String get voiceUrduMissingSteps =>
      'فون کی Settings -> Accessibility / Text-to-speech -> Google Speech Services کھول کر Urdu voice data انسٹال کریں۔';

  @override
  String get voiceUrduMissingOpenSettings => 'TTS سیٹنگز کھولیں';

  @override
  String get voiceUrduMissingRecheck => 'دوبارہ چیک کریں';

  @override
  String get voicePhaseCheckingPermission => 'مائیک کی اجازت چیک ہو رہی ہے...';

  @override
  String get voicePhaseListening => 'سن رہے ہیں... آرام سے بولیں';

  @override
  String voicePhasePausedCountdown(int seconds) {
    return '$seconds سیکنڈ میں بھیجا جا رہا ہے... جاری رکھنے کے لیے بولیں';
  }

  @override
  String get voicePhaseManualHint => 'بات مکمل ہونے پر روکنے کا بٹن دبائیں';

  @override
  String get voicePhaseTranscribing => 'آپ کی بات سمجھی جا رہی ہے...';

  @override
  String get voicePhaseThinking => 'کھیت کی تفصیل چیک ہو رہی ہے...';

  @override
  String get voicePhaseSpeaking => 'جواب سنایا جا رہا ہے...';

  @override
  String get voiceStopAndSend => 'مکمل';

  @override
  String get voiceCancelRecording => 'منسوخ';

  @override
  String get voiceTypeToggleLabel => 'سوال ٹائپ کریں';

  @override
  String get voiceTypeInputHint => 'اپنا سوال یہاں لکھیں...';

  @override
  String get voiceMicButtonLabel => 'بولنے کے لیے دبائیں';

  @override
  String get voiceErrMicDenied =>
      'آواز سے بات کرنے کے لیے مائیک کی اجازت درکار ہے۔ اجازت دیں یا نیچے ٹائپ کریں۔';

  @override
  String get voiceErrMicPermanentlyDenied =>
      'سیٹنگز میں مائیک بند ہے۔ سیٹنگز کھول کر اجازت دیں یا نیچے سوال لکھیں۔';

  @override
  String get voiceOpenAppSettings => 'سیٹنگز کھولیں';

  @override
  String get voiceErrRecorderFailed =>
      'ریکارڈنگ شروع نہ ہو سکی۔ دوبارہ کوشش کریں یا نیچے لکھیں۔';

  @override
  String get voiceErrTooShort =>
      'ریکارڈنگ بہت مختصر تھی۔ پورا جملہ واضح بول کر دوبارہ کوشش کریں۔';

  @override
  String get voiceErrNoSpeech =>
      'کوئی آواز سنائی نہیں دی۔ مائیک کے قریب بول کر دوبارہ کوشش کریں۔';

  @override
  String get voiceErrUnclearAudio =>
      'آواز صاف سمجھ نہیں آئی۔ دوبارہ بولیں یا اپنا سوال لکھ دیں۔';

  @override
  String get voiceErrInterrupted =>
      'کال یا دوسری ایپ کی وجہ سے ریکارڈنگ رک گئی۔';

  @override
  String get voiceErrOffline =>
      'آواز سمجھنے کے لیے انٹرنیٹ درکار ہے۔ کنیکشن چیک کر کے دوبارہ کوشش کریں۔';

  @override
  String get voiceErrTimeout =>
      'جواب آنے میں زیادہ وقت لگ گیا۔ دوبارہ کوشش کریں۔';

  @override
  String get voiceErrRateLimited =>
      'سروس ابھی مصروف ہے۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get voiceErrBlocked =>
      'یہ آڈیو پروسیس نہیں ہو سکی۔ سوال دوسرے الفاظ میں پوچھیں۔';

  @override
  String get voiceErrModelUnavailable =>
      'وائس سروس عارضی طور پر دستیاب نہیں۔ تھوڑی دیر بعد کوشش کریں۔';

  @override
  String get voiceErrTranscriptionFailed =>
      'آواز کو تحریر میں نہ بدلا جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get voiceErrToolFailed => 'یہ عمل مکمل نہ ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get accountScreenTitle => 'اکاؤنٹ';

  @override
  String get accountTemporaryTitle => 'عارضی سیشن';

  @override
  String get accountTemporaryBody =>
      'عارضی سیشن: آپ کا ڈیٹا صرف اسی فون پر محفوظ ہے اور ایپ دوبارہ انسٹال کرنے پر ضائع ہو سکتا ہے۔';

  @override
  String get accountLinkedTitle => 'گوگل اکاؤنٹ منسلک ہے';

  @override
  String get accountLinkedBody =>
      'آپ کی فصلیں، سپرے کام، منڈی الرٹس، کارٹ اور اسکین گوگل اکاؤنٹ سے محفوظ ہیں اور دوبارہ انسٹال کرنے پر واپس آ جاتے ہیں۔';

  @override
  String get accountContinueWithGoogle => 'گوگل کے ساتھ جاری رکھیں';

  @override
  String get accountSignOutButton => 'سائن آؤٹ';

  @override
  String get accountLinkSuccessMessage =>
      'گوگل اکاؤنٹ منسلک ہو گیا ہے۔ اب آپ کا ڈیٹا محفوظ رہے گا۔';

  @override
  String get accountSwitchSuccessMessage =>
      'گوگل اکاؤنٹ پر سوئچ ہو گیا اور محفوظ ڈیٹا واپس آ گیا ہے۔';

  @override
  String get accountSignOutSuccessMessage =>
      'سائن آؤٹ ہو گیا۔ اس فون پر نیا خالی عارضی سیشن شروع ہو گیا ہے۔';

  @override
  String get accountCancelledMessage => 'گوگل سائن ان منسوخ کر دیا گیا۔';

  @override
  String get accountOfflineError =>
      'انٹرنیٹ کنکشن نہیں ہے۔ انٹرنیٹ آن کر کے دوبارہ کوشش کریں۔';

  @override
  String get accountPlayServicesError =>
      'اس فون پر گوگل پلے سروسز دستیاب نہیں یا اپ ڈیٹ کی ضرورت ہے۔';

  @override
  String get accountUnknownError =>
      'اس وقت گوگل سائن ان مکمل نہ ہو سکا۔ براہِ کرم دوبارہ کوشش کریں۔';

  @override
  String get accountSwitchDialogTitle => 'گوگل اکاؤنٹ پر سوئچ کریں؟';

  @override
  String get accountSwitchDialogBody =>
      'اس گوگل اکاؤنٹ میں پہلے سے فصل گارڈ کا ڈیٹا موجود ہے۔ کیا اس پر سوئچ کریں؟ اس فون کے عارضی سیشن میں موجود ڈیٹا پیچھے رہ جائے گا۔';

  @override
  String accountSwitchDialogDataWarning(int count) {
    return 'اس عارضی سیشن میں $count محفوظ آئٹمز ہیں (کارٹ، کام، الرٹس، آرڈرز یا اسکین)۔';
  }

  @override
  String get accountSwitchConfirmButton => 'اکاؤنٹ تبدیل کریں';

  @override
  String get accountSignOutDialogTitle => 'سائن آؤٹ کریں؟';

  @override
  String get accountSignOutDialogBody =>
      'آپ کا ڈیٹا آپ کے گوگل اکاؤنٹ میں محفوظ رہے گا۔ اس فون پر ایک نیا خالی سیشن شروع ہوگا۔';

  @override
  String get accountInfoBackupTitle => 'گوگل اکاؤنٹ کیوں منسلک کریں؟';

  @override
  String get accountInfoBackupPoint1 =>
      'لنک کرنے سے اس فون کے عارضی سیشن میں موجود سارا ڈیٹا آپ کے اکاؤنٹ میں برقرار رہتا ہے۔';

  @override
  String get accountInfoBackupPoint2 =>
      'نئے فون یا دوبارہ انسٹال کرنے پر اسی گوگل اکاؤنٹ سے سائن ان کرنے سے ڈیٹا واپس آ جاتا ہے۔';

  @override
  String get profileAccountCardTitle => 'اکاؤنٹ اور کلاؤڈ بیک اپ';

  @override
  String get profileAccountStatusAnonymous => 'عارضی سیشن (منسلک نہیں)';

  @override
  String get profileAccountStatusGoogle => 'گوگل اکاؤنٹ منسلک ہے';

  @override
  String debugAccountLine(String type) {
    return 'اکاؤنٹ: $type';
  }

  @override
  String get debugAccountAnonymous => 'anonymous';

  @override
  String get debugAccountGoogle => 'Google';

  @override
  String get notificationsChannelSprayName => 'سپرے کی یاد دہانیاں';

  @override
  String get notificationsChannelSprayDesc =>
      'طے شدہ فصل سپرے کے لیے شام اور وقت شروع ہونے کی یاد دہانیاں';

  @override
  String get notificationsChannelWeatherName => 'موسم اور تبدیلی کے الرٹس';

  @override
  String get notificationsChannelWeatherDesc =>
      'بارش یا خراب موسم کی وجہ سے سپرے کی تاریخ بدلنے کے الرٹس';

  @override
  String get notificationsChannelPriceName => 'منڈی قیمت کے الرٹس';

  @override
  String get notificationsChannelPriceDesc =>
      'جب کسی فصل کا ریٹ آپ کی مقررہ قیمت تک پہنچے';

  @override
  String get notificationsPermissionTitle => 'فصل کے الرٹس آن کریں؟';

  @override
  String get notificationsPermissionBody =>
      'طے شدہ سپرے سے پہلے یاد دہانی، بارش سے سپرے کی تاریخ بدلنے کا الرٹ، اور منڈی قیمت پوری ہونے کی اطلاع وقت پر پائیں۔';

  @override
  String get notificationsPermissionAllow => 'اطلاعات کی اجازت دیں';

  @override
  String get notificationsPermissionNotNow => 'ابھی نہیں';

  @override
  String get notificationsPermissionOpenSettings => 'نوٹیفکیشن سیٹنگز کھولیں';

  @override
  String get notificationsPermissionStatusGranted => 'نوٹیفکیشنز آن ہیں';

  @override
  String get notificationsPermissionStatusNotAsked =>
      'نوٹیفکیشنز ابھی آن نہیں کیے گئے';

  @override
  String get notificationsPermissionStatusDenied => 'نوٹیفکیشنز بند ہیں';

  @override
  String get notificationsPermissionStatusPermanentlyDenied =>
      'فون سیٹنگز میں نوٹیفکیشنز بند ہیں';

  @override
  String get notificationsPermissionDeniedHelper =>
      'تمام سپرے، موسم اور قیمت کے الرٹس پھر بھی ایپ کے اندر اس ان باکس میں آتے رہیں گے۔ آپ جب چاہیں سیٹنگز سے نوٹیفکیشنز آن کر سکتے ہیں۔';

  @override
  String get notificationsTitle => 'اطلاعات';

  @override
  String get notificationsSettingsTooltip => 'نوٹیفکیشن سیٹنگز';

  @override
  String get notificationsMarkAllRead => 'سب پڑھی ہوئی کریں';

  @override
  String get notificationsClearAll => 'سب صاف کریں';

  @override
  String get notificationsClearConfirmTitle => 'اطلاعات صاف کریں؟';

  @override
  String get notificationsClearConfirmBody =>
      'کیا ایپ ان باکس سے تمام پیغامات ہٹا دیے جائیں؟';

  @override
  String get notificationsEmptyTitle => 'ابھی کوئی اطلاع نہیں';

  @override
  String get notificationsEmptySubtitle =>
      'سپرے یاد دہانیاں، موسمی تبدیلی کے الرٹس، اور قیمت کی اطلاعات یہاں آئیں گی۔';

  @override
  String get notificationsLoadError => 'اطلاعات لوڈ نہ ہو سکیں۔';

  @override
  String notificationsUnreadCount(int count) {
    return '$count نئی';
  }

  @override
  String get notificationsTodayLabel => 'آج';

  @override
  String get notificationsYesterdayLabel => 'کل';

  @override
  String get notificationsSimulatedTag => 'فرضی';

  @override
  String get notificationsSampleTag => 'نمونہ ڈیٹا';

  @override
  String notificationsReminderEveningTitle(String subject) {
    return 'کل: $subject پر سپرے';
  }

  @override
  String notificationsReminderEveningBody(String windowLabel) {
    return 'طے شدہ وقت: $windowLabel۔ موسم اور ہدایات دیکھنے کے لیے فصل گارڈ کھولیں۔';
  }

  @override
  String notificationsReminderTodayTitle(String time) {
    return 'آج $time پر سپرے کا وقت شروع ہو گا';
  }

  @override
  String notificationsReminderTodayBody(String subject) {
    return 'فصل/دوائی: $subject۔ ملانے سے پہلے فصل گارڈ میں تفصیل دیکھ لیں۔';
  }

  @override
  String get notificationsWindowMorning => 'صبح';

  @override
  String get notificationsWindowEvening => 'شام';

  @override
  String get notificationsRescheduleSimTitle =>
      'فرضی بارش: سپرے کی تاریخ بدل گئی';

  @override
  String get notificationsRescheduleRealTitle =>
      'موسم کی وجہ سے سپرے کی تاریخ بدل گئی';

  @override
  String notificationsRescheduleSingleBody(
    String crop,
    String oldDate,
    String newDate,
    String reason,
  ) {
    return '$crop کا سپرے $oldDate سے $newDate پر منتقل ہو گیا ($reason)۔';
  }

  @override
  String notificationsRescheduleBatchSimTitle(int count) {
    return 'فرضی بارش: $count سپرے منتقل ہو گئے';
  }

  @override
  String notificationsRescheduleBatchRealTitle(int count) {
    return '$count سپرے کی تاریخیں بدل گئیں';
  }

  @override
  String notificationsRescheduleBatchEntry(
    String crop,
    String oldDate,
    String newDate,
  ) {
    return '$crop: $oldDate ← $newDate';
  }

  @override
  String get notificationsAttentionSimTitle =>
      'فرضی بارش: سپرے پر توجہ درکار ہے';

  @override
  String get notificationsAttentionRealTitle =>
      'سپرے کے لیے آپ کی توجہ درکار ہے';

  @override
  String notificationsAttentionSingleBody(
    String crop,
    String oldDate,
    String reason,
  ) {
    return '$oldDate کا $crop سپرے آپ کی توجہ چاہتا ہے ($reason)۔';
  }

  @override
  String notificationsAttentionBatchBody(int count, String reason) {
    return '$count طے شدہ سپرے پر آپ کی توجہ درکار ہے ($reason)۔';
  }

  @override
  String notificationsPriceTitle(String crop) {
    return '$crop کا مطلوبہ منڈی ریٹ پورا ہو گیا';
  }

  @override
  String notificationsPriceSimTitle(String crop) {
    return 'فرضی قیمت الرٹ: $crop';
  }

  @override
  String notificationsPriceBody(
    String crop,
    String city,
    String price,
    String source,
    String date,
  ) {
    return '$city میں $crop $price تک پہنچ گئی ($source، $date)';
  }

  @override
  String get notificationsPriceSourceSample => 'نمونہ ڈیٹا';

  @override
  String get notificationsPriceSourceSimulated => 'فرضی';

  @override
  String get notificationsSettingsTitle => 'نوٹیفکیشن کی ترتیبات';

  @override
  String get notificationsMasterToggle => 'تمام نوٹیفکیشنز';

  @override
  String get notificationsMasterSubtitle =>
      'اس فون پر تمام یاد دہانیاں اور الرٹس روکنے کے لیے بند کریں';

  @override
  String get notificationsCategoriesHeading => 'نوٹیفکیشن کی اقسام';

  @override
  String get notificationsSprayTimingHeading => 'سپرے یاد دہانی کا وقت';

  @override
  String get notificationsTimingOff => 'بند';

  @override
  String get notificationsTimingMorningOnly => 'صرف صبح (30 منٹ پہلے)';

  @override
  String get notificationsTimingEveningAndMorning => 'پہلی شام + صبح';

  @override
  String get notificationsSendTestButton => 'ٹیسٹ نوٹیفکیشن بھیجیں';

  @override
  String get notificationsTestTitle => 'ٹیسٹ نوٹیفکیشن';

  @override
  String get notificationsTestBody =>
      'یہ فصل گارڈ کا ایک ٹیسٹ نوٹیفکیشن ہے تاکہ تصدیق ہو سکے کہ آپ کے فون پر الرٹس کام کر رہے ہیں۔';

  @override
  String get notificationsTestSentSnack => 'ٹیسٹ نوٹیفکیشن بھیج دیا گیا';

  @override
  String get notificationsBatteryTitle =>
      'بیک گراؤنڈ الرٹس کو فعال رکھیں (Oppo / Realme)';

  @override
  String get notificationsBatteryBody =>
      'کچھ فون بیٹری بچانے کے لیے طے شدہ الرٹس روک دیتے ہیں۔ ایپ سیٹنگز میں فصل گارڈ کے لیے آٹو لانچ اور غیر محدود بیٹری کی اجازت دیں۔';

  @override
  String get notificationsOpenAppSettings => 'ایپ سیٹنگز کھولیں';

  @override
  String get profileNotificationsTitle => 'نوٹیفکیشنز اور الرٹس';

  @override
  String get profileNotificationsSubtitle =>
      'ان باکس، چینلز اور یاد دہانی کا وقت دیکھیں';

  @override
  String get profileDefaultFarmerName => 'کسان';

  @override
  String get profileEmptyTitle => 'ابھی کھیت کی تفصیل درج نہیں';

  @override
  String get profileEmptySubtitle =>
      'مقامی موسم، منڈی اور سپرے مشوروں کے لیے اپنا شہر، رقبہ اور فصلیں شامل کریں۔';

  @override
  String get profileAddProfileCta => 'کھیت کی تفصیل شامل کریں';

  @override
  String get profileEditProfileCta => 'کھیت کی تفصیل بدلیں';

  @override
  String get profileFarmSectionTitle => 'کھیت کی تفصیل';

  @override
  String get profileEditSheetTitle => 'کھیت کی تفصیل تبدیل کریں';

  @override
  String get profileSaveChangesCta => 'تبدیلیاں محفوظ کریں';

  @override
  String get profileSavedSnack => 'کھیت کی تفصیل محفوظ ہو گئی';

  @override
  String get profileSaveError =>
      'کھیت کی تفصیل ابھی محفوظ نہ ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get profileCropsRequiredError => 'کم از کم ایک فصل منتخب کریں';

  @override
  String get profileCityRequiredError => 'اپنا شہر منتخب کریں';

  @override
  String profileAcresValue(String acres) {
    return '$acres ایکڑ';
  }

  @override
  String get profileQuickLinksTitle => 'اکاؤنٹ اور ترجیحات';

  @override
  String get profileVoiceSettingsTitle => 'وائس اسسٹنٹ کی ترتیبات';

  @override
  String get profileVoiceSettingsSubtitle =>
      'وقفے کا دورانیہ، خودکار آواز، رفتار اور معیار';

  @override
  String get profileLanguageTitle => 'ایپ کی زبان';

  @override
  String get profileAboutDataTitle => 'اس ایپ کے ڈیٹا کے بارے میں';

  @override
  String get profileAboutDataSubtitle =>
      'دیکھیں کیا لائیو ہے، کیا محفوظ ہے اور کیا نمونہ یا فرضی ہے';

  @override
  String profileVersionFooter(String version, String build) {
    return 'ورژن $version (بلڈ $build)';
  }

  @override
  String get profilePlanSectionTitle => 'پلان اور سبسکرپشن';

  @override
  String get profilePlanFreeTitle => 'فری';

  @override
  String get profilePlanProTitle => 'پرو';

  @override
  String get profilePlanProDemoLabel => 'پرو (ڈیمو، کوئی ادائیگی نہیں)';

  @override
  String get profilePlanActiveChip => 'فعال';

  @override
  String profilePlanFreeRule(int limit) {
    return 'ماہانہ $limit فصل ڈاکٹر اسکین';
  }

  @override
  String get profilePlanProRule => 'لامحدود فصل ڈاکٹر اسکین';

  @override
  String profilePlanProPricePlanned(int price) {
    return 'ماہانہ $price روپے (تجویز کردہ)';
  }

  @override
  String profilePlanUsageLine(int used, int limit) {
    return '$limit میں سے $used اسکین استعمال ہوئے';
  }

  @override
  String profilePlanDemoUsageLine(int used) {
    return 'اس ماہ $used اسکین استعمال ہوئے';
  }

  @override
  String get profilePlanUpgradeCta => 'پرو لیں یا مفت آزمائیں';

  @override
  String get profilePlanManageCta => 'پلان دیکھیں';

  @override
  String get profilePlanDemoSheetTitle => 'فصل گارڈ پرو';

  @override
  String get profilePlanDemoSheetNotice =>
      'یا ادائیگی کے بغیر اس فون پر ڈیمو پرو آزمائیں (کلاؤڈ پرو واٹس ایپ تصدیق کے بعد فعال ہوتا ہے)۔';

  @override
  String get profilePlanDemoTurnOn => 'پرو آن کریں (ڈیمو)';

  @override
  String get profilePlanDemoTurnOff => 'ڈیمو پرو بند کریں';

  @override
  String get profilePlanCloudProActiveNote =>
      'آپ کے اکاؤنٹ پر کلاؤڈ پرو پلان فعال ہے۔ یہاں کسی تبدیلی کی ضرورت نہیں۔';

  @override
  String get cropDoctorDemoProUnlimited =>
      'پرو (ڈیمو، کوئی ادائیگی نہیں): لامحدود اسکین';

  @override
  String get aboutDataTitle => 'اس ایپ کے ڈیٹا کے بارے میں';

  @override
  String get aboutDataIntro =>
      'فصل گارڈ لائیو ڈیٹا کو نمونے اور فرضی معلومات سے الگ دکھاتا ہے تاکہ آپ کو ہمیشہ اصل صورتحال کا علم رہے۔';

  @override
  String get aboutDataWeatherTitle => 'موسم کی پیش گوئی';

  @override
  String get aboutDataWeatherDesc =>
      'آپ کے شہر کے نقاط کے ذریعے اوپن میٹیو سے براہِ راست 7 دن کا موسم لیا جاتا ہے (کوئی ذاتی معلومات نہیں بھیجی جاتیں)۔';

  @override
  String aboutDataWeatherLive(String time) {
    return 'اوپن میٹیو سے لائیو • اپڈیٹ $time';
  }

  @override
  String aboutDataWeatherCached(String time) {
    return 'اوپن میٹیو کا آف لائن ریکارڈ • آخری اپڈیٹ $time';
  }

  @override
  String get aboutDataWeatherLoading =>
      'اوپن میٹیو کا لائیو موسم چیک کیا جا رہا ہے...';

  @override
  String get aboutDataWeatherUnavailable =>
      'ابھی موسم دستیاب نہیں (پچھلے 6 گھنٹوں کا آف لائن ریکارڈ موجود نہیں)۔';

  @override
  String get aboutDataMandiTitle => 'منڈی ریٹس اور فروخت کا مشورہ';

  @override
  String get aboutDataMandiDesc =>
      'ریٹس ایڈمن کے ذریعے یا نامزد ذریعے اور تاریخ کے ساتھ درج کیے جاتے ہیں۔ پرانے پسِ منظر ریکارڈ میں نمونہ ڈیٹا شامل ہو سکتا ہے۔';

  @override
  String aboutDataMandiRecorded(
    String crop,
    String city,
    String price,
    String date,
    String source,
  ) {
    return 'تازہ ریکارڈ ($crop، $city): $price بتاریخ $date • ذریعہ: $source';
  }

  @override
  String get aboutDataMandiSampleHistoryNote =>
      'چارٹ کے ریکارڈ میں نمونہ ڈیٹا بھی شامل ہے۔';

  @override
  String aboutDataMandiNoPrice(String crop, String city) {
    return '$city میں $crop کا کوئی ریٹ درج نہیں ہے۔';
  }

  @override
  String get aboutDataMandiLoading => 'تازہ منڈی ریٹس چیک کیے جا رہے ہیں...';

  @override
  String get aboutDataSourceSample => 'نمونہ ڈیٹا';

  @override
  String get aboutDataCatalogTitle => 'فصل اور علاج کی فہرست';

  @override
  String get aboutDataCatalogDesc =>
      'مصنوعات، بیماریاں اور علاج کلاؤڈ فائر اسٹور، آف لائن کاپی یا شامل نمونہ کیٹلاگ سے لوڈ ہوتے ہیں۔';

  @override
  String aboutDataCatalogVerifiedCount(int verified, int total) {
    return 'ماہرین کے تصدیق شدہ علاج: $total میں سے $verified';
  }

  @override
  String get aboutDataCatalogUnverifiedNote =>
      'جن خوراکوں پر ماہر کی تصدیق درج نہیں، استعمال سے پہلے زرعی ماہر سے ضرور تصدیق کریں۔';

  @override
  String get aboutDataStoreTitle => 'ایگری اسٹور اور آرڈرز';

  @override
  String get aboutDataStoreDesc =>
      'اسٹور کے آرڈرز کیش آن ڈیلیوری کا فرضی نمونہ ہیں۔ کوئی حقیقی ادائیگی نہیں لی جاتی اور کچھ ڈیلیور نہیں ہوتا۔';

  @override
  String get aboutDataAiTitle => 'وائس اسسٹنٹ اور فصل ڈاکٹر';

  @override
  String get aboutDataAiDesc =>
      'آواز کے سوالات اور پتوں کی تصاویر تجزیے کے لیے گوگل اے آئی کو بھیجی جاتی ہیں۔ آڈیو ریکارڈنگ عارضی ہوتی ہے اور فوراً حذف کر دی جاتی ہے۔';

  @override
  String get aboutDataAiBetterVoiceOn =>
      'بہتر (آن لائن) اردو آواز آن ہے: جواب کا متن بولنے کے لیے گوگل کو بھیجا جاتا ہے۔';

  @override
  String get aboutDataAiBetterVoiceOff =>
      'فون کی آواز فعال ہے: جواب کا متن آن لائن بھیجے بغیر آپ کے فون پر بولا جاتا ہے۔';

  @override
  String get aboutDataAccountTitle => 'اکاؤنٹ، لاگ ان اور پلان';

  @override
  String get aboutDataAccountDesc =>
      'اپنی پروفائل اور ڈیٹا محفوظ و ہم آہنگ رکھنے کے لیے شروع میں یا اکاؤنٹ اسکرین سے گوگل سائن اِن کریں، یا بطور مہمان اسی فون پر جاری رکھیں۔';

  @override
  String get aboutDataAccountGoogle => 'اکاؤنٹ بیک اپ: گوگل اکاؤنٹ منسلک ہے';

  @override
  String get aboutDataAccountAnonymous =>
      'اکاؤنٹ بیک اپ: صرف اس فون پر عارضی سیشن';

  @override
  String aboutDataStatusPlanLine(String planLabel) {
    return 'موجودہ پلان: $planLabel';
  }

  @override
  String get adminDemoControlsTitle => 'ڈیمو کنٹرولز';

  @override
  String get adminDemoControlsSubtitle =>
      'موسم ری شیڈول، منڈی قیمت اور ٹیسٹ نوٹیفکیشن آزمانے کے لیے صرف ایڈمن ٹولز (کسان اسکرینز سے ہٹائے گئے)۔';

  @override
  String get adminDemoRainTitle => 'پیش گوئی میں فرضی بارش';

  @override
  String get adminDemoRainBody =>
      'منتخب دن پر عارضی شدید بارش لگا کر اسپرے شیڈولر کا آٹو ری شیڈول چلاتا ہے۔';

  @override
  String get adminDemoRainNoForecast =>
      'اس وقت لائیو موسم دستیاب نہیں؛ بارش کی جانچ سے پہلے موسم ریفریش کریں۔';

  @override
  String get adminDemoRainClearedSnack => 'فرضی بارش صاف کر دی گئی۔';

  @override
  String get adminDemoPriceTitle => 'منڈی ریٹ میں فرضی اضافہ';

  @override
  String get adminDemoPriceBody =>
      'منتخب فصل اور شہر کے لیے عارضی ریٹ بڑھا کر قیمت الرٹس چیک کرتا ہے۔';

  @override
  String adminDemoPriceAppliedSnack(String crop, String city) {
    return '$city میں $crop کے لیے فرضی قیمت لاگو ہو گئی۔';
  }

  @override
  String get adminDemoPriceClearedSnack => 'فرضی منڈی اضافہ صاف کر دیا گیا۔';

  @override
  String get adminDemoNotifTitle => 'ٹیسٹ نوٹیفکیشن';

  @override
  String get adminDemoNotifBody =>
      'اس فون پر آواز اور ان باکس الرٹ چیک کرنے کے لیے ایک نمونہ نوٹیفکیشن بھیجتا ہے۔';

  @override
  String get homeGreetingMorning => 'صبح بخیر';

  @override
  String get homeGreetingAfternoon => 'دوپہر بخیر';

  @override
  String get homeGreetingEvening => 'شام بخیر';

  @override
  String homeGreetingMorningName(String name) {
    return 'صبح بخیر، $name';
  }

  @override
  String homeGreetingAfternoonName(String name) {
    return 'دوپہر بخیر، $name';
  }

  @override
  String homeGreetingEveningName(String name) {
    return 'شام بخیر، $name';
  }

  @override
  String get homeTodaysFocusTitle => 'آج کی اہم توجہ';

  @override
  String get homeFocusPriceAlertBadge => 'قیمت الرٹ';

  @override
  String homeFocusPriceTargetSubtitle(String crop, String city) {
    return '$city میں $crop کا ہدف پورا ہوا۔ فروخت مشورہ دیکھیں۔';
  }

  @override
  String get homeFocusNeedsAttentionBadge => 'توجہ درکار';

  @override
  String homeFocusSprayTodayTitle(String crop) {
    return 'آج اسپرے طے ہے: $crop';
  }

  @override
  String homeFocusSprayTomorrowTitle(String crop) {
    return 'کل اسپرے طے ہے: $crop';
  }

  @override
  String homeFocusSpraySubtitle(String window) {
    return '$window • شیڈولر کھولنے کے لیے ٹیپ کریں';
  }

  @override
  String homeFocusNeedsAttentionTitle(String crop) {
    return 'اسپرے پر توجہ درکار ہے: $crop';
  }

  @override
  String get homeFocusNeedsAttentionBody =>
      'موسم یا شیڈول بدل گیا ہے۔ محفوظ اسپرے وقت دیکھیں۔';

  @override
  String get homeFocusWeatherWarningTitle => 'موسمی انتباہ';

  @override
  String get homeFocusWeatherWarningCta => 'شیڈول دیکھیں';

  @override
  String get homeFocusAllClearTitle => 'آج سب ٹھیک ہے';

  @override
  String get homeFocusAllClearBody =>
      'کوئی فوری الرٹ نہیں۔ پتے کی تصویر چیک کرنے کے لیے کراپ ڈاکٹر کھولیں۔';

  @override
  String get homeFocusAllClearCta => 'فصل اسکین کریں';

  @override
  String get homeQuickStore => 'زرعی اسٹور';

  @override
  String get homeSeeAllAction => 'سب دیکھیں';

  @override
  String get homeAddCropsTitle => 'اپنی فصلیں شامل کریں';

  @override
  String get homeAddCropsSubtitle =>
      'موزوں الرٹس کے لیے گندم، کپاس، چاول یا دیگر فصلیں منتخب کریں۔';

  @override
  String get homeAddCropsCta => 'فصلیں منتخب کریں';

  @override
  String homeCropStatusNextSpray(String date) {
    return 'اسپرے $date';
  }

  @override
  String get homeMandiSnapshotTitle => 'منڈی کا حال';

  @override
  String get homeMandiOpenAdvisor => 'ایڈوائزر کھولیں';

  @override
  String get homeMandiNoChange => 'کوئی تبدیلی نہیں';

  @override
  String get homeAlertsViewAll => 'سب دیکھیں';

  @override
  String get homeQuickScanSubtitle => 'پتے کی تصویر سے جانچ';

  @override
  String get homeQuickVoiceSubtitle => 'اردو یا انگلش میں پوچھیں';

  @override
  String get productPackIllustrationCaption =>
      'پیک کی علامتی تصویر، اصل فوٹو نہیں ہے۔';

  @override
  String get paymentJazzCashTitle => 'JazzCash';

  @override
  String get paymentJazzCashDesc =>
      'جاز کیش اکاؤنٹ میں رقم بھیج کر واٹس ایپ پر اسکرین شاٹ بھیجیں';

  @override
  String get paymentEasyPaisaTitle => 'EasyPaisa';

  @override
  String get paymentEasyPaisaDesc =>
      'ایزی پیسہ اکاؤنٹ میں رقم بھیج کر واٹس ایپ پر اسکرین شاٹ بھیجیں';

  @override
  String get paymentSendToAccountHint => 'آرڈر کی کل رقم اس اکاؤنٹ پر بھیجیں';

  @override
  String get paymentAccountTitleLabel => 'اکاؤنٹ ٹائٹل (نام)';

  @override
  String get paymentAccountNumberLabel => 'اکاؤنٹ نمبر';

  @override
  String get paymentCopyNumberButton => 'کاپی کریں';

  @override
  String paymentAccountCopied(String number) {
    return 'اکاؤنٹ نمبر کاپی ہو گیا: $number';
  }

  @override
  String paymentWhatsAppInstruction(String whatsapp) {
    return 'ادائیگی کے بعد تصدیق کے لیے اسکرین شاٹ واٹس ایپ ($whatsapp) پر بھیجیں۔';
  }

  @override
  String get paymentSendWhatsAppButton => 'واٹس ایپ پر اسکرین شاٹ بھیجیں';

  @override
  String paymentWhatsAppOpenError(String whatsapp) {
    return 'واٹس ایپ نہیں کھل سکا۔ براہ کرم $whatsapp پر اسکرین شاٹ بھیجیں۔';
  }

  @override
  String cartPlaceOrderWalletCta(String method) {
    return 'آرڈر درج کریں ($method)';
  }

  @override
  String paymentConfirmWalletLine(String amount, String method, String number) {
    return 'یہ آرڈر کرنے کے بعد $amount بذریعہ $method ($number) بھیجیں اور اسکرین شاٹ واٹس ایپ پر ارسال کریں۔';
  }

  @override
  String get paymentStatusPendingTitle => 'ادائیگی کی تصدیق جاری ہے';

  @override
  String get paymentStatusPendingBody =>
      'اپنی ادائیگی کا اسکرین شاٹ واٹس ایپ پر بھیجیں۔ ایڈمن کی منظوری کے بعد آپ کا آرڈر پیک ہو گا۔';

  @override
  String get paymentStatusApprovedTitle => 'ادائیگی کی تصدیق مکمل ہو گئی';

  @override
  String get paymentStatusRejectedTitle => 'ادائیگی کی تصدیق میں مسئلہ';

  @override
  String get paymentStatusRejectedBody =>
      'براہ کرم نیچے ایڈمن کا پیغام دیکھیں اور واضح اسکرین شاٹ دوبارہ واٹس ایپ کریں۔';

  @override
  String get orderAdminNoteLabel => 'ایڈمن کی جانب سے اپڈیٹ';

  @override
  String get orderRefreshStatusTooltip => 'اسٹیٹس ریفریش کریں';

  @override
  String get adminPaymentsTitle => 'آرڈر پیمنٹ منظوری';

  @override
  String get adminPaymentsSubtitle =>
      'واٹس ایپ پر موصول جاز کیش اور ایزی پیسہ اسکرین شاٹس کی تصدیق کریں، اپڈیٹ پیغام لکھیں اور آرڈر منظور یا اپڈیٹ کریں۔';

  @override
  String get adminPaymentsRefreshButton => 'آرڈرز ریفریش کریں';

  @override
  String get adminPaymentsEmpty =>
      'فی الحال تصدیق کے لیے کوئی جاز کیش یا ایزی پیسہ آرڈر موجود نہیں۔';

  @override
  String get adminPaymentsNoteLabel => 'کسان کے لیے اپڈیٹ پیغام (اختیاری)';

  @override
  String get adminPaymentsApprovePackButton => 'منظور کریں اور پیک کریں';

  @override
  String get adminPaymentsApproveProButton => 'پرو پلان منظور کریں';

  @override
  String get adminPaymentsProTag => 'پرو پلان سبسکرپشن';

  @override
  String get adminPaymentsRejectButton => 'مسترد کریں';

  @override
  String get adminPaymentsAdvanceButton => 'اگلا مرحلہ';

  @override
  String adminPaymentsUpdatedSnack(String orderId) {
    return 'آرڈر $orderId کا اسٹیٹس اپڈیٹ کر دیا گیا۔';
  }

  @override
  String get proPaymentSectionTitle => 'جاز کیش یا ایزی پیسہ سے ادائیگی کریں';

  @override
  String get proPaymentSectionSubtitle =>
      'والٹ منتخب کریں، رقم بھیجیں اور واٹس ایپ پر اسکرین شاٹ ارسال کر کے کلاؤڈ پرو حاصل کریں۔';

  @override
  String get proRequestWhatsAppCta =>
      'پرو درخواست دیں اور واٹس ایپ پر اسکرین شاٹ بھیجیں';

  @override
  String get proResendWhatsAppShort => 'واٹس ایپ بھیجیں';

  @override
  String get proPaymentSubmitError =>
      'اس وقت پرو درخواست جمع نہیں ہو سکی۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔';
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
  String get statusHealthy => 'Sehatmand';

  @override
  String get statusAttention => 'Tawajjoh Zaroori';

  @override
  String get statusWarning => 'Khatra / Alert';

  @override
  String get sponsoredPartner => 'Sponsored / Verified Partner';

  @override
  String get demoDataBadge => 'Market Reference';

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
  String get loginTitle => 'FasalGuard mein Sign In Karein';

  @override
  String get loginSubtitle =>
      'Apni zameen ki tafseel, fasal scan, spray plan aur alerts mehfooz rakhne ke liye Google se sign in karein.';

  @override
  String get loginBenefitBackup =>
      'Naya phone ya reinstall par farm data mehfooz';

  @override
  String get loginBenefitRestore =>
      'Apna purana account ek tap mein wapas paayein';

  @override
  String get loginPrivacyNote =>
      'Aap ka email private rehta hai aur kisi ko nahi dikhaya jata.';

  @override
  String get loginContinueGuest => 'Mehman ke taur par jari rakhein';

  @override
  String get loginGuestHint =>
      'Mehman ka data sirf is phone par rahega jab tak aap Profile mein Google link na karein.';

  @override
  String get phoneNumberHint => '3001234567';

  @override
  String get phoneErrorInvalidPrefix => 'Number 3 ya 03 se shuru hona chahiye';

  @override
  String get phoneErrorTooShort =>
      'Mobile number chhota hai (10 hindse likhein)';

  @override
  String get phoneErrorTooLong => 'Mobile number zyada lamba hai';

  @override
  String get cartPhoneOptionalHint => 'Delivery rabte ke liye (ikhtiyari)';

  @override
  String get farmSetupTitle => 'Zameen aur Fasal ki Tafseel';

  @override
  String get farmSetupSubtitle =>
      'Behtar mashware ke liye apni zameen aur fasal ki tafseel likhein';

  @override
  String get fullNameLabel => 'Kisan ka Naam';

  @override
  String get fullNameHint => 'Maslan: Muhammad Ali';

  @override
  String get fullNameError => 'Naam 2 se 60 huroof ke darmiyan likhein';

  @override
  String get cityLabel => 'Shehr / Zila';

  @override
  String get cityHint => 'Apna shehr chunein';

  @override
  String get landSizeLabel => 'Zameen ka Raqba (Acre)';

  @override
  String get landSizeError => 'Raqba 0.5 se 500 acre ke darmiyan likhein';

  @override
  String get cropsLabel => 'Mojooda Faslein (kam az kam 1 chunein)';

  @override
  String get cropWheat => 'Gandum';

  @override
  String get cropRice => 'Chawal';

  @override
  String get cropCotton => 'Kapas';

  @override
  String get cropSugarcane => 'Ganna';

  @override
  String get cropMaize => 'Makai';

  @override
  String get saveAndContinueLabel => 'Save Karein aur Aagay Barhein';

  @override
  String get resetOnboardingLabel => 'Onboarding Reset Karein';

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
  String get cropDoctorFullTitle => 'Fasal Doctor';

  @override
  String get mandiRatesTitle => 'Mandi Rate';

  @override
  String get agriStoreTitle => 'Zarai Store';

  @override
  String get farmerProfileTitle => 'Meri Profile';

  @override
  String get voiceAssistantLabel => 'Awaaz se Madad';

  @override
  String comingInModule(int module) {
    return 'Module $module mein shamil hoga';
  }

  @override
  String greetingFirstName(String name) {
    return 'Assalam o Alaikum, $name';
  }

  @override
  String get todayLabel => 'Aaj';

  @override
  String get fiveDayForecastTitle => '5 Din ka Mausam';

  @override
  String get weatherRainChanceLabel => 'Barish';

  @override
  String get weatherWindLabel => 'Hawa';

  @override
  String get weatherHumidityLabel => 'Nami';

  @override
  String weatherLastUpdatedOffline(String time) {
    return 'Aakhri update $time (offline)';
  }

  @override
  String get weatherUnavailableTitle =>
      'Mausam dastiyab nahi. Apna internet check karein.';

  @override
  String get weatherTimeoutTitle =>
      'Mausam load hone mein dair ho rahi hai. Dobara koshish karein.';

  @override
  String get retryLabel => 'Dobara Koshish';

  @override
  String get weatherClear => 'Saaf Aasman';

  @override
  String get weatherPartlyCloudy => 'Halkay Baadal';

  @override
  String get weatherCloudy => 'Baadal';

  @override
  String get weatherFog => 'Dhund';

  @override
  String get weatherDrizzle => 'Boonda Baandi';

  @override
  String get weatherRain => 'Barish';

  @override
  String get weatherHeavyRain => 'Tez Barish';

  @override
  String get weatherThunderstorm => 'Garaj Chamak aur Toofan';

  @override
  String get weatherSnow => 'Baraf Bari';

  @override
  String get weatherUnknown => 'Na-maloom Mausam';

  @override
  String get spraySafeMorning =>
      'Aaj spray mehfooz hai (behtar waqt subah 6–10 baje)';

  @override
  String get spraySafeEvening =>
      'Aaj spray mehfooz hai (behtar waqt shaam 4–7 baje)';

  @override
  String sprayCautionPrefix(String reasons) {
    return 'Ehtiyat karein: $reasons';
  }

  @override
  String sprayAvoidRain(String day) {
    return '$day ko barish ka imkan hai: spray na karein';
  }

  @override
  String sprayAvoidGeneral(String reasons) {
    return 'Aaj spray na karein: $reasons';
  }

  @override
  String get sprayReasonRain => 'barish ka imkan';

  @override
  String get sprayReasonWind => 'tez hawa';

  @override
  String get sprayReasonHeat => 'tez garmi';

  @override
  String get sprayReasonNoData => 'mausam ka data mojood nahi';

  @override
  String get weekdayMonShort => 'Peer';

  @override
  String get weekdayTueShort => 'Mangal';

  @override
  String get weekdayWedShort => 'Budh';

  @override
  String get weekdayThuShort => 'Jumme';

  @override
  String get weekdayFriShort => 'Jummah';

  @override
  String get weekdaySatShort => 'Hafta';

  @override
  String get weekdaySunShort => 'Itwar';

  @override
  String get weekdayMonFull => 'Peer';

  @override
  String get weekdayTueFull => 'Mangal';

  @override
  String get weekdayWedFull => 'Budh';

  @override
  String get weekdayThuFull => 'Jummerat';

  @override
  String get weekdayFriFull => 'Jummah';

  @override
  String get weekdaySatFull => 'Hafta';

  @override
  String get weekdaySunFull => 'Itwar';

  @override
  String get myCropsTitle => 'Meri Faslein';

  @override
  String get noScansYet => 'Abhi koi scan nahi';

  @override
  String get agentAlertsTitle => 'Agent Alerts';

  @override
  String rainAlertBody(String day, int prob) {
    return '$day ko barish ka imkan ($prob%): us din spray na karein';
  }

  @override
  String get noAlertsBody =>
      'Is waqt koi alert nahi. FasalGuard mausam par nazar rakhay hue hai.';

  @override
  String get quickActionsTitle => 'Fori Kaam';

  @override
  String get actionScanLeaf => 'Patta Scan Karein';

  @override
  String get actionMandiRates => 'Mandi Rate';

  @override
  String get actionSpraySchedule => 'Spray Schedule';

  @override
  String get actionVoiceAssistant => 'Awaaz se Poochein';

  @override
  String pricePkr(String amount) {
    return 'Rs. $amount';
  }

  @override
  String get storeDemoStrip => 'Cash on Delivery Agri-Store';

  @override
  String get orderDemoTracking => 'Order Status Tracking';

  @override
  String get storeSearchHint =>
      'Adwiyaat, khaad, beej ya ajza talash karein...';

  @override
  String get storeCategoryAll => 'Sab';

  @override
  String get storeCategoryPesticides => 'Zarai Adwiyaat';

  @override
  String get storeCategoryFertilizers => 'Khaadein';

  @override
  String get storeCategorySeeds => 'Beej';

  @override
  String get storeForMyCrops => 'Meri faslon ke liye';

  @override
  String get storeSortLabel => 'Tarteeb';

  @override
  String get storeSortRelevance => 'Munasib tareen';

  @override
  String get storeSortPriceLowHigh => 'Qeemat: Kam se Zyada';

  @override
  String get storeSortPriceHighLow => 'Qeemat: Zyada se Kam';

  @override
  String get storeSortRating => 'Behtareen Rating';

  @override
  String get storeFeaturedPartners => 'Numayan Partners';

  @override
  String get storeAddButton => 'Shamil Karein';

  @override
  String get storeOutOfStock => 'Stock Khatam';

  @override
  String get storeEmptyTitle => 'Koi product nahi mila';

  @override
  String get storeClearFilters => 'Filters Saaf Karein';

  @override
  String get storeLoadError => 'Store ki fehrist load nahi ho saki.';

  @override
  String get storeCartAdded => 'Cart mein shamil ho gaya';

  @override
  String get storeMaxQtyReached => 'Fi item zyada se zyada 10 ki ijazat hai';

  @override
  String get storeCartTooltip => 'Cart';

  @override
  String get storeMyOrdersTooltip => 'Mere Orders';

  @override
  String get productActiveIngredient => 'Muassar juzz';

  @override
  String get productPackSize => 'Pack size';

  @override
  String get productBrandLabel => 'Brand';

  @override
  String get productDeliveryOneDay => 'Mutawaqqa delivery: 1 din';

  @override
  String productDeliveryDays(int days) {
    return 'Mutawaqqa delivery: $days din';
  }

  @override
  String get productGoodFor => 'Mufeed baraye';

  @override
  String get productSafetyWarning =>
      'Label parhein. Dastane aur mask pehnein. Bachon aur pani ke zaraiye se door rakhein.';

  @override
  String get productAddToCart => 'Cart mein shamil karein';

  @override
  String get productQuantityLabel => 'Tadad';

  @override
  String get productLoadError => 'Product ki tafseel load nahi ho saki.';

  @override
  String get cartTitle => 'Mera Cart';

  @override
  String get myOrdersTitle => 'Mere Orders';

  @override
  String get cartEmptyTitle => 'Aap ka cart khali hai';

  @override
  String get cartEmptySubtitle =>
      'Beej, khaad aur fasal ki hifazati adwiyaat dekhein.';

  @override
  String get cartBrowseStore => 'Store Dekhein';

  @override
  String get cartAddedByAgent => 'FasalGuard agent ne shamil kiya';

  @override
  String get cartReviewBeforeOrdering => 'Order se pehle jaiza lein';

  @override
  String get cartNoLongerAvailable => 'Ab dastiyab nahi';

  @override
  String get cartRemoveItem => 'Hatayein';

  @override
  String get cartItemRemoved => 'Item cart se hata diya gaya';

  @override
  String get cartUndo => 'Wapas Layein';

  @override
  String get cartDeliveryDetails => 'Delivery ki Tafseelat';

  @override
  String get cartCityLabel => 'Shehar';

  @override
  String get cartAddressLabel => 'Delivery ka Pata';

  @override
  String get cartAddressHint => 'Ghar, chak, gaon ya qareebi nishani likhein';

  @override
  String get cartAddressError => 'Kam az kam 5 harf ka pata likhein';

  @override
  String get cartPhoneLabel => 'Rabta Number';

  @override
  String get cartPaymentMethodTitle => 'Adaigi ka Tariqa';

  @override
  String get cartCashOnDelivery => 'Cash on Delivery (Naqd Adaigi)';

  @override
  String get cartCashOnDeliveryDesc => 'Parcel milne par naqd raqam ada karein';

  @override
  String get cartSummaryTitle => 'Qeemat ka Khulasa';

  @override
  String get cartSubtotal => 'Zaili Kul';

  @override
  String get cartDeliveryFeeDemo => 'Delivery fee';

  @override
  String get cartFree => 'Muft';

  @override
  String cartFreeDeliveryHint(String amount) {
    return 'Muft delivery ke liye $amount mazeed shamil karein';
  }

  @override
  String get cartTotal => 'Kul Raqam';

  @override
  String get cartPlaceOrderCta => 'Order Karein (Cash on Delivery)';

  @override
  String get cartInvalidRemoveUnavailable =>
      'Order karne se pehle ghair-dastiyab items hatayein';

  @override
  String get cartInvalidOutOfStock =>
      'Order karne se pehle out-of-stock items hatayein';

  @override
  String get cartInvalidCity =>
      'Order karne se pehle apna shehar muntakhib karein';

  @override
  String get cartConfirmTitle => 'Order ki Tasdeeq Karein';

  @override
  String cartConfirmPayLine(String total) {
    return 'Delivery par $total naqd ada karein';
  }

  @override
  String get cartConfirmButton => 'Order Pakka Karein';

  @override
  String get cartCancelButton => 'Mansookh Karein';

  @override
  String get orderPlacedHeader => 'Order darj ho gaya';

  @override
  String get orderIdLabel => 'Order ID';

  @override
  String get orderStatusPlaced => 'Order Darj';

  @override
  String get orderStatusPacked => 'Pack Ho Gaya';

  @override
  String get orderStatusOutForDelivery => 'Delivery ke liye Rawana';

  @override
  String get orderStatusDelivered => 'Deliver Ho Gaya';

  @override
  String get orderSkipNextStepDemo => 'Agle marhale par jayein';

  @override
  String get orderItemsTitle => 'Order ke Items';

  @override
  String get orderEmptyTitle => 'Abhi koi order nahi';

  @override
  String get orderEmptySubtitle =>
      'Aap ke Cash on Delivery orders yahan nazar aayenge.';

  @override
  String get orderSingleItemCount => '1 item';

  @override
  String orderMultipleItemsCount(int count) {
    return '$count items';
  }

  @override
  String get orderNotFound => 'Order nahi mila';

  @override
  String get orderSimulatedStepTag => 'Status marhala';

  @override
  String get orderViewAll => 'Tamam Orders Dekhein';

  @override
  String mandiRatePerMann(String amount) {
    return 'Rs. $amount / mann';
  }

  @override
  String get mandiPerMannUnit => 'fi 40 kg (mann)';

  @override
  String get mandiUpdatedToday => 'Aaj update hua';

  @override
  String get mandiCropLabel => 'Fasal';

  @override
  String get mandiChartTitle => 'Qeemat ka Rujhan';

  @override
  String get mandiSevenDays => '7 Din';

  @override
  String get mandiThirtyDays => '30 Din';

  @override
  String get mandiChartMin => 'Kam az kam';

  @override
  String get mandiChartMax => 'Zyada se zyada';

  @override
  String get mandiChartEmpty => 'Qeemat ki tareekh dastiyab nahi';

  @override
  String get mandiNearestMandisTitle => 'Qareebi Mandiyan';

  @override
  String mandiAllCropsInCityTitle(String city) {
    return '$city mein tamam faslein';
  }

  @override
  String get mandiDistanceZero => 'Aap ka shehar';

  @override
  String mandiDistanceKm(String km) {
    return '$km km door';
  }

  @override
  String get mandiOpenAdvisorCta => 'Hadaf ki Qeemat / Farokht Mashwara';

  @override
  String get mandiLoadError => 'Mandi rates load nahi ho sake.';

  @override
  String get mandiEmptyTitle => 'Mandi rates dastiyab nahi';

  @override
  String get mandiSimulatedBadge => 'Simulated event';

  @override
  String get sellAdvisorTitle => 'Farokht ka Mashwara';

  @override
  String get sellTargetPriceLabel => 'Hadaf ki Qeemat (Rs. / mann)';

  @override
  String get sellTargetDecreaseTooltip => 'Hadaf 50 kam karein';

  @override
  String get sellTargetIncreaseTooltip => 'Hadaf 50 barhayein';

  @override
  String get sellCurrentPriceLabel => 'Maujooda Qeemat';

  @override
  String get sellProgressLabel => 'Maujooda banam Hadaf';

  @override
  String sellGapBelow(String amount, String pct) {
    return 'Hadaf se $amount kam ($pct%)';
  }

  @override
  String sellGapMetOrAbove(String amount) {
    return 'Hadaf poora ho gaya (+$amount)';
  }

  @override
  String get sellDecisionSellNow => 'ABHI BECHEIN';

  @override
  String get sellDecisionHold => 'INTEZAAR KAREIN';

  @override
  String get sellDecisionNoConclusion => 'Koi Hatmi Faisla Nahi';

  @override
  String get sellReasonInsufficientData =>
      'Faisle ke liye pichle 14 dinon mein kam az kam 5 din ka qeemat record zaroori hai.';

  @override
  String get sellReasonStaleData =>
      'Aakhri darj qeemat 3 din se zyada purani hai — faisle se pehle naya mandi rate aane dein.';

  @override
  String get sellReasonInvalidInput =>
      'Durust target qeemat darj karein aur mandi data check karein.';

  @override
  String get sellReasonTargetReached =>
      'Aaj ka mandi rate aap ke hadaf tak pahunch gaya ya us se barh gaya hai.';

  @override
  String get sellReasonNearTargetAndFalling =>
      'Qeemat hadaf ke bilkul qareeb (97%+) hai aur gir rahi hai — abhi bechna behtar hai.';

  @override
  String sellReasonBelowTarget(String amount) {
    return 'Maujooda mandi rate abhi aap ke hadaf se $amount kam hai.';
  }

  @override
  String get sellReasonApproachingTarget =>
      'Qeemat aap ke hadaf ke 5% ke andar hai aur oopar ja rahi hai.';

  @override
  String sellReasonTrendRising(String slope) {
    return '7 din ka rujhan oopar ki taraf hai ($slope% / din).';
  }

  @override
  String sellReasonTrendFlat(String slope) {
    return '7 din ka rujhan mustahkam hai ($slope% / din).';
  }

  @override
  String sellReasonTrendFalling(String slope) {
    return '7 din ka rujhan neeche ki taraf hai ($slope% / din).';
  }

  @override
  String sellNearestMandiLine(String market, String distance) {
    return 'Qareebi mandi: $market ($distance)';
  }

  @override
  String sellBetterPriceNearby(String market, String delta, String distance) {
    return '$market mein behtar rate hai (+$delta, $distance)';
  }

  @override
  String get sellSaveAlertCta => 'Qeemat Alert Mehfooz Karein';

  @override
  String sellAlertSavedSnack(String crop, String city) {
    return '$city mein $crop ka alert save ho gaya';
  }

  @override
  String get sellAlertErrorPositive => 'Sifar se zyada sahi raqam likhein';

  @override
  String sellAlertErrorOutOfRange(String min, String max) {
    return 'Hadaf $min se $max ke darmiyan hona chahiye (50%–200%)';
  }

  @override
  String get sellAlertErrorMaxActive =>
      'Zyada se zyada 10 active alerts ho sakte hain. Pehle koi purana hatayein.';

  @override
  String get sellMyAlertsTitle => 'Mere Alerts';

  @override
  String get sellNoAlertsYet => 'Abhi koi qeemat alert save nahi';

  @override
  String get sellAlertStatusActive => 'Active';

  @override
  String get sellAlertStatusTriggered => 'Triggered';

  @override
  String get sellAlertStatusCancelled => 'Mansookh';

  @override
  String sellAlertTriggeredDetail(String price, String time) {
    return '$time par $price tak pahuncha';
  }

  @override
  String get sellAlertCancelTooltip => 'Alert mansookh karein';

  @override
  String get sellAlertDeleteTooltip => 'Alert delete karein';

  @override
  String get sellSimulatePriceHitCta => 'Simulate Price Hit';

  @override
  String get sellResetSimulationCta => 'Simulation Reset Karein';

  @override
  String homeTriggeredPriceAlert(String crop, String price, String city) {
    return '$city mein $crop ki qeemat $price tak pahunch gayi: Abhi bechein?';
  }

  @override
  String get homeAlertViewAction => 'Dekhein';

  @override
  String get schedulerTitle => 'Spray Scheduler';

  @override
  String schedulerLiveWeatherCity(String city) {
    return '$city ka live mausam';
  }

  @override
  String get schedulerSimulatedTag => 'Simulated';

  @override
  String get schedulerDosageDemoDisclaimer =>
      'Miqdar ki rahnumai: mahir-e-ziraat se tasdeeq zaroor karein';

  @override
  String get schedulerWindowMorning => 'Subah 6:00–10:00';

  @override
  String get schedulerWindowEvening => 'Shaam 4:00–7:00';

  @override
  String schedulerDayGoodBanner(String window) {
    return 'Spray ke liye acha din, behtareen waqt $window';
  }

  @override
  String schedulerDayCautionBanner(String reasons, String window) {
    return 'Ehtiyat ($reasons), behtar waqt $window';
  }

  @override
  String schedulerDayAvoidBanner(String reasons) {
    return 'Spray se parhez karein ($reasons)';
  }

  @override
  String schedulerDayTasksCount(int count) {
    return 'Is din $count spray schedule hain';
  }

  @override
  String get schedulerPlannedSpraysTitle => 'Tay Shuda Spray';

  @override
  String get schedulerEmptyTitle => 'Abhi koi spray schedule nahi';

  @override
  String get schedulerEmptySubtitle =>
      'Mausam ke mehfooz auqat ke mutabiq spray plan banayein.';

  @override
  String get schedulerPlanFirstCta => 'Pehla spray schedule karein';

  @override
  String get schedulerAddSprayCta => 'Naya Spray Shamil Karein';

  @override
  String get schedulerManagementReminder =>
      'Hifazati yaad-dehanni (baghair chemical spray)';

  @override
  String get schedulerStatusScheduled => 'Scheduled';

  @override
  String get schedulerStatusRescheduled => 'Tabdeel Shuda';

  @override
  String get schedulerStatusCompleted => 'Mukammal';

  @override
  String get schedulerStatusCancelled => 'Mansookh';

  @override
  String get schedulerStatusOverdue => 'Takheer Shuda';

  @override
  String get schedulerStatusNeedsAttention => 'Tawajjoh Darkar';

  @override
  String schedulerFarmTotalDosage(
    String medicine,
    String unit,
    String water,
    String acres,
  ) {
    return '$acres acre ke liye $medicine $unit dawa + $water L pani';
  }

  @override
  String schedulerFarmMedicineOnlyTotal(
    String medicine,
    String unit,
    String acres,
  ) {
    return '$acres acre ke liye $medicine $unit dawa';
  }

  @override
  String schedulerPerAcreDosage(String amount, String unit) {
    return '$amount $unit/acre';
  }

  @override
  String schedulerIntervalDays(int days) {
    return 'Har $days din baad';
  }

  @override
  String schedulerReasonMovedBanner(
    String reason,
    String oldDate,
    String newDate,
  ) {
    return '$oldDate ko $reason, spray $newDate par muntaqil kar diya gaya.';
  }

  @override
  String schedulerNewScheduleStrip(String date, String window) {
    return 'Naya schedule: $date • $window';
  }

  @override
  String get schedulerRescheduleReasonRain => 'Barish mutawaqqo';

  @override
  String get schedulerRescheduleReasonWind => 'Tez hawa';

  @override
  String get schedulerRescheduleReasonHeat => 'Shadeed garmi';

  @override
  String get schedulerRescheduleReasonNoData => 'Mausami data dastiyab nahi';

  @override
  String get schedulerRescheduleReasonManual => 'Khud tabdeel kiya gaya';

  @override
  String get schedulerNeedsAttentionNoSafeDay =>
      'Agle 7 din mein spray ke liye koi mehfooz din nahi mila. Baad mein check karein.';

  @override
  String get schedulerNeedsAttentionMaxMoves =>
      'Kharab mausam ki wajah se 3 dafa tabdeel ho chuka hai. Khud din chunein.';

  @override
  String get schedulerCheckAgainCta => 'Dobara check karein';

  @override
  String get schedulerActionDone => 'Mukammal karein';

  @override
  String get schedulerActionReschedule => 'Tareekh badlein';

  @override
  String get schedulerActionCancel => 'Mansookh';

  @override
  String get schedulerActionDelete => 'Delete karein';

  @override
  String get schedulerTaskRemovedSnack => 'Spray schedule hata diya gaya';

  @override
  String get schedulerTaskCancelledSnack => 'Spray mansookh kar diya gaya';

  @override
  String get schedulerAddSheetTitle => 'Naya Spray Schedule Karein';

  @override
  String get schedulerDiseaseOptionalLabel => 'Bemari / Keera (Ikhtiyari)';

  @override
  String get schedulerNoneOption => 'Aam spray / Koi khas nahi';

  @override
  String get schedulerProductOptionalLabel => 'Tajweez karda dawa (Ikhtiyari)';

  @override
  String get schedulerChooseDateLabel =>
      'Spray ka din muntakhib karein (7 din)';

  @override
  String get schedulerPlanButton => 'Yeh spray schedule karein';

  @override
  String get schedulerManualSheetTitle => 'Spray ka naya din chunein';

  @override
  String get schedulerUnsafeDayTitle => 'Ghair-Mehfooz Din';

  @override
  String schedulerUnsafeDayBody(String date, String reasons) {
    return '$date ko mausam ($reasons) spray ke liye khatarnak hai. Kya phir bhi isi din rakhna chahte hain?';
  }

  @override
  String get schedulerProceedAnywayCta => 'Phir bhi schedule karein';

  @override
  String get schedulerDemoPickDateLabel => 'Barish ki tareekh chunein';

  @override
  String get schedulerSimulateRainCta => 'Simulate Rain Alert';

  @override
  String get schedulerResetRainCta => 'Simulation Reset Karein';

  @override
  String schedulerSimulatedSnack(String date, int count) {
    return '$date par farzi barish active. $count spray muntaqil ho gaye.';
  }

  @override
  String get schedulerLoadError =>
      'Mehfooz spray ke liye mausam ki peshgoi zaroori hai.';

  @override
  String get schedulerSuitabilityGoodChip => 'Mehfooz';

  @override
  String get schedulerSuitabilityCautionChip => 'Ehtiyat';

  @override
  String get schedulerSuitabilityAvoidChip => 'Ghair-mehfooz';

  @override
  String homeRescheduleAlert(
    String reason,
    String oldDate,
    String crop,
    String newDate,
  ) {
    return '$oldDate ko $reason: $crop ka spray $newDate par muntaqil ho gaya.';
  }

  @override
  String get agentTimelineTitle => 'Agent ki Karawai';

  @override
  String get agentActionTakenBadge => 'Amal hua';

  @override
  String get agentStepGetFarmProfileRunning => 'Farm profile dekh rahe hain...';

  @override
  String get agentStepGetFarmProfileDone => 'Farm profile check kar liya';

  @override
  String get agentStepGetFarmProfileFailed => 'Farm profile nahi mil saki';

  @override
  String get agentStepGetWeatherRunning =>
      'Mausam ki peshgoi dekh rahe hain...';

  @override
  String get agentStepGetWeatherDone => '7 din ke mausam ka jaiza le liya';

  @override
  String get agentStepGetWeatherFailed => 'Mausam ka data dastiyab nahi';

  @override
  String get agentStepCheckSprayRunning => 'Spray ka waqt jaanch rahe hain...';

  @override
  String get agentStepCheckSprayDone => 'Spray ki mauzooniyat jaanch li';

  @override
  String get agentStepCheckSprayFailed => 'Spray ka waqt check na ho saka';

  @override
  String get agentStepGetTreatmentRunning =>
      'Ilaj aur miqdar dekh rahe hain...';

  @override
  String get agentStepGetTreatmentDone => 'Ilaj aur miqdar dekh li';

  @override
  String get agentStepGetTreatmentFailed => 'Ilaj ka record nahi mila';

  @override
  String get agentStepListProductsRunning =>
      'Agri-Store mein dawayein talaash kar rahe hain...';

  @override
  String get agentStepListProductsDone => 'Agri-Store ki fehrist dekh li';

  @override
  String get agentStepListProductsFailed => 'Agri-Store search nakaam raha';

  @override
  String get agentStepScheduleSprayRunning =>
      'Mehfooz spray ka din tay kar rahe hain...';

  @override
  String get agentStepScheduleSprayDone => 'Spray schedule kar diya gaya';

  @override
  String get agentStepScheduleSprayFailed => 'Spray schedule na ho saka';

  @override
  String get agentStepAddToCartRunning => 'Dawa cart mein daal rahe hain...';

  @override
  String get agentStepAddToCartDone => 'Dawa review ke liye cart mein daal di';

  @override
  String get agentStepAddToCartFailed => 'Dawa cart mein shamil na ho saki';

  @override
  String get agentStepGetMandiPriceRunning => 'Mandi ke rate dekh rahe hain...';

  @override
  String get agentStepGetMandiPriceDone => 'Mandi ke rate dekh liye';

  @override
  String get agentStepGetMandiPriceFailed => 'Mandi ka rate dastiyab nahi';

  @override
  String get agentStepGetSellAdviceRunning =>
      'Farokht ya intezar ka mashwara dekh rahe hain...';

  @override
  String get agentStepGetSellAdviceDone =>
      'Farokht ya intezar ka faisla jaanch liya';

  @override
  String get agentStepGetSellAdviceFailed =>
      'Farokht ka mashwara mukammal na ho saka';

  @override
  String get agentStepCreateAlertRunning =>
      'Mandi qeemat alert set kar rahe hain...';

  @override
  String get agentStepCreateAlertDone => 'Qeemat ka alert bana diya gaya';

  @override
  String get agentStepCreateAlertFailed => 'Qeemat alert na ban saka';

  @override
  String agentStepGenericRunning(String tool) {
    return '$tool chal raha hai...';
  }

  @override
  String agentStepGenericDone(String tool) {
    return '$tool mukammal hua';
  }

  @override
  String agentStepGenericFailed(String tool) {
    return '$tool nakaam raha';
  }

  @override
  String get agentErrorOffline =>
      'Internet dastiyab nahi hai. Connection check kar ke dobara koshish karein.';

  @override
  String get agentErrorTimeout =>
      'Jawab mein zyada waqt lag gaya. Meherbani farma kar dobara koshish karein.';

  @override
  String get agentErrorQuota =>
      'AI service abhi masroof hai. Thori dair baad dobara koshish karein.';

  @override
  String get agentErrorUnavailable =>
      'AI advisor abhi dastiyab nahi hai. Thori dair baad koshish karein.';

  @override
  String get agentErrorSafety =>
      'Hifazati usoolon ki wajah se is sawal ka jawab nahi diya ja sakta.';

  @override
  String get agentErrorInvalid =>
      'Ghair-mutawaqqa jawab mila. Meherbani farma kar dobara poochein.';

  @override
  String get agentErrorCancelled => 'Darkhwast mansookh kar di gayi.';

  @override
  String get agentUnverifiedFiguresWarning =>
      'Is jawab mein kuch numbers tool data se match nahi ho sake. Ahem numbers app mein zaroor check karein.';

  @override
  String get agentStepLimitWarning =>
      'Agent apne step limit tak pahunch gaya aur ab tak ka khulasa pesh kiya hai.';

  @override
  String get agentDoneByYouBadge => 'Aap ne mukammal kiya';

  @override
  String get agentStepDiagnoseLeafRunning =>
      'Pattay ki tasveer check ki ja rahi hai...';

  @override
  String get agentStepDiagnoseLeafDone => 'Pattay ki tasveer check ho gayi';

  @override
  String get agentStepDiagnoseLeafFailed =>
      'Pattay ki tasveer check na ho saki';

  @override
  String cropDoctorFreeScansLeft(int remaining, int total) {
    return 'Is mahine $total mein se $remaining muft scan baqi hain';
  }

  @override
  String get cropDoctorGoPro => 'Pro Banein';

  @override
  String get cropDoctorProUnlimited => 'Pro Plan: Unlimited patte scan';

  @override
  String get cropDoctorQuotaExhaustedTitle =>
      'Mahana muft scan limit poori ho gayi';

  @override
  String cropDoctorQuotaExhaustedBody(int total) {
    return 'Aap is mahine ke tamam $total muft scan istemal kar chuke hain. Unlimited scans ke liye Pro plan lein.';
  }

  @override
  String get cropDoctorSelectCropLabel => 'Yeh patta kis fasal ka hai?';

  @override
  String get cropDoctorViewfinderHint =>
      'Mutassira patta frame ke andar saaf rakhein';

  @override
  String get cropDoctorPhotoTips =>
      'Din ki roshni mein bina hilaye saaf tasveer lein.';

  @override
  String get cropDoctorCameraFlashNote =>
      'Flash aur focus camera mein dastiyab hain';

  @override
  String get cropDoctorTakePhoto => 'Tasveer Kheinchein';

  @override
  String get cropDoctorChooseGallery => 'Gallery se Chunein';

  @override
  String get cropDoctorPermissionDeniedTitle => 'Camera ki ijazat zaroori hai';

  @override
  String get cropDoctorPermissionDeniedBody =>
      'Camera access band hai. Aap gallery se patte ki tasveer chun sakte hain.';

  @override
  String get cropDoctorPickError =>
      'Chuni hui tasveer khul na saki. Dobara koshish karein.';

  @override
  String get cropDoctorConsentTitle => 'Tasveer ki Raazdari';

  @override
  String get cropDoctorConsentBody =>
      'Aap ke patte ki tasveer analysis ke liye Google ke AI ko bheji jati hai. FasalGuard ise kisi aur ke sath share nahi karta.';

  @override
  String get cropDoctorConsentAccept => 'Qabool Karein aur Jari Rakhein';

  @override
  String get cropDoctorConsentCancel => 'Cancel';

  @override
  String get cropDoctorRecentScansTitle => 'Haaliya Scans';

  @override
  String get cropDoctorRecentEmpty =>
      'Abhi tak koi scan nahi hua. Fasal ki sehat check karne ke liye tasveer lein.';

  @override
  String get cropDoctorDeleteScan => 'Scan delete karein';

  @override
  String get cropDoctorDeleteConfirmTitle => 'Kya yeh scan delete karein?';

  @override
  String get cropDoctorDeleteConfirmBody =>
      'Is se mehfooz scan aur patte ki tasveer phone se hat jayegi.';

  @override
  String get cropDoctorOutcomeHealthy => 'Fasal sehatmand hai';

  @override
  String get cropDoctorOutcomeNotSure => 'Yaqeeni nahi';

  @override
  String get cropDoctorOutcomeDiseased => 'Bimari ki alamat';

  @override
  String get cropDoctorResultTitle => 'Tashkhees aur Ilaj';

  @override
  String get cropDoctorScanNotFound => 'Mehfooz shuda scan nahi mil saka.';

  @override
  String get cropDoctorBackToCapture => 'Crop Doctor par wapas jayein';

  @override
  String get cropDoctorAnalyzingTitle => 'Aap ke patte ki jaanch jari hai...';

  @override
  String get cropDoctorPlanningTitle =>
      'Ilaj aur spray ka plan tayyar ho raha hai...';

  @override
  String get cropDoctorConfidenceLabel => 'AI ka andaza (taqreebi)';

  @override
  String cropDoctorSeverityLabel(String severity) {
    return 'Shiddat: $severity';
  }

  @override
  String get cropDoctorSeverityLow => 'Kam';

  @override
  String get cropDoctorSeverityMedium => 'Darmiyani';

  @override
  String get cropDoctorSeverityHigh => 'Zyada';

  @override
  String get cropDoctorDemoDosageBanner =>
      'Dosage rahnumai: asal istemal se pehle zarai mahir se tasdeeq karein';

  @override
  String get cropDoctorTreatmentTitle => 'Ilaj ka Plan';

  @override
  String get cropDoctorRecommendedMedicine => 'Tajweez karda dawa';

  @override
  String cropDoctorActiveIngredient(String name) {
    return 'Asal dawa (formula): $name';
  }

  @override
  String get cropDoctorPerAcreLabel => 'Fi acre';

  @override
  String cropDoctorFarmTotalLabel(String acres) {
    return 'Kul $acres acre ke liye';
  }

  @override
  String cropDoctorDosageValue(String amount, String unit) {
    return '$amount $unit';
  }

  @override
  String cropDoctorWaterVolume(String litres) {
    return 'Pani: $litres L';
  }

  @override
  String cropDoctorSprayInterval(int days, int maxApps) {
    return 'Waqfa: har $days din baad (zyada se zyada $maxApps spray)';
  }

  @override
  String cropDoctorPreHarvestDays(int days) {
    return 'Katai se kam az kam $days din pehle spray rok dein';
  }

  @override
  String get cropDoctorBestSprayTimeTitle => 'Spray ke behtareen halaat';

  @override
  String get cropDoctorSafetyNotesTitle => 'Hifazati hidayat';

  @override
  String get cropDoctorNoChemicalTitle =>
      'Is bimari ke liye keemiyai spray ki dawa kaam nahi karti.';

  @override
  String get cropDoctorCulturalAdviceTitle => 'Khet ki dekhbhal aur ehtiyat';

  @override
  String get cropDoctorSymptomsTitle => 'Zahiri alamat';

  @override
  String get cropDoctorAgentSaysTitle => 'FasalGuard ka mashwara';

  @override
  String get cropDoctorAiDisclaimer =>
      'AI mashwara: spray karne ya dawa kharidne se pehle zarai mahir se tasdeeq zaroor karein.';

  @override
  String get cropDoctorPartialPlanNotice =>
      'Kuch marahil khudkar mukammal na ho sake. Neeche se mukammal karein ya dobara koshish karein.';

  @override
  String get cropDoctorWeatherUnavailableNotice =>
      'Ilaj neeche maujood hai, lekin spray schedule ke liye mausam ka data dastiyab nahi.';

  @override
  String get cropDoctorRetryPlan => 'Plan dobara chalayein';

  @override
  String get cropDoctorRetryScheduling => 'Schedule dobara chalayein';

  @override
  String get cropDoctorScheduleSprayNow => 'Abhi spray schedule karein';

  @override
  String get cropDoctorAddToCartNow => 'Abhi cart mein shamil karein';

  @override
  String get cropDoctorApproveAndOrder =>
      'Manzoor karein aur Order dein (Cash on Delivery)';

  @override
  String get cropDoctorAddMedicineFirstHint =>
      'Cash on Delivery order dene ke liye pehle tajweez karda dawa cart mein shamil karein.';

  @override
  String get cropDoctorViewSchedule => 'Schedule dekhein';

  @override
  String get cropDoctorNewScan => 'Naya scan';

  @override
  String get cropDoctorTryAgain => 'Dobara koshish karein';

  @override
  String get cropDoctorChooseAnotherPhoto => 'Doosri tasveer chunein';

  @override
  String get cropDoctorHealthyTitle =>
      'Aap ki fasal ka patta sehatmand lagta hai';

  @override
  String get cropDoctorHealthyBody =>
      'Is patte par koi darj shuda bimari ya keera nazar nahi aaya. Baqaidagi se nigrani jari rakhein.';

  @override
  String get cropDoctorNotSureTitle =>
      'Yaqeeni nahi — bimari ki tasdeeq na ho saki';

  @override
  String get cropDoctorReasonNotLeaf =>
      'Tasveer mein fasal ka patta saaf nazar nahi aa raha.';

  @override
  String get cropDoctorReasonPoorQuality =>
      'Tasveer dhundli ya andhere mein hai, is liye jaanch mushkil hai.';

  @override
  String get cropDoctorReasonLowConfidence =>
      'Alamat saaf nahi hain aur bharosa muqarrar had se kam hai.';

  @override
  String get cropDoctorReasonUnknownLabel =>
      'Alamat hamari fehrist ki bimariyon se mehfooz tareeqe se match nahi kartin.';

  @override
  String get cropDoctorRetakeTipsTitle => 'Saaf tasveer lene ka tareeqa';

  @override
  String get cropDoctorRetakeTipsBody =>
      'Din ki roshni mein ek patte ke qareeb camera rakh kar bina hilaye saaf tasveer lein. Masla barqarar rahe to ilaqai zarai mahir se rabta karein.';

  @override
  String get homeCropStatusHealthy => 'Sehatmand';

  @override
  String homeCropStatusNeedsAttention(String disease) {
    return 'Tawajjoh darkar: $disease';
  }

  @override
  String get splashConnectInternet =>
      'FasalGuard setup karne ke liye internet se connect karein';

  @override
  String get splashSignInRequiredSubtext =>
      'Aap ka private cloud backup banane ke liye pehli dafa internet zaroori hai.';

  @override
  String dataOriginLive(String time) {
    return 'Live • Update $time';
  }

  @override
  String dataOriginCached(String time) {
    return 'Offline copy ($time)';
  }

  @override
  String get dataOriginBundled => 'Maqami fehrist';

  @override
  String get mandiSourceAdminManual => 'Admin indraj';

  @override
  String get mandiSourceDemoGenerator => 'Mandi record';

  @override
  String get mandiSourceAmisImport => 'AMIS import';

  @override
  String mandiSourceLine(String source, String date) {
    return 'Zariya: $source, $date';
  }

  @override
  String mandiLastRecordedDate(String date) {
    return 'Aakhri record $date';
  }

  @override
  String mandiStaleWarningBanner(String date) {
    return 'Aakhri record $date — qeemat 3 din se zyada purani hai. Alert aur farokht ka mashwara rukka hua hai.';
  }

  @override
  String get mandiChartIncludesDemo =>
      'Chart mein tareekhi market data shamil hai';

  @override
  String get mandiNoPriceRecordedTitle => 'Koi qeemat darj nahi';

  @override
  String get mandiNoPriceRecordedBody =>
      'Is fasal aur shehar ke liye abhi tak mandi ki qeemat darj nahi ki gayi.';

  @override
  String get mandiNoRecentPrice => 'Haaliya qeemat dastiyab nahi';

  @override
  String treatmentVerifiedBy(String name, String date) {
    return 'Tasdeeq shuda: $name, $date';
  }

  @override
  String debugAdminStatus(String value) {
    return 'Admin: $value';
  }

  @override
  String get debugAdminYes => 'haan';

  @override
  String get debugAdminNo => 'nahin';

  @override
  String get debugCopyUidLabel => 'Copy my UID';

  @override
  String get debugUidCopiedMessage => 'UID copied to clipboard.';

  @override
  String get debugUidUnavailableMessage => 'Not signed in yet.';

  @override
  String get homeAdminToolsTitle => 'Admin tools';

  @override
  String get homeAdminToolsSubtitle =>
      'Live mandi rate, fehrist aur khurak update karein';

  @override
  String get adminToolsTitle => 'Admin Tools';

  @override
  String get adminToolBadge => 'Admin tool — writes go live to Cloud Firestore';

  @override
  String get adminAccessDeniedTitle => 'Admin access required';

  @override
  String get adminAccessDeniedBody =>
      'Your account does not have an active admin entry in Firestore.';

  @override
  String adminOfflineOrPermissionError(String details) {
    return 'Save failed (offline or permission denied): $details';
  }

  @override
  String get adminMandiSectionTitle => '1. Daily Mandi Prices';

  @override
  String get adminMandiSectionSubtitle =>
      'Enter verified PKR/maund rates (Asia/Karachi date).';

  @override
  String get adminMandiDateLabel => 'Price date (PKT)';

  @override
  String adminMandiLastRecordedHint(String price, String date) {
    return 'Last: $price on $date';
  }

  @override
  String get adminMandiNoPreviousHint => 'No previous entry';

  @override
  String get adminMandiSourceNoteLabel => 'Source note';

  @override
  String get adminMandiSaveButton => 'Save Today\'s Prices';

  @override
  String get adminMandiInvalidPriceError =>
      'Enter whole numbers between 1 and 1,000,000 PKR (or leave blank to skip).';

  @override
  String get adminMandiNoPricesEntered =>
      'Enter at least one crop price to save.';

  @override
  String get adminMandiLargeJumpTitle => 'Confirm large price change';

  @override
  String adminMandiLargeJumpBody(String summary) {
    return 'These crops differ by more than 30% from the last recorded price:\n$summary\nSave anyway?';
  }

  @override
  String adminMandiSavedMessage(int count) {
    return 'Saved $count mandi price entries to Firestore.';
  }

  @override
  String get adminBackfillSectionTitle => '2. Backfill Historical Prices';

  @override
  String get adminBackfillSectionSubtitle =>
      'Generate 30 days of historical baseline prices (ending yesterday) for missing dates only.';

  @override
  String get adminBackfillAllCrops => 'All crops';

  @override
  String get adminBackfillButton => 'Backfill 30-Day History';

  @override
  String get adminBackfillConfirmTitle => 'Write historical baseline records?';

  @override
  String get adminBackfillConfirmBody =>
      'This writes baseline market records for missing dates in the last 30 days. Existing recorded entries are skipped.';

  @override
  String adminBackfillDoneMessage(int written, int skipped) {
    return 'Backfill complete: $written entries written, $skipped existing dates skipped.';
  }

  @override
  String get adminBackfillAllButton => 'Backfill ALL Crops & Markets';

  @override
  String get adminBackfillAllConfirmTitle => 'Backfill all crops and markets?';

  @override
  String adminBackfillAllConfirmBody(
    int pairs,
    int anchored,
    int toCreate,
    int skipped,
    int batches,
  ) {
    return 'Pairs: $pairs ($anchored anchored to recorded prices)\nDocuments to create: $toCreate\nExisting skipped: $skipped\nBatches: $batches';
  }

  @override
  String adminBackfillAllNothingToWrite(int skipped, int pairs) {
    return 'All $skipped dates across $pairs crop-market pairs already exist. Nothing new to write.';
  }

  @override
  String adminBackfillAllProgress(int completed, int total, int written) {
    return 'Writing batch $completed of $total ($written records)...';
  }

  @override
  String adminBackfillAllDoneMessage(int written, int skipped, int batches) {
    return 'Backfill ALL complete: $written written, $skipped existing skipped ($batches batches).';
  }

  @override
  String adminBackfillAllPartialMessage(
    int failedBatch,
    int totalBatches,
    int written,
    int skipped,
    int remaining,
    String error,
  ) {
    return 'Backfill ALL stopped at batch $failedBatch of $totalBatches: $written written, $skipped skipped, $remaining not written. Error: $error';
  }

  @override
  String get adminPasteSectionTitle => '3. Import Prices (Paste)';

  @override
  String get adminPasteSectionSubtitle =>
      'Paste one row per line: cropId, cityId, date (yyyy-MM-dd), pricePerMaund (comma or tab separated).';

  @override
  String get adminPasteCopyTemplateButton => 'Copy template';

  @override
  String get adminPasteTemplateCopied => 'Paste template copied to clipboard.';

  @override
  String get adminPasteSourceLabel => 'Record source';

  @override
  String get adminPasteSourceNoteLabel =>
      'Batch source note (required, 1–200 chars)';

  @override
  String get adminPasteSourceNoteHint => 'e.g. AMIS daily bulletin';

  @override
  String get adminPasteSourceNoteRequired =>
      'Enter a source note (1 to 200 characters) for this import.';

  @override
  String get adminPasteOverwriteSwitch => 'Overwrite existing dates';

  @override
  String get adminPasteInputLabel => 'Pasted rows';

  @override
  String get adminPasteInputHint => 'wheat,multan,2026-12-18,3950';

  @override
  String get adminPasteEmptyError => 'Paste at least one price row first.';

  @override
  String get adminPastePreviewButton => 'Validate & Preview';

  @override
  String adminPasteImportButton(int count) {
    return 'Import $count Valid Rows';
  }

  @override
  String adminPasteSummaryLine(
    int create,
    int overwrite,
    int skip,
    int errors,
  ) {
    return 'Create: $create • Overwrite: $overwrite • Skip existing: $skip • Errors: $errors';
  }

  @override
  String adminPasteDoneMessage(
    int created,
    int overwritten,
    int skipped,
    int failed,
  ) {
    return 'Import complete — Created: $created, Overwritten: $overwritten, Skipped: $skipped, Failed: $failed.';
  }

  @override
  String adminPasteFailedSuffix(String error) {
    return 'Error: $error';
  }

  @override
  String get adminSeedSectionTitle => '4. Seed Catalogue';

  @override
  String get adminSeedSectionSubtitle =>
      'Upload validated products, diseases, and treatments to Firestore.';

  @override
  String get adminSeedOverwriteSwitch => 'Overwrite existing documents';

  @override
  String get adminSeedButton => 'Seed Catalogue to Firestore';

  @override
  String get adminSeedConfirmOverwriteTitle => 'Overwrite existing catalogue?';

  @override
  String get adminSeedConfirmOverwriteBody =>
      'Existing products, diseases, and treatments in Firestore (including treatment verifications) will be overwritten by bundled data. Continue?';

  @override
  String adminSeedSummary(
    int created,
    int overwritten,
    int skipped,
    int failed,
  ) {
    return 'Seed complete — Created: $created, Overwritten: $overwritten, Skipped: $skipped, Failed: $failed.';
  }

  @override
  String get adminVerifySectionTitle => '5. Treatment Verification';

  @override
  String get adminVerifySectionSubtitle =>
      'Mark unverified dosages expert-verified after review with qualified agricultural guidance.';

  @override
  String get adminVerifyExpertWarning =>
      'Confirm active ingredient, dose per acre, water volume, and pre-harvest interval with an agricultural expert before verifying.';

  @override
  String adminVerifyStatusVerified(String name, String date) {
    return 'Verified by $name on $date';
  }

  @override
  String get adminVerifyStatusUnverified => 'Pending expert verification';

  @override
  String get adminVerifyButton => 'Mark as verified';

  @override
  String get adminUnverifyButton => 'Remove verification';

  @override
  String get adminVerifyDialogTitle => 'Confirm Expert Verification';

  @override
  String get adminVerifyDialogNameLabel => 'Expert / verifier name';

  @override
  String get adminVerifyDialogNameHint =>
      'e.g. Dr. Ahmad, Agri Extension Multan';

  @override
  String get adminVerifyDialogConfirm => 'Verify Dosage';

  @override
  String get adminVerifyDoneMessage =>
      'Treatment verification updated in Firestore.';

  @override
  String get adminConfirmProceed => 'Confirm';

  @override
  String get voiceSettingsTitle => 'Awaaz ki Settings';

  @override
  String get voiceSettingsSilenceLabel => 'Bhejne se pehle waqfa';

  @override
  String get voiceSilenceShort => '1.5 s';

  @override
  String get voiceSilenceDefault => '2.0 s';

  @override
  String get voiceSilenceLong => '3.0 s';

  @override
  String get voiceSilenceManual => 'Sirf manual';

  @override
  String get voiceSettingsAutoSpeak => 'Jawab awaaz se sunayein';

  @override
  String get voiceSettingsSpeedLabel => 'Bolne ki raftaar';

  @override
  String get voiceSpeedSlow => 'Aahista';

  @override
  String get voiceSpeedNormal => 'Aam';

  @override
  String get voiceSettingsQualityLabel => 'Awaaz ka meyar';

  @override
  String get voiceQualityBetterOnline => 'Behtar (online)';

  @override
  String get voiceQualityPhoneVoice => 'Phone ki awaaz';

  @override
  String get voiceClearConversation => 'Guftagu saaf karein';

  @override
  String get voiceClearConfirmTitle => 'Guftagu saaf karein?';

  @override
  String get voiceClearConfirmBody =>
      'Is screen ki haaliya guftagu hat jayegi. Aap ke mehfooz alerts, spray aur cart mehfooz rahenge.';

  @override
  String get voiceViewPrivacyNotice => 'Privacy notice';

  @override
  String get voicePrivacyTitle => 'Voice Assistant Privacy';

  @override
  String get voicePrivacyBody =>
      'Aap ka sawal samajhne ke liye aap ki awaaz Google AI ko bheji jati hai. Jab \"Behtar (online)\" awaaz ka meyar on ho to jawab ka text bhi bolne ke liye Google ko bheja jata hai. FasalGuard recordings mehfooz nahi rakhta.';

  @override
  String get voicePrivacyAccept => 'Qabool karein aur jari rakhein';

  @override
  String get voicePrivacyCancel => 'Cancel';

  @override
  String get voiceEmptyTitle => 'Apne khet aur mandi ka sawal poochein';

  @override
  String get voiceEmptySubtitle =>
      'Mic dabayein aur Urdu ya English mein aaraam se bolein. Sochne ka chhota waqfa baat nahi kaatega.';

  @override
  String get voiceSuggestionsLabel => 'Yeh pooch kar dekhein';

  @override
  String get voiceSuggestionSpray => 'Kya kal spray karna theek rahega?';

  @override
  String get voiceSuggestionWheatRate => 'Multan mein gandum ka rate kya hai?';

  @override
  String get voiceSuggestionSprayMildew =>
      'Gandum ke leaf rust ke liye spray schedule karein';

  @override
  String get voiceSuggestionMedicinePrice => 'Propiconazole ki qeemat kya hai?';

  @override
  String get voiceUrduScriptHint =>
      'Roman Urdu mode mein saaf talaffuz ke liye awaaz ke jawab Urdu rasm-ul-khat mein likhe aur sunaye jate hain.';

  @override
  String get voiceYouSaidLabel => 'Aap ne kaha';

  @override
  String get voiceTypedLabel => 'Aap';

  @override
  String get voiceEditResend => 'Ghalat samjha? Edit kar ke dobara bhejein';

  @override
  String get voiceEditDialogTitle => 'Apna sawal theek karein';

  @override
  String get voiceEditDialogHint => 'Likhai durust kar ke dobara bhejein';

  @override
  String get voiceEditSendButton => 'Bhejein';

  @override
  String get voiceAssistantReplyLabel => 'FasalGuard ka jawab';

  @override
  String get voicePlayReply => 'Sunein';

  @override
  String get voiceStopPlayback => 'Rokein';

  @override
  String get voiceListenAnyway => 'Phir bhi sunein';

  @override
  String get voiceUnverifiedNotice =>
      'Jawab mein gair-tasdeeq shuda numbers hain — amal se pehle dhyan se parhein.';

  @override
  String voiceWhatIDidTitle(int count) {
    return 'Maine kya kiya ($count)';
  }

  @override
  String get voiceActionAddedToCart => 'Manzoori ke liye cart mein shamil';

  @override
  String get voiceActionViewCart => 'Cart dekhein';

  @override
  String get voiceActionSprayScheduled => 'Spray schedule mehfooz ho gaya';

  @override
  String get voiceActionViewScheduler => 'Scheduler kholein';

  @override
  String get voiceActionAlertCreated => 'Qeemat alert mehfooz ho gaya';

  @override
  String get voiceActionViewMandi => 'Advisor kholein';

  @override
  String get voiceConfirmAlertTitle => 'Qeemat alert ki tasdeeq karein';

  @override
  String get voiceConfirmSprayTitle => 'Spray schedule ki tasdeeq karein';

  @override
  String voiceConfirmTargetDetail(
    String crop,
    String city,
    int target,
    int current,
  ) {
    return '$crop ($city) • Hadaf Rs. $target/mann (mojooda Rs. $current)';
  }

  @override
  String voiceConfirmSprayDetail(String crop, String date, String window) {
    return '$crop • $date ($window)';
  }

  @override
  String get voiceConfirmSprayUnsafeWarning =>
      'Mausam mein abhi behtareen waqt nahi mila — spray se pehle mausam dobara check karein.';

  @override
  String get voiceConfirmButton => 'Tasdeeq karein';

  @override
  String get voiceCancelButton => 'Cancel';

  @override
  String get voiceStatusConfirmed => 'Tasdeeq ho gayi';

  @override
  String get voiceStatusCancelled => 'Cancel ho gaya';

  @override
  String get voiceStatusFailed => 'Mehfooz nahi ho saka';

  @override
  String get voiceConfirmationDoneAlert =>
      'Ho gaya! Qeemat ka alert mehfooz ho gaya.';

  @override
  String get voiceConfirmationDoneSpray => 'Ho gaya! Spray schedule ho gaya.';

  @override
  String get agentStepWaitingConfirmation => 'Aap ki tasdeeq ka intezar hai';

  @override
  String get voiceUrduMissingTitle =>
      'Is phone par Urdu awaaz install nahi hai. Aap jawab parh kar dekh sakte hain.';

  @override
  String get voiceUrduMissingSteps =>
      'Phone ki Settings -> Accessibility / Text-to-speech -> Google Speech Services khol kar Urdu voice data install karein.';

  @override
  String get voiceUrduMissingOpenSettings => 'TTS Settings kholein';

  @override
  String get voiceUrduMissingRecheck => 'Dobara check karein';

  @override
  String get voicePhaseCheckingPermission =>
      'Mic ki ijazat check ho rahi hai...';

  @override
  String get voicePhaseListening => 'Sun rahe hain... aaraam se bolein';

  @override
  String voicePhasePausedCountdown(int seconds) {
    return '${seconds}s mein bhej rahe hain... jari rakhne ke liye bolein';
  }

  @override
  String get voicePhaseManualHint => 'Baat khatam hone par finish dabayein';

  @override
  String get voicePhaseTranscribing => 'Aap ki baat samjhi ja rahi hai...';

  @override
  String get voicePhaseThinking => 'Khet ki maloomat check ho rahi hai...';

  @override
  String get voicePhaseSpeaking => 'Jawab sunaya ja raha hai...';

  @override
  String get voiceStopAndSend => 'Mukammal';

  @override
  String get voiceCancelRecording => 'Cancel';

  @override
  String get voiceTypeToggleLabel => 'Sawal type karein';

  @override
  String get voiceTypeInputHint => 'Apna sawal yahan likhein...';

  @override
  String get voiceMicButtonLabel => 'Bolne ke liye dabayein';

  @override
  String get voiceErrMicDenied =>
      'Awaaz ke liye mic ki ijazat zaroori hai. Ijazat dein ya neeche type karein.';

  @override
  String get voiceErrMicPermanentlyDenied =>
      'Settings mein mic band hai. Settings khol kar ijazat dein ya neeche sawal likhein.';

  @override
  String get voiceOpenAppSettings => 'Settings kholein';

  @override
  String get voiceErrRecorderFailed =>
      'Recording shuru nahi ho saki. Dobara koshish karein ya neeche likhein.';

  @override
  String get voiceErrTooShort =>
      'Recording bohot chhoti thi. Poora jumla saaf bol kar dobara koshish karein.';

  @override
  String get voiceErrNoSpeech =>
      'Koi awaaz sunai nahi di. Mic ke qareeb bol kar dobara koshish karein.';

  @override
  String get voiceErrUnclearAudio =>
      'Awaaz saaf samajh nahi aayi. Dobara bolein ya sawal type karein.';

  @override
  String get voiceErrInterrupted =>
      'Call ya kisi aur app ki wajah se recording ruk gayi.';

  @override
  String get voiceErrOffline =>
      'Awaaz samajhne ke liye internet zaroori hai. Connection check kar ke retry karein.';

  @override
  String get voiceErrTimeout =>
      'Jawab mein zyada waqt lag gaya. Dobara koshish karein.';

  @override
  String get voiceErrRateLimited =>
      'Service abhi masroof hai. Thori der baad dobara koshish karein.';

  @override
  String get voiceErrBlocked =>
      'Yeh audio process nahi ho saki. Sawal doosre alfaaz mein poochein.';

  @override
  String get voiceErrModelUnavailable =>
      'Voice service arzi taur par dastiyab nahi. Thori der baad try karein.';

  @override
  String get voiceErrTranscriptionFailed =>
      'Awaaz text mein nahi badal saki. Dobara koshish karein.';

  @override
  String get voiceErrToolFailed =>
      'Yeh amal mukammal nahi ho saka. Dobara koshish karein.';

  @override
  String get accountScreenTitle => 'Account';

  @override
  String get accountTemporaryTitle => 'Aarzi session';

  @override
  String get accountTemporaryBody =>
      'Aarzi session: aap ka data sirf isi phone par mehfooz hai aur app dubara install karne par zaya ho sakta hai.';

  @override
  String get accountLinkedTitle => 'Google account link hai';

  @override
  String get accountLinkedBody =>
      'Aap ki faslein, spray tasks, mandi alerts, cart aur scans aap ke Google account se mehfooz hain aur dubara install par wapas aa jate hain.';

  @override
  String get accountContinueWithGoogle => 'Google ke sath jari rakhein';

  @override
  String get accountSignOutButton => 'Sign out';

  @override
  String get accountLinkSuccessMessage =>
      'Google account link ho gaya hai. Ab aap ka data mehfooz rahe ga.';

  @override
  String get accountSwitchSuccessMessage =>
      'Google account mein switch ho gaya aur mehfooz data wapas aa gaya hai.';

  @override
  String get accountSignOutSuccessMessage =>
      'Sign out ho gaya. Is phone par naya khali aarzi session shuru ho gaya hai.';

  @override
  String get accountCancelledMessage => 'Google sign-in cancel kar diya gaya.';

  @override
  String get accountOfflineError =>
      'Internet connection nahi hai. Internet chala kar dubara koshish karein.';

  @override
  String get accountPlayServicesError =>
      'Is phone par Google Play Services dastiyab nahi ya update zaroori hai.';

  @override
  String get accountUnknownError =>
      'Is waqt Google sign-in mukammal nahi ho saka. Dobara koshish karein.';

  @override
  String get accountSwitchDialogTitle => 'Google account par switch karein?';

  @override
  String get accountSwitchDialogBody =>
      'Is Google account mein pehle se FasalGuard ka data mojood hai. Kya is par switch karein? Is phone ke aarzi session ka data peeche reh jaye ga.';

  @override
  String accountSwitchDialogDataWarning(int count) {
    return 'Aap ke mojooda aarzi session mein $count mehfooz items hain (cart, tasks, alerts, orders ya scans).';
  }

  @override
  String get accountSwitchConfirmButton => 'Account tabdeel karein';

  @override
  String get accountSignOutDialogTitle => 'Sign out karein?';

  @override
  String get accountSignOutDialogBody =>
      'Aap ka data aap ke Google account mein mehfooz rahe ga. Is phone par ek naya khali session shuru hoga.';

  @override
  String get accountInfoBackupTitle => 'Google account kyun link karein?';

  @override
  String get accountInfoBackupPoint1 =>
      'Link karne se is phone ke aarzi session mein mehfooz sara data aap ke account mein barqarar rehta hai.';

  @override
  String get accountInfoBackupPoint2 =>
      'Naye phone par ya app dubara install karne par usi Google account se sign in karne se data wapas aa jata hai.';

  @override
  String get profileAccountCardTitle => 'Account aur Cloud Backup';

  @override
  String get profileAccountStatusAnonymous => 'Aarzi session (link nahi)';

  @override
  String get profileAccountStatusGoogle => 'Google account link hai';

  @override
  String debugAccountLine(String type) {
    return 'Account: $type';
  }

  @override
  String get debugAccountAnonymous => 'anonymous';

  @override
  String get debugAccountGoogle => 'Google';

  @override
  String get notificationsChannelSprayName => 'Spray ki yaad-dihaniyan';

  @override
  String get notificationsChannelSprayDesc =>
      'Tay shuda fasal spray ke liye shaam aur waqt shuru hone ki yaad-dihaniyan';

  @override
  String get notificationsChannelWeatherName => 'Mausam aur tabdeeli ke alerts';

  @override
  String get notificationsChannelWeatherDesc =>
      'Baarish ya kharab mausam ki wajah se spray ki tareekh badalne ke alerts';

  @override
  String get notificationsChannelPriceName => 'Mandi qeemat ke alerts';

  @override
  String get notificationsChannelPriceDesc =>
      'Jab kisi fasal ka rate aap ki muqarrara qeemat tak pohnche';

  @override
  String get notificationsPermissionTitle => 'Fasal ke alerts on karein?';

  @override
  String get notificationsPermissionBody =>
      'Tay shuda spray se pehle yaad-dihani, baarish se spray ki tareekh badalne ka alert, aur mandi qeemat puri hone ki ittela waqt par paayein.';

  @override
  String get notificationsPermissionAllow => 'Notifications ki ijazat dein';

  @override
  String get notificationsPermissionNotNow => 'Abhi nahi';

  @override
  String get notificationsPermissionOpenSettings =>
      'Notification settings kholein';

  @override
  String get notificationsPermissionStatusGranted => 'Notifications on hain';

  @override
  String get notificationsPermissionStatusNotAsked =>
      'Notifications abhi on nahi kiye gaye';

  @override
  String get notificationsPermissionStatusDenied => 'Notifications band hain';

  @override
  String get notificationsPermissionStatusPermanentlyDenied =>
      'Phone settings mein notifications band hain';

  @override
  String get notificationsPermissionDeniedHelper =>
      'Tamam spray, mausam aur qeemat ke alerts phir bhi app ke andar is inbox mein aate rahenge. Aap jab chahein settings se notifications on kar sakte hain.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsSettingsTooltip => 'Notification settings';

  @override
  String get notificationsMarkAllRead => 'Sab parhi hui karein';

  @override
  String get notificationsClearAll => 'Sab saaf karein';

  @override
  String get notificationsClearConfirmTitle => 'Notifications saaf karein?';

  @override
  String get notificationsClearConfirmBody =>
      'Kya app inbox se tamam paighamat hata diye jayein?';

  @override
  String get notificationsEmptyTitle => 'Abhi koi ittela nahi';

  @override
  String get notificationsEmptySubtitle =>
      'Spray yaad-dihaniyan, mausam tabdeeli ke alerts, aur qeemat ki ittelat yahan aayengi.';

  @override
  String get notificationsLoadError => 'Notifications load na ho sakein.';

  @override
  String notificationsUnreadCount(int count) {
    return '$count nayi';
  }

  @override
  String get notificationsTodayLabel => 'Aaj';

  @override
  String get notificationsYesterdayLabel => 'Kal';

  @override
  String get notificationsSimulatedTag => 'Simulated';

  @override
  String get notificationsSampleTag => 'Sample data';

  @override
  String notificationsReminderEveningTitle(String subject) {
    return 'Kal: $subject par spray';
  }

  @override
  String notificationsReminderEveningBody(String windowLabel) {
    return 'Tay shuda waqt: $windowLabel. Mausam aur hidayat dekhne ke liye FasalGuard kholein.';
  }

  @override
  String notificationsReminderTodayTitle(String time) {
    return 'Aaj $time par spray ka waqt shuru ho ga';
  }

  @override
  String notificationsReminderTodayBody(String subject) {
    return 'Fasal/dawai: $subject. Milane se pehle FasalGuard mein tafseel dekh lein.';
  }

  @override
  String get notificationsWindowMorning => 'subah';

  @override
  String get notificationsWindowEvening => 'shaam';

  @override
  String get notificationsRescheduleSimTitle =>
      'Simulated rain: spray ki tareekh badal gayi';

  @override
  String get notificationsRescheduleRealTitle =>
      'Mausam ki wajah se spray ki tareekh badal gayi';

  @override
  String notificationsRescheduleSingleBody(
    String crop,
    String oldDate,
    String newDate,
    String reason,
  ) {
    return '$crop ka spray $oldDate se $newDate par muntaqil ho gaya ($reason).';
  }

  @override
  String notificationsRescheduleBatchSimTitle(int count) {
    return 'Simulated rain: $count sprays muntaqil ho gaye';
  }

  @override
  String notificationsRescheduleBatchRealTitle(int count) {
    return '$count sprays ki tareekhein badal gayin';
  }

  @override
  String notificationsRescheduleBatchEntry(
    String crop,
    String oldDate,
    String newDate,
  ) {
    return '$crop: $oldDate -> $newDate';
  }

  @override
  String get notificationsAttentionSimTitle =>
      'Simulated rain: spray par tawajjah darkar hai';

  @override
  String get notificationsAttentionRealTitle =>
      'Spray ke liye aap ki tawajjah darkar hai';

  @override
  String notificationsAttentionSingleBody(
    String crop,
    String oldDate,
    String reason,
  ) {
    return '$oldDate ka $crop spray aap ki tawajjah chahta hai ($reason).';
  }

  @override
  String notificationsAttentionBatchBody(int count, String reason) {
    return '$count tay shuda sprays par aap ki tawajjah darkar hai ($reason).';
  }

  @override
  String notificationsPriceTitle(String crop) {
    return '$crop ka matlooba mandi rate pura ho gaya';
  }

  @override
  String notificationsPriceSimTitle(String crop) {
    return 'Simulated qeemat alert: $crop';
  }

  @override
  String notificationsPriceBody(
    String crop,
    String city,
    String price,
    String source,
    String date,
  ) {
    return '$city mein $crop $price tak pohnch gayi ($source, $date)';
  }

  @override
  String get notificationsPriceSourceSample => 'sample data';

  @override
  String get notificationsPriceSourceSimulated => 'Simulated';

  @override
  String get notificationsSettingsTitle => 'Notification ki tarteeb';

  @override
  String get notificationsMasterToggle => 'Tamam notifications';

  @override
  String get notificationsMasterSubtitle =>
      'Is phone par tamam yaad-dahaniyan aur alerts rokne ke liye band karein';

  @override
  String get notificationsCategoriesHeading => 'Notification ki qismein';

  @override
  String get notificationsSprayTimingHeading => 'Spray yaad-dahani ka waqt';

  @override
  String get notificationsTimingOff => 'Band';

  @override
  String get notificationsTimingMorningOnly => 'Sirf subah (30 min pehle)';

  @override
  String get notificationsTimingEveningAndMorning => 'Pehli shaam + subah';

  @override
  String get notificationsSendTestButton => 'Test notification bhejein';

  @override
  String get notificationsTestTitle => 'Test notification';

  @override
  String get notificationsTestBody =>
      'Yeh FasalGuard ka ek test notification hai taake tasdeeq ho ke aap ke phone par alerts chal rahe hain.';

  @override
  String get notificationsTestSentSnack => 'Test notification bhej diya gaya';

  @override
  String get notificationsBatteryTitle =>
      'Background alerts chalti rakhein (Oppo / Realme)';

  @override
  String get notificationsBatteryBody =>
      'Kuch phones battery bachane ke liye alerts rok dete hain. App settings mein FasalGuard ke liye auto-launch aur unrestricted battery allow karein.';

  @override
  String get notificationsOpenAppSettings => 'App settings kholein';

  @override
  String get profileNotificationsTitle => 'Notifications aur alerts';

  @override
  String get profileNotificationsSubtitle =>
      'Inbox, channels aur yaad-dahani ka waqt dekhein';

  @override
  String get profileDefaultFarmerName => 'Kissan';

  @override
  String get profileEmptyTitle => 'Abhi khet ki tafseel darj nahi';

  @override
  String get profileEmptySubtitle =>
      'Maqami mausam, mandi aur spray mashwaron ke liye apna shehar, raqba aur faslein shamil karein.';

  @override
  String get profileAddProfileCta => 'Khet ki tafseel shamil karein';

  @override
  String get profileEditProfileCta => 'Khet ki tafseel badlein';

  @override
  String get profileFarmSectionTitle => 'Khet ki tafseel';

  @override
  String get profileEditSheetTitle => 'Khet ki tafseel tabdeel karein';

  @override
  String get profileSaveChangesCta => 'Tabdeelian mehfooz karein';

  @override
  String get profileSavedSnack => 'Khet ki tafseel mehfooz ho gayi';

  @override
  String get profileSaveError =>
      'Khet ki tafseel abhi mehfooz na ho saki. Dubara koshish karein.';

  @override
  String get profileCropsRequiredError =>
      'Kam az kam ek fasal muntakhib karein';

  @override
  String get profileCityRequiredError => 'Apna shehar muntakhib karein';

  @override
  String profileAcresValue(String acres) {
    return '$acres acre';
  }

  @override
  String get profileQuickLinksTitle => 'Account aur tarjeehat';

  @override
  String get profileVoiceSettingsTitle => 'Voice assistant ki tarteeb';

  @override
  String get profileVoiceSettingsSubtitle =>
      'Waqfe ka dauraniya, auto-speak, raftar aur miyar';

  @override
  String get profileLanguageTitle => 'App ki zaban';

  @override
  String get profileAboutDataTitle => 'Is app ke data ke baare mein';

  @override
  String get profileAboutDataSubtitle =>
      'Dekhein kya live hai, kya mehfooz hai aur kya sample ya simulated hai';

  @override
  String profileVersionFooter(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get profilePlanSectionTitle => 'Plan aur subscription';

  @override
  String get profilePlanFreeTitle => 'Free';

  @override
  String get profilePlanProTitle => 'Pro';

  @override
  String get profilePlanProDemoLabel => 'Pro (demo, koi adaigi nahi)';

  @override
  String get profilePlanActiveChip => 'Faal';

  @override
  String profilePlanFreeRule(int limit) {
    return 'Mahana $limit Crop Doctor scans';
  }

  @override
  String get profilePlanProRule => 'Lamahdood Crop Doctor scans';

  @override
  String profilePlanProPricePlanned(int price) {
    return 'Rs $price mahana (tajweez karda)';
  }

  @override
  String profilePlanUsageLine(int used, int limit) {
    return '$limit mein se $used scans istemal hue';
  }

  @override
  String profilePlanDemoUsageLine(int used) {
    return 'Is mah $used scans istemal hue';
  }

  @override
  String get profilePlanUpgradeCta => 'Pro Lein ya Muft Azmayein';

  @override
  String get profilePlanManageCta => 'Plan dekhein';

  @override
  String get profilePlanDemoSheetTitle => 'FasalGuard Pro';

  @override
  String get profilePlanDemoSheetNotice =>
      'Ya adaigi ke baghair is phone par demo Pro azmayein (Cloud Pro WhatsApp tasdeeq ke baad on hota hai).';

  @override
  String get profilePlanDemoTurnOn => 'Pro on karein (demo)';

  @override
  String get profilePlanDemoTurnOff => 'Demo Pro band karein';

  @override
  String get profilePlanCloudProActiveNote =>
      'Aap ke account par Cloud Pro plan faal hai. Yahan kisi tabdeeli ki zaroorat nahi.';

  @override
  String get cropDoctorDemoProUnlimited =>
      'Pro (demo, koi adaigi nahi): Lamahdood scans';

  @override
  String get aboutDataTitle => 'Is app ke data ke baare mein';

  @override
  String get aboutDataIntro =>
      'FasalGuard live data ko sample aur simulated cheezon se alag dikhata hai taake aapko hamesha asli haalat maloom rahe.';

  @override
  String get aboutDataWeatherTitle => 'Mausam ki peshgoi';

  @override
  String get aboutDataWeatherDesc =>
      'Aapke shehar ke coordinates ke zariye Open-Meteo se seedha 7 din ka mausam liya jata hai (koi zaati maloomat nahi bheji jati).';

  @override
  String aboutDataWeatherLive(String time) {
    return 'Open-Meteo se live • Update $time';
  }

  @override
  String aboutDataWeatherCached(String time) {
    return 'Open-Meteo ka offline record • Aakhri update $time';
  }

  @override
  String get aboutDataWeatherLoading =>
      'Open-Meteo se live mausam check ho raha hai...';

  @override
  String get aboutDataWeatherUnavailable =>
      'Abhi mausam dastiyab nahi (pichle 6 ghanton ka offline record mojood nahi).';

  @override
  String get aboutDataMandiTitle => 'Mandi rates aur farokht mashwara';

  @override
  String get aboutDataMandiDesc =>
      'Rates admin ke zariye ya naamzad zariye aur tareekh ke sath darj kiye jate hain. Purane record mein sample data shamil ho sakta hai.';

  @override
  String aboutDataMandiRecorded(
    String crop,
    String city,
    String price,
    String date,
    String source,
  ) {
    return 'Taza record ($crop, $city): $price batareekh $date • Zariya: $source';
  }

  @override
  String get aboutDataMandiSampleHistoryNote =>
      'Chart ke record mein sample data bhi shamil hai.';

  @override
  String aboutDataMandiNoPrice(String crop, String city) {
    return '$city mein $crop ka koi rate darj nahi hai.';
  }

  @override
  String get aboutDataMandiLoading =>
      'Taza mandi records check ho rahe hain...';

  @override
  String get aboutDataSourceSample => 'Sample data';

  @override
  String get aboutDataCatalogTitle => 'Fasal aur ilaj ki fehrist';

  @override
  String get aboutDataCatalogDesc =>
      'Masnooat, beemariyan aur ilaj Cloud Firestore, offline copy ya shamil sample catalogue se load hote hain.';

  @override
  String aboutDataCatalogVerifiedCount(int verified, int total) {
    return 'Mahireen se tasdeeq shuda ilaj: $total mein se $verified';
  }

  @override
  String get aboutDataCatalogUnverifiedNote =>
      'Jin dawaon par mahir ki tasdeeq nahi, istemal se pehle zarai mahir se zaroor tasdeeq karein.';

  @override
  String get aboutDataStoreTitle => 'Agri-store aur orders';

  @override
  String get aboutDataStoreDesc =>
      'Store ke orders Cash-on-Delivery ka simulated namuna hain. Koi asli adaigi nahi hoti aur koi samaan deliver nahi hota.';

  @override
  String get aboutDataAiTitle => 'Voice assistant aur Crop Doctor';

  @override
  String get aboutDataAiDesc =>
      'Awaz ke sawal aur patton ki tasweeren tajziye ke liye Google AI ko bheji jati hain. Audio recording arzi hoti hai aur fauran delete kar di jati hai.';

  @override
  String get aboutDataAiBetterVoiceOn =>
      'Behtar (online) Urdu awaz on hai: jawab ka matan bolne ke liye Google ko bheja jata hai.';

  @override
  String get aboutDataAiBetterVoiceOff =>
      'Phone ki awaz faal hai: jawab ka matan online bheje baghair aapke phone par bola jata hai.';

  @override
  String get aboutDataAccountTitle => 'Account, login aur plan';

  @override
  String get aboutDataAccountDesc =>
      'Apni profile aur data mehfooz rakhne ke liye shuru mein ya Account screen se Google sign in karein, ya mehman ke taur par isi phone par jari rakhein.';

  @override
  String get aboutDataAccountGoogle =>
      'Account backup: Google account munsalik hai';

  @override
  String get aboutDataAccountAnonymous =>
      'Account backup: Sirf is phone par arzi session';

  @override
  String aboutDataStatusPlanLine(String planLabel) {
    return 'Mojooda plan: $planLabel';
  }

  @override
  String get adminDemoControlsTitle => 'Demo controls';

  @override
  String get adminDemoControlsSubtitle =>
      'Mausam reschedule, mandi rate spike aur test notification check karne ke liye sirf admin tools (kisan screens se hata diye gaye).';

  @override
  String get adminDemoRainTitle => 'Peshgoi mein farzi barish';

  @override
  String get adminDemoRainBody =>
      'Muntakhib din par arzi shadeed barish laga kar Spray Scheduler ka auto-reschedule chalata hai.';

  @override
  String get adminDemoRainNoForecast =>
      'Is waqt live mausam dastiyab nahi; test se pehle mausam refresh karein.';

  @override
  String get adminDemoRainClearedSnack => 'Farzi barish saaf kar di gayi.';

  @override
  String get adminDemoPriceTitle => 'Mandi rate mein farzi izafa';

  @override
  String get adminDemoPriceBody =>
      'Muntakhib fasal aur shehar ke liye arzi rate barha kar price alerts check karta hai.';

  @override
  String adminDemoPriceAppliedSnack(String crop, String city) {
    return '$city mein $crop ke liye farzi qeemat laagu ho gayi.';
  }

  @override
  String get adminDemoPriceClearedSnack =>
      'Farzi mandi izafa saaf kar diya gaya.';

  @override
  String get adminDemoNotifTitle => 'Test notification';

  @override
  String get adminDemoNotifBody =>
      'Is phone par awaz aur inbox alert check karne ke liye ek namuna notification bhejta hai.';

  @override
  String get homeGreetingMorning => 'Subah bakhair';

  @override
  String get homeGreetingAfternoon => 'Dopahar bakhair';

  @override
  String get homeGreetingEvening => 'Sham bakhair';

  @override
  String homeGreetingMorningName(String name) {
    return 'Subah bakhair, $name';
  }

  @override
  String homeGreetingAfternoonName(String name) {
    return 'Dopahar bakhair, $name';
  }

  @override
  String homeGreetingEveningName(String name) {
    return 'Sham bakhair, $name';
  }

  @override
  String get homeTodaysFocusTitle => 'Aaj ki ahem tawajjuh';

  @override
  String get homeFocusPriceAlertBadge => 'Qeemat alert';

  @override
  String homeFocusPriceTargetSubtitle(String crop, String city) {
    return '$city mein $crop ka hadaf poora hua. Farokht mashwara dekhein.';
  }

  @override
  String get homeFocusNeedsAttentionBadge => 'Tawajjuh darkar';

  @override
  String homeFocusSprayTodayTitle(String crop) {
    return 'Aaj spray tay hai: $crop';
  }

  @override
  String homeFocusSprayTomorrowTitle(String crop) {
    return 'Kal spray tay hai: $crop';
  }

  @override
  String homeFocusSpraySubtitle(String window) {
    return '$window • Scheduler kholne ke liye tap karein';
  }

  @override
  String homeFocusNeedsAttentionTitle(String crop) {
    return 'Spray par tawajjuh chahiye: $crop';
  }

  @override
  String get homeFocusNeedsAttentionBody =>
      'Mausam ya schedule badal gaya hai. Mehfooz spray waqt dekhein.';

  @override
  String get homeFocusWeatherWarningTitle => 'Mausami intibah';

  @override
  String get homeFocusWeatherWarningCta => 'Schedule dekhein';

  @override
  String get homeFocusAllClearTitle => 'Aaj sab theek hai';

  @override
  String get homeFocusAllClearBody =>
      'Koi fori alert nahi. Pattay ki photo check karne ke liye Crop Doctor kholein.';

  @override
  String get homeFocusAllClearCta => 'Fasal scan karein';

  @override
  String get homeQuickStore => 'Zarai Store';

  @override
  String get homeSeeAllAction => 'Sab dekhein';

  @override
  String get homeAddCropsTitle => 'Apni faslein shamil karein';

  @override
  String get homeAddCropsSubtitle =>
      'Munasib crop health aur mandi updates ke liye gandum, kapas, chawal ya deegar faslein chunein.';

  @override
  String get homeAddCropsCta => 'Faslein chunein';

  @override
  String homeCropStatusNextSpray(String date) {
    return 'Spray $date';
  }

  @override
  String get homeMandiSnapshotTitle => 'Mandi ka haal';

  @override
  String get homeMandiOpenAdvisor => 'Advisor kholein';

  @override
  String get homeMandiNoChange => 'Koi tabdeeli nahi';

  @override
  String get homeAlertsViewAll => 'Sab dekhein';

  @override
  String get homeQuickScanSubtitle => 'Patte ki tasveer se jaanch';

  @override
  String get homeQuickVoiceSubtitle => 'Urdu ya EN mein poochein';

  @override
  String get productPackIllustrationCaption =>
      'Pack ki alamat-numa tasveer, asal photo nahi.';

  @override
  String get paymentJazzCashTitle => 'JazzCash';

  @override
  String get paymentJazzCashDesc =>
      'JazzCash account mein raqam bhej kar WhatsApp par screenshot bhejein';

  @override
  String get paymentEasyPaisaTitle => 'EasyPaisa';

  @override
  String get paymentEasyPaisaDesc =>
      'EasyPaisa account mein raqam bhej kar WhatsApp par screenshot bhejein';

  @override
  String get paymentSendToAccountHint =>
      'Order ki kul raqam is account par bhejein';

  @override
  String get paymentAccountTitleLabel => 'Account Title (Naam)';

  @override
  String get paymentAccountNumberLabel => 'Account Number';

  @override
  String get paymentCopyNumberButton => 'Copy Karein';

  @override
  String paymentAccountCopied(String number) {
    return 'Account number copy ho gaya: $number';
  }

  @override
  String paymentWhatsAppInstruction(String whatsapp) {
    return 'Adaigi ke baad tasdeeq ke liye screenshot WhatsApp ($whatsapp) par bhejein.';
  }

  @override
  String get paymentSendWhatsAppButton => 'WhatsApp par Screenshot Bhejein';

  @override
  String paymentWhatsAppOpenError(String whatsapp) {
    return 'WhatsApp nahi khul saka. $whatsapp par screenshot bhejein.';
  }

  @override
  String cartPlaceOrderWalletCta(String method) {
    return 'Order Karein ($method)';
  }

  @override
  String paymentConfirmWalletLine(String amount, String method, String number) {
    return 'Ye order karne ke baad $amount ba-zariya $method ($number) bhejein aur screenshot WhatsApp par bhejein.';
  }

  @override
  String get paymentStatusPendingTitle => 'Adaigi ki Tasdeeq Baaqi Hai';

  @override
  String get paymentStatusPendingBody =>
      'Payment screenshot WhatsApp par bhejein. Admin approve karte hi order pack ho jayega.';

  @override
  String get paymentStatusApprovedTitle =>
      'Payment Tasdeeq aur Approve Ho Gayi';

  @override
  String get paymentStatusRejectedTitle => 'Payment Tasdeeq Mein Masla';

  @override
  String get paymentStatusRejectedBody =>
      'Meherbani neeche admin ka paigham dekhein aur saaf screenshot dobara WhatsApp karein.';

  @override
  String get orderAdminNoteLabel => 'Admin ki Taraf se Update';

  @override
  String get orderRefreshStatusTooltip => 'Status Refresh Karein';

  @override
  String get adminPaymentsTitle => 'Order Payment Approvals';

  @override
  String get adminPaymentsSubtitle =>
      'WhatsApp par aaye JazzCash aur EasyPaisa screenshots check karein, update note likhein aur order approve karein.';

  @override
  String get adminPaymentsRefreshButton => 'Orders Refresh Karein';

  @override
  String get adminPaymentsEmpty =>
      'Abhi tasdeeq ke liye koi JazzCash ya EasyPaisa order mojood nahi.';

  @override
  String get adminPaymentsNoteLabel =>
      'Kisan ke liye update paigham (ikhtiyari)';

  @override
  String get adminPaymentsApprovePackButton => 'Approve aur Pack Karein';

  @override
  String get adminPaymentsApproveProButton => 'Pro Plan Approve Karein';

  @override
  String get adminPaymentsProTag => 'Pro Plan Subscription';

  @override
  String get adminPaymentsRejectButton => 'Reject Karein';

  @override
  String get adminPaymentsAdvanceButton => 'Agla Marhala';

  @override
  String adminPaymentsUpdatedSnack(String orderId) {
    return 'Order $orderId ka status update kar diya gaya.';
  }

  @override
  String get proPaymentSectionTitle => 'JazzCash ya EasyPaisa se Adaigi Karein';

  @override
  String get proPaymentSectionSubtitle =>
      'Wallet chunein, raqam bhejein aur WhatsApp par screenshot bhej kar Cloud Pro hasil karein.';

  @override
  String get proRequestWhatsAppCta =>
      'Pro Request aur WhatsApp par Screenshot Bhejein';

  @override
  String get proResendWhatsAppShort => 'WhatsApp Bhejein';

  @override
  String get proPaymentSubmitError =>
      'Is waqt Pro request jama nahi ho saki. Internet check kar ke dobara koshish karein.';
}
