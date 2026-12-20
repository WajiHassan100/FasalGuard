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
  String get statusHealthy => 'Healthy';

  @override
  String get statusAttention => 'Attention';

  @override
  String get statusWarning => 'Warning';

  @override
  String get sponsoredPartner => 'Sponsored / Verified Partner';

  @override
  String get demoDataBadge => 'Market Reference';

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
  String get loginTitle => 'Sign In to FasalGuard';

  @override
  String get loginSubtitle =>
      'Sign in with Google to keep your farm profile, scans, spray plan, and alerts backed up.';

  @override
  String get loginBenefitBackup => 'Cloud backup across phones and reinstalls';

  @override
  String get loginBenefitRestore => 'Restore your existing account in one tap';

  @override
  String get loginPrivacyNote =>
      'Your email stays private and is never shown publicly.';

  @override
  String get loginContinueGuest => 'Continue as guest';

  @override
  String get loginGuestHint =>
      'Guest data stays only on this phone until you link Google in Profile.';

  @override
  String get phoneNumberHint => '3001234567';

  @override
  String get phoneErrorInvalidPrefix => 'Number must start with 3 or 03';

  @override
  String get phoneErrorTooShort =>
      'Mobile number is too short (enter 10 digits)';

  @override
  String get phoneErrorTooLong => 'Mobile number is too long';

  @override
  String get cartPhoneOptionalHint => 'Optional for delivery updates';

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
  String pricePkr(String amount) {
    return 'Rs. $amount';
  }

  @override
  String get storeDemoStrip => 'Cash-on-Delivery Agri-Store';

  @override
  String get orderDemoTracking => 'Order Status Tracker';

  @override
  String get storeSearchHint => 'Search inputs or active ingredients...';

  @override
  String get storeCategoryAll => 'All';

  @override
  String get storeCategoryPesticides => 'Pesticides';

  @override
  String get storeCategoryFertilizers => 'Fertilizers';

  @override
  String get storeCategorySeeds => 'Seeds';

  @override
  String get storeForMyCrops => 'For my crops';

  @override
  String get storeSortLabel => 'Sort';

  @override
  String get storeSortRelevance => 'Relevance';

  @override
  String get storeSortPriceLowHigh => 'Price: Low to High';

  @override
  String get storeSortPriceHighLow => 'Price: High to Low';

  @override
  String get storeSortRating => 'Highest Rated';

  @override
  String get storeFeaturedPartners => 'Featured partners';

  @override
  String get storeAddButton => 'Add';

  @override
  String get storeOutOfStock => 'Out of stock';

  @override
  String get storeEmptyTitle => 'No products found';

  @override
  String get storeClearFilters => 'Clear filters';

  @override
  String get storeLoadError => 'Could not load store catalog.';

  @override
  String get storeCartAdded => 'Added to cart';

  @override
  String get storeMaxQtyReached => 'Maximum 10 per item allowed';

  @override
  String get storeCartTooltip => 'Cart';

  @override
  String get storeMyOrdersTooltip => 'My Orders';

  @override
  String get productActiveIngredient => 'Active ingredient';

  @override
  String get productPackSize => 'Pack size';

  @override
  String get productBrandLabel => 'Brand';

  @override
  String get productDeliveryOneDay => 'Estimated delivery: 1 day';

  @override
  String productDeliveryDays(int days) {
    return 'Estimated delivery: $days days';
  }

  @override
  String get productGoodFor => 'Good for';

  @override
  String get productSafetyWarning =>
      'Read the label. Wear gloves and a mask. Keep away from children and water sources.';

  @override
  String get productAddToCart => 'Add to cart';

  @override
  String get productQuantityLabel => 'Quantity';

  @override
  String get productLoadError => 'Could not load product details.';

  @override
  String get cartTitle => 'My Cart';

  @override
  String get myOrdersTitle => 'My Orders';

  @override
  String get cartEmptyTitle => 'Your cart is empty';

  @override
  String get cartEmptySubtitle =>
      'Browse seeds, fertilizers, and crop protection medicines.';

  @override
  String get cartBrowseStore => 'Browse store';

  @override
  String get cartAddedByAgent => 'Added by FasalGuard agent';

  @override
  String get cartReviewBeforeOrdering => 'Review before ordering';

  @override
  String get cartNoLongerAvailable => 'No longer available';

  @override
  String get cartRemoveItem => 'Remove';

  @override
  String get cartItemRemoved => 'Item removed from cart';

  @override
  String get cartUndo => 'Undo';

  @override
  String get cartDeliveryDetails => 'Delivery Details';

  @override
  String get cartCityLabel => 'City';

  @override
  String get cartAddressLabel => 'Delivery Address';

  @override
  String get cartAddressHint => 'House, chak, village, or nearest landmark';

  @override
  String get cartAddressError =>
      'Enter at least 5 characters for your delivery address';

  @override
  String get cartPhoneLabel => 'Contact Number';

  @override
  String get cartPaymentMethodTitle => 'Payment Method';

  @override
  String get cartCashOnDelivery => 'Cash on Delivery';

  @override
  String get cartCashOnDeliveryDesc => 'Pay in cash when your parcel arrives';

  @override
  String get cartSummaryTitle => 'Price Summary';

  @override
  String get cartSubtotal => 'Subtotal';

  @override
  String get cartDeliveryFeeDemo => 'Delivery fee';

  @override
  String get cartFree => 'Free';

  @override
  String cartFreeDeliveryHint(String amount) {
    return 'Add $amount more for free delivery';
  }

  @override
  String get cartTotal => 'Total';

  @override
  String get cartPlaceOrderCta => 'Place Order (Cash on Delivery)';

  @override
  String get cartInvalidRemoveUnavailable =>
      'Remove unavailable items to place order';

  @override
  String get cartInvalidOutOfStock =>
      'Remove out-of-stock items to place order';

  @override
  String get cartInvalidCity => 'Complete your farm city first to place order';

  @override
  String get cartConfirmTitle => 'Confirm Order';

  @override
  String cartConfirmPayLine(String total) {
    return 'Pay $total in cash on delivery';
  }

  @override
  String get cartConfirmButton => 'Confirm Order';

  @override
  String get cartCancelButton => 'Cancel';

  @override
  String get orderPlacedHeader => 'Order placed';

  @override
  String get orderIdLabel => 'Order ID';

  @override
  String get orderStatusPlaced => 'Placed';

  @override
  String get orderStatusPacked => 'Packed';

  @override
  String get orderStatusOutForDelivery => 'Out for delivery';

  @override
  String get orderStatusDelivered => 'Delivered';

  @override
  String get orderSkipNextStepDemo => 'Advance next step';

  @override
  String get orderItemsTitle => 'Order Items';

  @override
  String get orderEmptyTitle => 'No orders yet';

  @override
  String get orderEmptySubtitle =>
      'Your Cash-on-Delivery orders will appear here.';

  @override
  String get orderSingleItemCount => '1 item';

  @override
  String orderMultipleItemsCount(int count) {
    return '$count items';
  }

  @override
  String get orderNotFound => 'Order not found';

  @override
  String get orderSimulatedStepTag => 'Tracking preview step';

  @override
  String get orderViewAll => 'View all orders';

  @override
  String mandiRatePerMann(String amount) {
    return 'Rs. $amount / mann';
  }

  @override
  String get mandiPerMannUnit => 'per 40 kg (mann)';

  @override
  String get mandiUpdatedToday => 'Updated today';

  @override
  String get mandiCropLabel => 'Crop';

  @override
  String get mandiChartTitle => 'Price Trend';

  @override
  String get mandiSevenDays => '7 Days';

  @override
  String get mandiThirtyDays => '30 Days';

  @override
  String get mandiChartMin => 'Min';

  @override
  String get mandiChartMax => 'Max';

  @override
  String get mandiChartEmpty => 'No price history available';

  @override
  String get mandiNearestMandisTitle => 'Nearest Mandis';

  @override
  String mandiAllCropsInCityTitle(String city) {
    return 'All crops in $city';
  }

  @override
  String get mandiDistanceZero => 'Your city';

  @override
  String mandiDistanceKm(String km) {
    return '$km km away';
  }

  @override
  String get mandiOpenAdvisorCta => 'Set Target Price / Sell Advisor';

  @override
  String get mandiLoadError => 'Could not load mandi rates.';

  @override
  String get mandiEmptyTitle => 'No mandi rates available';

  @override
  String get mandiSimulatedBadge => 'Simulated event';

  @override
  String get sellAdvisorTitle => 'Sell-Time Advisor';

  @override
  String get sellTargetPriceLabel => 'Target Price (PKR / mann)';

  @override
  String get sellTargetDecreaseTooltip => 'Decrease target by 50';

  @override
  String get sellTargetIncreaseTooltip => 'Increase target by 50';

  @override
  String get sellCurrentPriceLabel => 'Current Price';

  @override
  String get sellProgressLabel => 'Current vs Target';

  @override
  String sellGapBelow(String amount, String pct) {
    return '$amount below target ($pct%)';
  }

  @override
  String sellGapMetOrAbove(String amount) {
    return 'Target reached (+$amount)';
  }

  @override
  String get sellDecisionSellNow => 'SELL NOW';

  @override
  String get sellDecisionHold => 'HOLD';

  @override
  String get sellDecisionNoConclusion => 'NO CONCLUSION';

  @override
  String get sellReasonInsufficientData =>
      'Not enough recent price history (need at least 5 recorded days in the last 14 days).';

  @override
  String get sellReasonStaleData =>
      'Latest recorded price is more than 3 days old — wait for a fresh mandi update before deciding.';

  @override
  String get sellReasonInvalidInput =>
      'Enter a valid positive target price and check market data.';

  @override
  String get sellReasonTargetReached =>
      'Today\'s mandi rate has reached or passed your target price.';

  @override
  String get sellReasonNearTargetAndFalling =>
      'Price is very close to your target (97%+) and trending down — selling now locks in value.';

  @override
  String sellReasonBelowTarget(String amount) {
    return 'Current mandi price is still $amount below your target.';
  }

  @override
  String get sellReasonApproachingTarget =>
      'Price is within 5% of your target and moving upward.';

  @override
  String sellReasonTrendRising(String slope) {
    return '7-day price trend is rising ($slope% / day).';
  }

  @override
  String sellReasonTrendFlat(String slope) {
    return '7-day price trend is steady ($slope% / day).';
  }

  @override
  String sellReasonTrendFalling(String slope) {
    return '7-day price trend is falling ($slope% / day).';
  }

  @override
  String sellNearestMandiLine(String market, String distance) {
    return 'Nearest mandi: $market ($distance)';
  }

  @override
  String sellBetterPriceNearby(String market, String delta, String distance) {
    return 'Better price in $market (+$delta, $distance)';
  }

  @override
  String get sellSaveAlertCta => 'Save Price Alert';

  @override
  String sellAlertSavedSnack(String crop, String city) {
    return 'Price alert saved for $crop in $city';
  }

  @override
  String get sellAlertErrorPositive =>
      'Enter a positive whole number target price';

  @override
  String sellAlertErrorOutOfRange(String min, String max) {
    return 'Target must be between $min and $max (50%–200% of current price)';
  }

  @override
  String get sellAlertErrorMaxActive =>
      'Maximum 10 active alerts allowed. Cancel or delete one first.';

  @override
  String get sellMyAlertsTitle => 'My Alerts';

  @override
  String get sellNoAlertsYet => 'No price alerts saved yet';

  @override
  String get sellAlertStatusActive => 'Active';

  @override
  String get sellAlertStatusTriggered => 'Triggered';

  @override
  String get sellAlertStatusCancelled => 'Cancelled';

  @override
  String sellAlertTriggeredDetail(String price, String time) {
    return 'Hit $price at $time';
  }

  @override
  String get sellAlertCancelTooltip => 'Cancel alert';

  @override
  String get sellAlertDeleteTooltip => 'Delete alert';

  @override
  String get sellSimulatePriceHitCta => 'Simulate Price Hit';

  @override
  String get sellResetSimulationCta => 'Reset Simulation';

  @override
  String homeTriggeredPriceAlert(String crop, String price, String city) {
    return '$crop reached $price in $city: Sell now?';
  }

  @override
  String get homeAlertViewAction => 'View';

  @override
  String get schedulerTitle => 'Spray Scheduler';

  @override
  String schedulerLiveWeatherCity(String city) {
    return 'Live weather for $city';
  }

  @override
  String get schedulerSimulatedTag => 'Simulated';

  @override
  String get schedulerDosageDemoDisclaimer =>
      'Dosage guidance: confirm with an agri expert';

  @override
  String get schedulerWindowMorning => '6:00–10:00 AM';

  @override
  String get schedulerWindowEvening => '4:00–7:00 PM';

  @override
  String schedulerDayGoodBanner(String window) {
    return 'Good day to spray, best time $window';
  }

  @override
  String schedulerDayCautionBanner(String reasons, String window) {
    return 'Caution ($reasons), preferred window $window';
  }

  @override
  String schedulerDayAvoidBanner(String reasons) {
    return 'Avoid spraying ($reasons)';
  }

  @override
  String schedulerDayTasksCount(int count) {
    return '$count planned spray(s) on this day';
  }

  @override
  String get schedulerPlannedSpraysTitle => 'Planned Sprays';

  @override
  String get schedulerEmptyTitle => 'No sprays planned yet';

  @override
  String get schedulerEmptySubtitle =>
      'Plan your crop spray around safe weather windows.';

  @override
  String get schedulerPlanFirstCta => 'Plan your first spray';

  @override
  String get schedulerAddSprayCta => 'Add Spray';

  @override
  String get schedulerManagementReminder =>
      'Management reminder (no chemical spray)';

  @override
  String get schedulerStatusScheduled => 'Scheduled';

  @override
  String get schedulerStatusRescheduled => 'Rescheduled';

  @override
  String get schedulerStatusCompleted => 'Completed';

  @override
  String get schedulerStatusCancelled => 'Cancelled';

  @override
  String get schedulerStatusOverdue => 'Overdue';

  @override
  String get schedulerStatusNeedsAttention => 'Needs attention';

  @override
  String schedulerFarmTotalDosage(
    String medicine,
    String unit,
    String water,
    String acres,
  ) {
    return '$medicine $unit medicine + $water L water for $acres acres';
  }

  @override
  String schedulerFarmMedicineOnlyTotal(
    String medicine,
    String unit,
    String acres,
  ) {
    return '$medicine $unit medicine for $acres acres';
  }

  @override
  String schedulerPerAcreDosage(String amount, String unit) {
    return '$amount $unit/acre';
  }

  @override
  String schedulerIntervalDays(int days) {
    return 'Every $days days';
  }

  @override
  String schedulerReasonMovedBanner(
    String reason,
    String oldDate,
    String newDate,
  ) {
    return '$reason on $oldDate. Rescheduled to $newDate.';
  }

  @override
  String schedulerNewScheduleStrip(String date, String window) {
    return 'New schedule: $date • $window';
  }

  @override
  String get schedulerRescheduleReasonRain => 'Rain expected';

  @override
  String get schedulerRescheduleReasonWind => 'Strong wind';

  @override
  String get schedulerRescheduleReasonHeat => 'High heat';

  @override
  String get schedulerRescheduleReasonNoData => 'Weather unavailable';

  @override
  String get schedulerRescheduleReasonManual => 'Manually moved';

  @override
  String get schedulerNeedsAttentionNoSafeDay =>
      'No safe spray day in the next 7 days. Check again later.';

  @override
  String get schedulerNeedsAttentionMaxMoves =>
      'Rescheduled 3 times due to bad weather. Review and pick a day manually.';

  @override
  String get schedulerCheckAgainCta => 'Check again';

  @override
  String get schedulerActionDone => 'Mark as done';

  @override
  String get schedulerActionReschedule => 'Reschedule';

  @override
  String get schedulerActionCancel => 'Cancel';

  @override
  String get schedulerActionDelete => 'Delete';

  @override
  String get schedulerTaskRemovedSnack => 'Spray task removed';

  @override
  String get schedulerTaskCancelledSnack => 'Spray task cancelled';

  @override
  String get schedulerAddSheetTitle => 'Plan New Spray';

  @override
  String get schedulerDiseaseOptionalLabel => 'Disease / Pest (Optional)';

  @override
  String get schedulerNoneOption => 'General spray / None';

  @override
  String get schedulerProductOptionalLabel => 'Recommended Product (Optional)';

  @override
  String get schedulerChooseDateLabel => 'Choose Spray Day (7-Day Forecast)';

  @override
  String get schedulerPlanButton => 'Plan this spray';

  @override
  String get schedulerManualSheetTitle => 'Choose New Spray Day';

  @override
  String get schedulerUnsafeDayTitle => 'Unsafe Weather Day';

  @override
  String schedulerUnsafeDayBody(String date, String reasons) {
    return 'Weather conditions on $date ($reasons) are risky for spraying. Schedule on this day anyway?';
  }

  @override
  String get schedulerProceedAnywayCta => 'Schedule anyway';

  @override
  String get schedulerDemoPickDateLabel => 'Simulate rain on';

  @override
  String get schedulerSimulateRainCta => 'Simulate Rain Alert';

  @override
  String get schedulerResetRainCta => 'Reset Simulation';

  @override
  String schedulerSimulatedSnack(String date, int count) {
    return 'Rain simulated for $date. $count spray(s) rescheduled.';
  }

  @override
  String get schedulerLoadError =>
      'Weather forecast is required to plan safe sprays.';

  @override
  String get schedulerSuitabilityGoodChip => 'Safe';

  @override
  String get schedulerSuitabilityCautionChip => 'Caution';

  @override
  String get schedulerSuitabilityAvoidChip => 'Unsafe';

  @override
  String homeRescheduleAlert(
    String reason,
    String oldDate,
    String crop,
    String newDate,
  ) {
    return '$reason on $oldDate. $crop spray moved to $newDate.';
  }

  @override
  String get agentTimelineTitle => 'Agent Activity';

  @override
  String get agentActionTakenBadge => 'Action taken';

  @override
  String get agentStepGetFarmProfileRunning => 'Checking farm profile...';

  @override
  String get agentStepGetFarmProfileDone => 'Checked farm profile';

  @override
  String get agentStepGetFarmProfileFailed => 'Could not read farm profile';

  @override
  String get agentStepGetWeatherRunning => 'Fetching weather forecast...';

  @override
  String get agentStepGetWeatherDone => 'Checked 7-day forecast';

  @override
  String get agentStepGetWeatherFailed => 'Weather forecast unavailable';

  @override
  String get agentStepCheckSprayRunning => 'Checking spray suitability...';

  @override
  String get agentStepCheckSprayDone => 'Checked spray window';

  @override
  String get agentStepCheckSprayFailed => 'Spray suitability check failed';

  @override
  String get agentStepGetTreatmentRunning => 'Looking up treatment & dosage...';

  @override
  String get agentStepGetTreatmentDone => 'Loaded treatment plan';

  @override
  String get agentStepGetTreatmentFailed => 'Treatment lookup failed';

  @override
  String get agentStepListProductsRunning => 'Searching Agri-Store products...';

  @override
  String get agentStepListProductsDone => 'Searched Agri-Store catalog';

  @override
  String get agentStepListProductsFailed => 'Agri-Store search failed';

  @override
  String get agentStepScheduleSprayRunning => 'Scheduling safe spray day...';

  @override
  String get agentStepScheduleSprayDone => 'Scheduled spray task';

  @override
  String get agentStepScheduleSprayFailed => 'Could not schedule spray';

  @override
  String get agentStepAddToCartRunning => 'Adding medicine to cart...';

  @override
  String get agentStepAddToCartDone => 'Added medicine to cart for review';

  @override
  String get agentStepAddToCartFailed => 'Could not add medicine to cart';

  @override
  String get agentStepGetMandiPriceRunning => 'Checking mandi rates...';

  @override
  String get agentStepGetMandiPriceDone => 'Checked mandi rates';

  @override
  String get agentStepGetMandiPriceFailed => 'Mandi rates unavailable';

  @override
  String get agentStepGetSellAdviceRunning =>
      'Evaluating Sell / Hold advice...';

  @override
  String get agentStepGetSellAdviceDone => 'Evaluated Sell / Hold decision';

  @override
  String get agentStepGetSellAdviceFailed => 'Sell advice unavailable';

  @override
  String get agentStepCreateAlertRunning => 'Creating mandi price alert...';

  @override
  String get agentStepCreateAlertDone => 'Created mandi price alert';

  @override
  String get agentStepCreateAlertFailed => 'Could not create price alert';

  @override
  String agentStepGenericRunning(String tool) {
    return 'Running $tool...';
  }

  @override
  String agentStepGenericDone(String tool) {
    return 'Completed $tool';
  }

  @override
  String agentStepGenericFailed(String tool) {
    return 'Failed $tool';
  }

  @override
  String get agentErrorOffline =>
      'You appear offline. Please connect to the internet and try again.';

  @override
  String get agentErrorTimeout =>
      'The advisor took too long to respond. Please try again.';

  @override
  String get agentErrorQuota =>
      'AI service is busy right now. Please wait a moment and try again.';

  @override
  String get agentErrorUnavailable =>
      'AI advisor is unavailable right now. Please try again later.';

  @override
  String get agentErrorSafety =>
      'This request could not be answered due to safety guidelines.';

  @override
  String get agentErrorInvalid =>
      'Received an unexpected AI response. Please try again.';

  @override
  String get agentErrorCancelled => 'Request cancelled.';

  @override
  String get agentUnverifiedFiguresWarning =>
      'Some figures in this reply could not be verified directly against tool outputs. Please confirm key numbers in the app.';

  @override
  String get agentStepLimitWarning =>
      'Reached maximum tool steps and summarized progress so far.';

  @override
  String get agentDoneByYouBadge => 'Done by you';

  @override
  String get agentStepDiagnoseLeafRunning => 'Analyzing leaf photo...';

  @override
  String get agentStepDiagnoseLeafDone => 'Analyzed leaf photo';

  @override
  String get agentStepDiagnoseLeafFailed => 'Leaf photo analysis failed';

  @override
  String cropDoctorFreeScansLeft(int remaining, int total) {
    return '$remaining of $total free scans left this month';
  }

  @override
  String get cropDoctorGoPro => 'Go Pro';

  @override
  String get cropDoctorProUnlimited => 'Pro Plan: Unlimited leaf scans';

  @override
  String get cropDoctorQuotaExhaustedTitle => 'Free monthly scan limit reached';

  @override
  String cropDoctorQuotaExhaustedBody(int total) {
    return 'You have used all $total free scans this month. Upgrade to Pro for unlimited scans.';
  }

  @override
  String get cropDoctorSelectCropLabel => 'Which crop is this leaf from?';

  @override
  String get cropDoctorViewfinderHint =>
      'Place one affected leaf inside the frame';

  @override
  String get cropDoctorPhotoTips =>
      'Use bright daylight, hold steady, and avoid dark shadows or blurry focus.';

  @override
  String get cropDoctorCameraFlashNote =>
      'Flash & focus are controlled in camera';

  @override
  String get cropDoctorTakePhoto => 'Take photo';

  @override
  String get cropDoctorChooseGallery => 'Choose from gallery';

  @override
  String get cropDoctorPermissionDeniedTitle => 'Camera permission needed';

  @override
  String get cropDoctorPermissionDeniedBody =>
      'Camera access is blocked. You can still pick a leaf photo from your gallery.';

  @override
  String get cropDoctorPickError =>
      'Could not open the selected image. Please try again.';

  @override
  String get cropDoctorConsentTitle => 'Leaf Photo Privacy';

  @override
  String get cropDoctorConsentBody =>
      'Your leaf photo is sent to Google\'s AI for analysis. It is not shared with anyone else by FasalGuard.';

  @override
  String get cropDoctorConsentAccept => 'Accept & Continue';

  @override
  String get cropDoctorConsentCancel => 'Cancel';

  @override
  String get cropDoctorRecentScansTitle => 'Recent scans';

  @override
  String get cropDoctorRecentEmpty =>
      'No leaf scans yet. Take a clear photo above to check crop health.';

  @override
  String get cropDoctorDeleteScan => 'Delete scan';

  @override
  String get cropDoctorDeleteConfirmTitle => 'Delete this scan?';

  @override
  String get cropDoctorDeleteConfirmBody =>
      'This removes the saved scan and leaf photo from your phone.';

  @override
  String get cropDoctorOutcomeHealthy => 'Looks healthy';

  @override
  String get cropDoctorOutcomeNotSure => 'Not sure';

  @override
  String get cropDoctorOutcomeDiseased => 'Disease detected';

  @override
  String get cropDoctorResultTitle => 'Diagnosis & Treatment';

  @override
  String get cropDoctorScanNotFound => 'Saved scan could not be found.';

  @override
  String get cropDoctorBackToCapture => 'Back to Crop Doctor';

  @override
  String get cropDoctorAnalyzingTitle => 'Analyzing your leaf...';

  @override
  String get cropDoctorPlanningTitle =>
      'Creating your treatment & spray plan...';

  @override
  String get cropDoctorConfidenceLabel => 'AI confidence (approximate)';

  @override
  String cropDoctorSeverityLabel(String severity) {
    return 'Severity: $severity';
  }

  @override
  String get cropDoctorSeverityLow => 'Low';

  @override
  String get cropDoctorSeverityMedium => 'Medium';

  @override
  String get cropDoctorSeverityHigh => 'High';

  @override
  String get cropDoctorDemoDosageBanner =>
      'Dosage guidance: confirm with an agri expert';

  @override
  String get cropDoctorTreatmentTitle => 'Treatment Plan';

  @override
  String get cropDoctorRecommendedMedicine => 'Recommended medicine';

  @override
  String cropDoctorActiveIngredient(String name) {
    return 'Active ingredient: $name';
  }

  @override
  String get cropDoctorPerAcreLabel => 'Per acre';

  @override
  String cropDoctorFarmTotalLabel(String acres) {
    return 'Total for $acres acres';
  }

  @override
  String cropDoctorDosageValue(String amount, String unit) {
    return '$amount $unit';
  }

  @override
  String cropDoctorWaterVolume(String litres) {
    return 'Water: $litres L';
  }

  @override
  String cropDoctorSprayInterval(int days, int maxApps) {
    return 'Interval: every $days days (max $maxApps sprays)';
  }

  @override
  String cropDoctorPreHarvestDays(int days) {
    return 'Stop at least $days days before harvest';
  }

  @override
  String get cropDoctorBestSprayTimeTitle => 'Best spray conditions';

  @override
  String get cropDoctorSafetyNotesTitle => 'Safety notes';

  @override
  String get cropDoctorNoChemicalTitle =>
      'No chemical spray medicine applies to this condition.';

  @override
  String get cropDoctorCulturalAdviceTitle => 'Recommended field management';

  @override
  String get cropDoctorSymptomsTitle => 'Observed symptoms';

  @override
  String get cropDoctorAgentSaysTitle => 'FasalGuard says';

  @override
  String get cropDoctorAiDisclaimer =>
      'AI suggestion: confirm with an agri expert before spraying or purchasing inputs.';

  @override
  String get cropDoctorPartialPlanNotice =>
      'Some steps could not be completed automatically. Complete them below or retry.';

  @override
  String get cropDoctorWeatherUnavailableNotice =>
      'Treatment shown below, but weather data is unavailable right now for auto-scheduling.';

  @override
  String get cropDoctorRetryPlan => 'Retry planning';

  @override
  String get cropDoctorRetryScheduling => 'Retry scheduling';

  @override
  String get cropDoctorScheduleSprayNow => 'Schedule spray now';

  @override
  String get cropDoctorAddToCartNow => 'Add to cart now';

  @override
  String get cropDoctorApproveAndOrder =>
      'Approve and Order (Cash on Delivery)';

  @override
  String get cropDoctorAddMedicineFirstHint =>
      'Add the recommended medicine to your cart first to continue to Cash on Delivery checkout.';

  @override
  String get cropDoctorViewSchedule => 'View schedule';

  @override
  String get cropDoctorNewScan => 'New scan';

  @override
  String get cropDoctorTryAgain => 'Try again';

  @override
  String get cropDoctorChooseAnotherPhoto => 'Choose another photo';

  @override
  String get cropDoctorHealthyTitle => 'Your crop leaf looks healthy';

  @override
  String get cropDoctorHealthyBody =>
      'No listed disease or pest was detected on this leaf. Keep monitoring regularly and maintain field hygiene.';

  @override
  String get cropDoctorNotSureTitle => 'Not sure — could not confirm a disease';

  @override
  String get cropDoctorReasonNotLeaf =>
      'The photo does not clearly show a plant leaf or crop foliage.';

  @override
  String get cropDoctorReasonPoorQuality =>
      'The image is blurry, dark, or overexposed to inspect clearly.';

  @override
  String get cropDoctorReasonLowConfidence =>
      'Matching symptoms are unclear below safe confidence threshold.';

  @override
  String get cropDoctorReasonUnknownLabel =>
      'Symptoms do not match any curated condition safely.';

  @override
  String get cropDoctorRetakeTipsTitle => 'How to get a clear scan';

  @override
  String get cropDoctorRetakeTipsBody =>
      'Hold your camera steady 15–20 cm from one leaf in bright daylight, fill the frame cleanly, and avoid shadows. If symptoms spread, consult your local agriculture extension officer.';

  @override
  String get homeCropStatusHealthy => 'Healthy';

  @override
  String homeCropStatusNeedsAttention(String disease) {
    return 'Needs attention: $disease';
  }

  @override
  String get splashConnectInternet =>
      'Connect to the internet to set up FasalGuard';

  @override
  String get splashSignInRequiredSubtext =>
      'Internet is needed once on first launch to set up your private cloud backup.';

  @override
  String dataOriginLive(String time) {
    return 'Live • Updated $time';
  }

  @override
  String dataOriginCached(String time) {
    return 'Offline copy ($time)';
  }

  @override
  String get dataOriginBundled => 'Local catalogue';

  @override
  String get mandiSourceAdminManual => 'Admin entry';

  @override
  String get mandiSourceDemoGenerator => 'Market archive';

  @override
  String get mandiSourceAmisImport => 'AMIS import';

  @override
  String mandiSourceLine(String source, String date) {
    return 'Source: $source, $date';
  }

  @override
  String mandiLastRecordedDate(String date) {
    return 'Last recorded $date';
  }

  @override
  String mandiStaleWarningBanner(String date) {
    return 'Last recorded $date — over 3 days old (stale). Alerts and Sell advice are paused.';
  }

  @override
  String get mandiChartIncludesDemo => 'Includes historical market data';

  @override
  String get mandiNoPriceRecordedTitle => 'No price recorded';

  @override
  String get mandiNoPriceRecordedBody =>
      'No mandi rate has been recorded for this crop and city yet.';

  @override
  String get mandiNoRecentPrice => 'No recent price';

  @override
  String treatmentVerifiedBy(String name, String date) {
    return 'Verified by $name, $date';
  }

  @override
  String debugAdminStatus(String value) {
    return 'Admin: $value';
  }

  @override
  String get debugAdminYes => 'yes';

  @override
  String get debugAdminNo => 'no';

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
      'Manage live mandi rates, catalogue & dosages';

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
  String get voiceSettingsTitle => 'Voice Settings';

  @override
  String get voiceSettingsSilenceLabel => 'Pause before sending';

  @override
  String get voiceSilenceShort => '1.5 s';

  @override
  String get voiceSilenceDefault => '2.0 s';

  @override
  String get voiceSilenceLong => '3.0 s';

  @override
  String get voiceSilenceManual => 'Manual only';

  @override
  String get voiceSettingsAutoSpeak => 'Speak replies aloud';

  @override
  String get voiceSettingsSpeedLabel => 'Speaking speed';

  @override
  String get voiceSpeedSlow => 'Slow';

  @override
  String get voiceSpeedNormal => 'Normal';

  @override
  String get voiceSettingsQualityLabel => 'Voice quality';

  @override
  String get voiceQualityBetterOnline => 'Better (online)';

  @override
  String get voiceQualityPhoneVoice => 'Phone voice';

  @override
  String get voiceClearConversation => 'Clear conversation';

  @override
  String get voiceClearConfirmTitle => 'Clear conversation?';

  @override
  String get voiceClearConfirmBody =>
      'This removes the current chat from this screen. Saved alerts, sprays, and cart items stay safe.';

  @override
  String get voiceViewPrivacyNotice => 'Privacy notice';

  @override
  String get voicePrivacyTitle => 'Voice Assistant Privacy';

  @override
  String get voicePrivacyBody =>
      'Your voice is sent to Google\'s AI to understand your question. When \"Better (online)\" voice quality is on, reply text is also sent to Google to be spoken. FasalGuard does not keep recordings.';

  @override
  String get voicePrivacyAccept => 'Accept & continue';

  @override
  String get voicePrivacyCancel => 'Cancel';

  @override
  String get voiceEmptyTitle => 'Ask your crop & mandi assistant';

  @override
  String get voiceEmptySubtitle =>
      'Tap the microphone and speak naturally in Urdu or English. Short thinking pauses will not cut you off.';

  @override
  String get voiceSuggestionsLabel => 'Try asking';

  @override
  String get voiceSuggestionSpray => 'Should I spray tomorrow?';

  @override
  String get voiceSuggestionWheatRate => 'What is wheat rate in Multan?';

  @override
  String get voiceSuggestionSprayMildew =>
      'Schedule a spray for wheat leaf rust';

  @override
  String get voiceSuggestionMedicinePrice => 'How much is propiconazole?';

  @override
  String get voiceUrduScriptHint =>
      'In Roman Urdu mode, voice replies are written and spoken in Urdu script for clearer pronunciation.';

  @override
  String get voiceYouSaidLabel => 'You said';

  @override
  String get voiceTypedLabel => 'You';

  @override
  String get voiceEditResend => 'Wrong? Edit and resend';

  @override
  String get voiceEditDialogTitle => 'Edit your question';

  @override
  String get voiceEditDialogHint => 'Fix what you said and send again';

  @override
  String get voiceEditSendButton => 'Send';

  @override
  String get voiceAssistantReplyLabel => 'FasalGuard reply';

  @override
  String get voicePlayReply => 'Listen';

  @override
  String get voiceStopPlayback => 'Stop';

  @override
  String get voiceListenAnyway => 'Listen anyway';

  @override
  String get voiceUnverifiedNotice =>
      'Reply contains unverified numbers — read carefully before acting.';

  @override
  String voiceWhatIDidTitle(int count) {
    return 'What I did ($count)';
  }

  @override
  String get voiceActionAddedToCart => 'Added to cart for review';

  @override
  String get voiceActionViewCart => 'Open Cart';

  @override
  String get voiceActionSprayScheduled => 'Spray task saved';

  @override
  String get voiceActionViewScheduler => 'Open Scheduler';

  @override
  String get voiceActionAlertCreated => 'Price alert saved';

  @override
  String get voiceActionViewMandi => 'Open Advisor';

  @override
  String get voiceConfirmAlertTitle => 'Confirm price alert';

  @override
  String get voiceConfirmSprayTitle => 'Confirm spray schedule';

  @override
  String voiceConfirmTargetDetail(
    String crop,
    String city,
    int target,
    int current,
  ) {
    return '$crop ($city) • Target Rs. $target/maund (current Rs. $current)';
  }

  @override
  String voiceConfirmSprayDetail(String crop, String date, String window) {
    return '$crop • $date ($window)';
  }

  @override
  String get voiceConfirmSprayUnsafeWarning =>
      'No ideal window in forecast yet — double-check weather before spraying.';

  @override
  String get voiceConfirmButton => 'Confirm';

  @override
  String get voiceCancelButton => 'Cancel';

  @override
  String get voiceStatusConfirmed => 'Confirmed';

  @override
  String get voiceStatusCancelled => 'Cancelled';

  @override
  String get voiceStatusFailed => 'Could not save';

  @override
  String get voiceConfirmationDoneAlert => 'Done! Price alert saved.';

  @override
  String get voiceConfirmationDoneSpray => 'Done! Spray scheduled.';

  @override
  String get agentStepWaitingConfirmation => 'Waiting for confirmation';

  @override
  String get voiceUrduMissingTitle =>
      'Urdu voice is not installed on this phone. You can still read the answers.';

  @override
  String get voiceUrduMissingSteps =>
      'Open phone Settings -> Accessibility / Text-to-speech -> Google Speech Services -> Install Urdu voice data.';

  @override
  String get voiceUrduMissingOpenSettings => 'Open TTS settings';

  @override
  String get voiceUrduMissingRecheck => 'Check again';

  @override
  String get voicePhaseCheckingPermission => 'Checking microphone access...';

  @override
  String get voicePhaseListening => 'Listening... take your time';

  @override
  String voicePhasePausedCountdown(int seconds) {
    return 'Sending in ${seconds}s... speak to continue';
  }

  @override
  String get voicePhaseManualHint => 'Tap stop when you finish speaking';

  @override
  String get voicePhaseTranscribing => 'Understanding your voice...';

  @override
  String get voicePhaseThinking => 'Checking farm tools...';

  @override
  String get voicePhaseSpeaking => 'Speaking reply...';

  @override
  String get voiceStopAndSend => 'Finish';

  @override
  String get voiceCancelRecording => 'Cancel';

  @override
  String get voiceTypeToggleLabel => 'Type a question instead';

  @override
  String get voiceTypeInputHint => 'Type your question...';

  @override
  String get voiceMicButtonLabel => 'Tap to speak';

  @override
  String get voiceErrMicDenied =>
      'Microphone permission is needed to use voice. Allow access or type below.';

  @override
  String get voiceErrMicPermanentlyDenied =>
      'Microphone permission is disabled in Settings. Open Settings to enable it, or type below.';

  @override
  String get voiceOpenAppSettings => 'Open Settings';

  @override
  String get voiceErrRecorderFailed =>
      'Could not start the microphone recorder. Please try again or type below.';

  @override
  String get voiceErrTooShort =>
      'Recording was too short. Please speak clearly and try again.';

  @override
  String get voiceErrNoSpeech =>
      'No speech heard. Move closer to the mic and try again.';

  @override
  String get voiceErrUnclearAudio =>
      'Could not clearly hear your question. Please try again or type it.';

  @override
  String get voiceErrInterrupted =>
      'Recording stopped because another app or call used audio.';

  @override
  String get voiceErrOffline =>
      'Internet connection needed to understand voice. Check connection and retry.';

  @override
  String get voiceErrTimeout => 'Voice request timed out. Please try again.';

  @override
  String get voiceErrRateLimited =>
      'Voice service is busy right now. Wait a moment and try again.';

  @override
  String get voiceErrBlocked =>
      'Could not process that audio. Please rephrase your question.';

  @override
  String get voiceErrModelUnavailable =>
      'Voice service is temporarily unavailable. Try again shortly.';

  @override
  String get voiceErrTranscriptionFailed =>
      'Could not turn audio into text. Please try again.';

  @override
  String get voiceErrToolFailed =>
      'Could not complete that action. Please try again.';

  @override
  String get accountScreenTitle => 'Account';

  @override
  String get accountTemporaryTitle => 'Temporary session';

  @override
  String get accountTemporaryBody =>
      'Temporary session: your data is only safe on this phone and may be lost on reinstall.';

  @override
  String get accountLinkedTitle => 'Google account linked';

  @override
  String get accountLinkedBody =>
      'Your crops, spray tasks, mandi alerts, cart and scans are backed up to your Google account and restore if you reinstall.';

  @override
  String get accountContinueWithGoogle => 'Continue with Google';

  @override
  String get accountSignOutButton => 'Sign out';

  @override
  String get accountLinkSuccessMessage =>
      'Google account linked. Your data stays safe with your account.';

  @override
  String get accountSwitchSuccessMessage =>
      'Switched to your Google account and restored your saved data.';

  @override
  String get accountSignOutSuccessMessage =>
      'Signed out. Started a new empty temporary session on this phone.';

  @override
  String get accountCancelledMessage => 'Google sign-in was cancelled.';

  @override
  String get accountOfflineError =>
      'No internet connection. Connect to the internet and try again.';

  @override
  String get accountPlayServicesError =>
      'Google Play Services is unavailable or needs an update on this device.';

  @override
  String get accountUnknownError =>
      'Could not complete Google sign-in right now. Please try again.';

  @override
  String get accountSwitchDialogTitle => 'Switch to this Google account?';

  @override
  String get accountSwitchDialogBody =>
      'This Google account already has FasalGuard data. Switch to it? Anything saved only under this phone\'s temporary session will be left behind.';

  @override
  String accountSwitchDialogDataWarning(int count) {
    return 'Your current temporary session has $count saved items (cart, tasks, alerts, orders, or scans).';
  }

  @override
  String get accountSwitchConfirmButton => 'Switch account';

  @override
  String get accountSignOutDialogTitle => 'Sign out?';

  @override
  String get accountSignOutDialogBody =>
      'Your data stays in your Google account. This phone will start a new empty session.';

  @override
  String get accountInfoBackupTitle => 'Why link a Google account?';

  @override
  String get accountInfoBackupPoint1 =>
      'Linking keeps all data already saved in this phone\'s temporary session under your account.';

  @override
  String get accountInfoBackupPoint2 =>
      'On a new phone or after reinstalling FasalGuard, signing in with the same Google account brings your data back.';

  @override
  String get profileAccountCardTitle => 'Account & Cloud Backup';

  @override
  String get profileAccountStatusAnonymous => 'Temporary session (not linked)';

  @override
  String get profileAccountStatusGoogle => 'Google account linked';

  @override
  String debugAccountLine(String type) {
    return 'Account: $type';
  }

  @override
  String get debugAccountAnonymous => 'anonymous';

  @override
  String get debugAccountGoogle => 'Google';

  @override
  String get notificationsChannelSprayName => 'Spray reminders';

  @override
  String get notificationsChannelSprayDesc =>
      'Evening-before and window-opening reminders for planned crop sprays';

  @override
  String get notificationsChannelWeatherName => 'Weather and reschedule alerts';

  @override
  String get notificationsChannelWeatherDesc =>
      'Alerts when rain or unsafe weather moves a planned spray';

  @override
  String get notificationsChannelPriceName => 'Mandi price alerts';

  @override
  String get notificationsChannelPriceDesc =>
      'Alerts when a crop reaches your target mandi price';

  @override
  String get notificationsPermissionTitle => 'Turn on farm alerts?';

  @override
  String get notificationsPermissionBody =>
      'Get timely reminders before planned sprays, alerts if rain moves a spray, and updates when your target mandi price is reached.';

  @override
  String get notificationsPermissionAllow => 'Allow notifications';

  @override
  String get notificationsPermissionNotNow => 'Not now';

  @override
  String get notificationsPermissionOpenSettings =>
      'Open notification settings';

  @override
  String get notificationsPermissionStatusGranted => 'Notifications allowed';

  @override
  String get notificationsPermissionStatusNotAsked =>
      'Notifications not turned on yet';

  @override
  String get notificationsPermissionStatusDenied => 'Notifications are off';

  @override
  String get notificationsPermissionStatusPermanentlyDenied =>
      'Notifications blocked in phone settings';

  @override
  String get notificationsPermissionDeniedHelper =>
      'All spray, weather, and price updates will still appear here in the in-app inbox. Turn notifications on anytime in Settings.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsSettingsTooltip => 'Notification settings';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsClearAll => 'Clear all';

  @override
  String get notificationsClearConfirmTitle => 'Clear notifications?';

  @override
  String get notificationsClearConfirmBody =>
      'Remove all messages from your in-app notification inbox?';

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get notificationsEmptySubtitle =>
      'Spray reminders, weather reschedule alerts, and price updates will appear here.';

  @override
  String get notificationsLoadError => 'Could not load notifications.';

  @override
  String notificationsUnreadCount(int count) {
    return '$count unread';
  }

  @override
  String get notificationsTodayLabel => 'Today';

  @override
  String get notificationsYesterdayLabel => 'Yesterday';

  @override
  String get notificationsSimulatedTag => 'Simulated';

  @override
  String get notificationsSampleTag => 'Sample data';

  @override
  String notificationsReminderEveningTitle(String subject) {
    return 'Tomorrow: spray $subject';
  }

  @override
  String notificationsReminderEveningBody(String windowLabel) {
    return 'Planned for $windowLabel. Open FasalGuard to check forecast and steps.';
  }

  @override
  String notificationsReminderTodayTitle(String time) {
    return 'Spray window opens at $time today';
  }

  @override
  String notificationsReminderTodayBody(String subject) {
    return 'Planned for $subject. Check FasalGuard before mixing.';
  }

  @override
  String get notificationsWindowMorning => 'morning';

  @override
  String get notificationsWindowEvening => 'evening';

  @override
  String get notificationsRescheduleSimTitle => 'Simulated rain: spray moved';

  @override
  String get notificationsRescheduleRealTitle => 'Weather moved your spray';

  @override
  String notificationsRescheduleSingleBody(
    String crop,
    String oldDate,
    String newDate,
    String reason,
  ) {
    return '$crop spray moved from $oldDate to $newDate ($reason).';
  }

  @override
  String notificationsRescheduleBatchSimTitle(int count) {
    return 'Simulated rain: $count sprays moved';
  }

  @override
  String notificationsRescheduleBatchRealTitle(int count) {
    return '$count sprays rescheduled';
  }

  @override
  String notificationsRescheduleBatchEntry(
    String crop,
    String oldDate,
    String newDate,
  ) {
    return '$crop: $oldDate → $newDate';
  }

  @override
  String get notificationsAttentionSimTitle =>
      'Simulated rain: spray needs attention';

  @override
  String get notificationsAttentionRealTitle => 'Spray needs your attention';

  @override
  String notificationsAttentionSingleBody(
    String crop,
    String oldDate,
    String reason,
  ) {
    return '$crop spray on $oldDate needs your attention ($reason).';
  }

  @override
  String notificationsAttentionBatchBody(int count, String reason) {
    return '$count planned sprays need your attention ($reason).';
  }

  @override
  String notificationsPriceTitle(String crop) {
    return '$crop price target reached';
  }

  @override
  String notificationsPriceSimTitle(String crop) {
    return 'Simulated price alert: $crop';
  }

  @override
  String notificationsPriceBody(
    String crop,
    String city,
    String price,
    String source,
    String date,
  ) {
    return '$crop in $city reached $price ($source, $date)';
  }

  @override
  String get notificationsPriceSourceSample => 'sample data';

  @override
  String get notificationsPriceSourceSimulated => 'Simulated';

  @override
  String get notificationsSettingsTitle => 'Notification settings';

  @override
  String get notificationsMasterToggle => 'All notifications';

  @override
  String get notificationsMasterSubtitle =>
      'Turn off to pause all reminders and alerts on this phone';

  @override
  String get notificationsCategoriesHeading => 'Notification types';

  @override
  String get notificationsSprayTimingHeading => 'Spray reminder timing';

  @override
  String get notificationsTimingOff => 'Off';

  @override
  String get notificationsTimingMorningOnly => 'Morning only (30 min before)';

  @override
  String get notificationsTimingEveningAndMorning => 'Evening before + morning';

  @override
  String get notificationsSendTestButton => 'Send a test notification';

  @override
  String get notificationsTestTitle => 'Test notification';

  @override
  String get notificationsTestBody =>
      'This is a sample FasalGuard notification to confirm sound and alerts work on your phone.';

  @override
  String get notificationsTestSentSnack => 'Test notification sent';

  @override
  String get notificationsBatteryTitle =>
      'Reliable background alerts (Oppo / Realme)';

  @override
  String get notificationsBatteryBody =>
      'Some phones pause scheduled alerts when battery saver is strict. Allow auto-launch and unrestricted battery for FasalGuard in App settings.';

  @override
  String get notificationsOpenAppSettings => 'Open app settings';

  @override
  String get profileNotificationsTitle => 'Notifications & alerts';

  @override
  String get profileNotificationsSubtitle =>
      'View inbox, channels, and reminder timing';

  @override
  String get profileDefaultFarmerName => 'Farmer';

  @override
  String get profileEmptyTitle => 'No farm profile yet';

  @override
  String get profileEmptySubtitle =>
      'Add your city, land size, and crops to get local weather, mandi, and spray advice.';

  @override
  String get profileAddProfileCta => 'Set up farm profile';

  @override
  String get profileEditProfileCta => 'Edit farm details';

  @override
  String get profileFarmSectionTitle => 'Farm profile';

  @override
  String get profileEditSheetTitle => 'Edit farm profile';

  @override
  String get profileSaveChangesCta => 'Save changes';

  @override
  String get profileSavedSnack => 'Farm profile updated';

  @override
  String get profileSaveError =>
      'Could not save farm profile right now. Please try again.';

  @override
  String get profileCropsRequiredError => 'Select at least one crop';

  @override
  String get profileCityRequiredError => 'Select a city';

  @override
  String profileAcresValue(String acres) {
    return '$acres acres';
  }

  @override
  String get profileQuickLinksTitle => 'Account & preferences';

  @override
  String get profileVoiceSettingsTitle => 'Voice assistant settings';

  @override
  String get profileVoiceSettingsSubtitle =>
      'Silence pause, auto-speak, speed, and voice quality';

  @override
  String get profileLanguageTitle => 'App language';

  @override
  String get profileAboutDataTitle => 'About this app\'s data';

  @override
  String get profileAboutDataSubtitle =>
      'See what is live, cached, sample, or simulated';

  @override
  String profileVersionFooter(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get profilePlanSectionTitle => 'Plan & subscription';

  @override
  String get profilePlanFreeTitle => 'Free';

  @override
  String get profilePlanProTitle => 'Pro';

  @override
  String get profilePlanProDemoLabel => 'Pro (demo, no payment)';

  @override
  String get profilePlanActiveChip => 'Active';

  @override
  String profilePlanFreeRule(int limit) {
    return '$limit Crop Doctor scans per month';
  }

  @override
  String get profilePlanProRule => 'Unlimited Crop Doctor scans';

  @override
  String profilePlanProPricePlanned(int price) {
    return 'Rs $price per month (planned)';
  }

  @override
  String profilePlanUsageLine(int used, int limit) {
    return '$used of $limit scans used';
  }

  @override
  String profilePlanDemoUsageLine(int used) {
    return '$used scans used this month';
  }

  @override
  String get profilePlanUpgradeCta => 'Upgrade to Pro / Try Free';

  @override
  String get profilePlanManageCta => 'Manage plan';

  @override
  String get profilePlanDemoSheetTitle => 'FasalGuard Pro';

  @override
  String get profilePlanDemoSheetNotice =>
      'Or enable local Pro trial on this phone without payment (Cloud Pro unlocks only after WhatsApp verification).';

  @override
  String get profilePlanDemoTurnOn => 'Turn on Pro (demo)';

  @override
  String get profilePlanDemoTurnOff => 'Turn off demo Pro';

  @override
  String get profilePlanCloudProActiveNote =>
      'Your account has an active Cloud Pro plan. No changes are needed here.';

  @override
  String get cropDoctorDemoProUnlimited =>
      'Pro (demo, no payment): Unlimited scans';

  @override
  String get aboutDataTitle => 'About this app\'s data';

  @override
  String get aboutDataIntro =>
      'FasalGuard keeps live data separate from sample and simulated items so you always know what is real.';

  @override
  String get aboutDataWeatherTitle => 'Weather forecast';

  @override
  String get aboutDataWeatherDesc =>
      'Live 7-day forecast fetched from Open-Meteo using your city coordinates. No personal info is sent.';

  @override
  String aboutDataWeatherLive(String time) {
    return 'Live from Open-Meteo • Updated $time';
  }

  @override
  String aboutDataWeatherCached(String time) {
    return 'Offline copy from Open-Meteo • Last updated $time';
  }

  @override
  String get aboutDataWeatherLoading => 'Checking live Open-Meteo forecast...';

  @override
  String get aboutDataWeatherUnavailable =>
      'Weather unavailable right now (no recent offline copy within 6 hours).';

  @override
  String get aboutDataMandiTitle => 'Mandi rates & Sell advisor';

  @override
  String get aboutDataMandiDesc =>
      'Prices are entered by an admin or imported with a named source and date. Older background history may include sample data.';

  @override
  String aboutDataMandiRecorded(
    String crop,
    String city,
    String price,
    String date,
    String source,
  ) {
    return 'Latest ($crop, $city): $price on $date • Source: $source';
  }

  @override
  String get aboutDataMandiSampleHistoryNote =>
      'Current chart history includes sample archive points.';

  @override
  String aboutDataMandiNoPrice(String crop, String city) {
    return 'No price recorded for $crop in $city.';
  }

  @override
  String get aboutDataMandiLoading => 'Checking latest mandi records...';

  @override
  String get aboutDataSourceSample => 'Sample data';

  @override
  String get aboutDataCatalogTitle => 'Crop & treatment catalogue';

  @override
  String get aboutDataCatalogDesc =>
      'Products, diseases, and treatments load from Cloud Firestore, an offline copy, or the bundled sample catalogue.';

  @override
  String aboutDataCatalogVerifiedCount(int verified, int total) {
    return 'Expert-verified treatments: $verified of $total';
  }

  @override
  String get aboutDataCatalogUnverifiedNote =>
      'Dosages not marked expert-verified must be confirmed with an agri expert before use.';

  @override
  String get aboutDataStoreTitle => 'Agri-store & orders';

  @override
  String get aboutDataStoreDesc =>
      'Orders are simulated Cash-on-Delivery previews. No payment is charged and nothing is delivered.';

  @override
  String get aboutDataAiTitle => 'Voice assistant & Crop Doctor';

  @override
  String get aboutDataAiDesc =>
      'Voice questions and leaf photos go to Google AI for analysis. Audio recordings are temporary and deleted right after the turn.';

  @override
  String get aboutDataAiBetterVoiceOn =>
      'Better (online) Urdu voice is on: reply text is sent to Google to speak it.';

  @override
  String get aboutDataAiBetterVoiceOff =>
      'Phone voice is active: spoken audio runs on your device without sending reply text online.';

  @override
  String get aboutDataAccountTitle => 'Account, login & plan';

  @override
  String get aboutDataAccountDesc =>
      'Sign in with Google during setup or later in Account to back up and sync your cloud profile and saved items, or continue as a guest on this device.';

  @override
  String get aboutDataAccountGoogle => 'Account backup: Google account linked';

  @override
  String get aboutDataAccountAnonymous =>
      'Account backup: Temporary session on this phone only';

  @override
  String aboutDataStatusPlanLine(String planLabel) {
    return 'Current plan: $planLabel';
  }

  @override
  String get adminDemoControlsTitle => 'Demo controls';

  @override
  String get adminDemoControlsSubtitle =>
      'Admin-only simulation tools for testing weather auto-reschedule, price spike alerts, and notifications away from farmer screens.';

  @override
  String get adminDemoRainTitle => 'Simulate rain in forecast';

  @override
  String get adminDemoRainBody =>
      'Applies an in-memory heavy rain overlay to the chosen day and evaluates Spray Scheduler auto-reschedule.';

  @override
  String get adminDemoRainNoForecast =>
      'Live weather forecast is unavailable right now; refresh weather before simulating rain.';

  @override
  String get adminDemoRainClearedSnack => 'Simulated rain cleared.';

  @override
  String get adminDemoPriceTitle => 'Simulate mandi price spike';

  @override
  String get adminDemoPriceBody =>
      'Applies an in-memory simulated price hit for a crop and market and evaluates saved price alerts.';

  @override
  String adminDemoPriceAppliedSnack(String crop, String city) {
    return 'Simulated price spike applied for $crop in $city.';
  }

  @override
  String get adminDemoPriceClearedSnack => 'Simulated price spike cleared.';

  @override
  String get adminDemoNotifTitle => 'Test notification';

  @override
  String get adminDemoNotifBody =>
      'Sends one sample notification to test alert sound and in-app inbox delivery on this device.';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String homeGreetingMorningName(String name) {
    return 'Good morning, $name';
  }

  @override
  String homeGreetingAfternoonName(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String homeGreetingEveningName(String name) {
    return 'Good evening, $name';
  }

  @override
  String get homeTodaysFocusTitle => 'Today\'s focus';

  @override
  String get homeFocusPriceAlertBadge => 'Price alert';

  @override
  String homeFocusPriceTargetSubtitle(String crop, String city) {
    return 'Target reached for $crop in $city. Review Sell-Time Advisor.';
  }

  @override
  String get homeFocusNeedsAttentionBadge => 'Action needed';

  @override
  String homeFocusSprayTodayTitle(String crop) {
    return 'Spray planned today: $crop';
  }

  @override
  String homeFocusSprayTomorrowTitle(String crop) {
    return 'Spray planned tomorrow: $crop';
  }

  @override
  String homeFocusSpraySubtitle(String window) {
    return '$window • Tap to open scheduler';
  }

  @override
  String homeFocusNeedsAttentionTitle(String crop) {
    return 'Spray needs attention: $crop';
  }

  @override
  String get homeFocusNeedsAttentionBody =>
      'Weather or schedule changed. Review a safe spray window.';

  @override
  String get homeFocusWeatherWarningTitle => 'Weather advisory';

  @override
  String get homeFocusWeatherWarningCta => 'View schedule';

  @override
  String get homeFocusAllClearTitle => 'All clear for today';

  @override
  String get homeFocusAllClearBody =>
      'No urgent alerts. Tap Crop Doctor to check a leaf photo.';

  @override
  String get homeFocusAllClearCta => 'Scan crop';

  @override
  String get homeQuickStore => 'Agri-Store';

  @override
  String get homeSeeAllAction => 'See all';

  @override
  String get homeAddCropsTitle => 'Add your crops';

  @override
  String get homeAddCropsSubtitle =>
      'Select wheat, cotton, rice, or other crops for tailored crop health and mandi updates.';

  @override
  String get homeAddCropsCta => 'Choose crops';

  @override
  String homeCropStatusNextSpray(String date) {
    return 'Spray $date';
  }

  @override
  String get homeMandiSnapshotTitle => 'Mandi snapshot';

  @override
  String get homeMandiOpenAdvisor => 'Open advisor';

  @override
  String get homeMandiNoChange => 'No change';

  @override
  String get homeAlertsViewAll => 'View all';

  @override
  String get homeQuickScanSubtitle => 'Leaf photo care';

  @override
  String get homeQuickVoiceSubtitle => 'Ask in Urdu or EN';

  @override
  String get productPackIllustrationCaption =>
      'Pack illustration, not an actual photo.';

  @override
  String get paymentJazzCashTitle => 'JazzCash';

  @override
  String get paymentJazzCashDesc =>
      'Transfer to merchant account & send screenshot on WhatsApp';

  @override
  String get paymentEasyPaisaTitle => 'EasyPaisa';

  @override
  String get paymentEasyPaisaDesc =>
      'Transfer to merchant account & send screenshot on WhatsApp';

  @override
  String get paymentSendToAccountHint => 'Send order total to this account';

  @override
  String get paymentAccountTitleLabel => 'Account Title';

  @override
  String get paymentAccountNumberLabel => 'Account Number';

  @override
  String get paymentCopyNumberButton => 'Copy';

  @override
  String paymentAccountCopied(String number) {
    return 'Account number copied: $number';
  }

  @override
  String paymentWhatsAppInstruction(String whatsapp) {
    return 'After payment, send your screenshot on WhatsApp ($whatsapp) for approval.';
  }

  @override
  String get paymentSendWhatsAppButton => 'Send Screenshot on WhatsApp';

  @override
  String paymentWhatsAppOpenError(String whatsapp) {
    return 'WhatsApp could not open. Send screenshot to $whatsapp.';
  }

  @override
  String cartPlaceOrderWalletCta(String method) {
    return 'Place Order ($method)';
  }

  @override
  String paymentConfirmWalletLine(String amount, String method, String number) {
    return 'Transfer $amount to $method ($number) and send the screenshot on WhatsApp after placing this order.';
  }

  @override
  String get paymentStatusPendingTitle => 'Payment Pending Verification';

  @override
  String get paymentStatusPendingBody =>
      'Send your payment screenshot on WhatsApp. Your order will pack as soon as an admin approves it.';

  @override
  String get paymentStatusApprovedTitle => 'Payment Verified & Approved';

  @override
  String get paymentStatusRejectedTitle => 'Payment Verification Issue';

  @override
  String get paymentStatusRejectedBody =>
      'Please check the admin note below and resend a clear screenshot on WhatsApp.';

  @override
  String get orderAdminNoteLabel => 'Update from Admin';

  @override
  String get orderRefreshStatusTooltip => 'Refresh status';

  @override
  String get adminPaymentsTitle => 'Order Payment Approvals';

  @override
  String get adminPaymentsSubtitle =>
      'Verify JazzCash and EasyPaisa screenshots sent via WhatsApp, add an update note, and approve or advance delivery.';

  @override
  String get adminPaymentsRefreshButton => 'Refresh Orders';

  @override
  String get adminPaymentsEmpty =>
      'No JazzCash or EasyPaisa orders awaiting verification yet.';

  @override
  String get adminPaymentsNoteLabel => 'Update message for farmer (optional)';

  @override
  String get adminPaymentsApprovePackButton => 'Approve & Pack';

  @override
  String get adminPaymentsApproveProButton => 'Approve Pro Plan';

  @override
  String get adminPaymentsProTag => 'Pro Plan Subscription';

  @override
  String get adminPaymentsRejectButton => 'Reject';

  @override
  String get adminPaymentsAdvanceButton => 'Advance Step';

  @override
  String adminPaymentsUpdatedSnack(String orderId) {
    return 'Updated payment status for $orderId.';
  }

  @override
  String get proPaymentSectionTitle => 'Pay via JazzCash or EasyPaisa';

  @override
  String get proPaymentSectionSubtitle =>
      'Choose a wallet to unlock Cloud Pro after sending your screenshot on WhatsApp.';

  @override
  String get proRequestWhatsAppCta =>
      'Request Pro & Send Screenshot on WhatsApp';

  @override
  String get proResendWhatsAppShort => 'Send WhatsApp';

  @override
  String get proPaymentSubmitError =>
      'Could not submit Pro payment request right now. Check your connection and try again.';
}
