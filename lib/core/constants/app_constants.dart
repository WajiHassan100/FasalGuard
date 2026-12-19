/// Route path constants for FasalGuard navigation.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String language = '/language';
  static const String login = '/login';
  static const String farmSetup = '/farm-setup';
  static const String home = '/';
  static const String cropDoctor = '/crop-doctor';
  static const String cropDoctorResult = '/crop-doctor/result/:scanId';
  static const String mandi = '/mandi';
  static const String mandiAdvisor = '/mandi/advisor';
  static const String scheduler = '/scheduler';
  static const String store = '/store';
  static const String storeProduct = '/store/product/:id';
  static const String cart = '/cart';
  static const String orders = '/orders';
  static const String orderDetail = '/orders/:id';
  static const String profile = '/profile';
  static const String account = '/account';
  static const String voice = '/voice';
  static const String notifications = '/notifications';
  static const String aboutData = '/about-data';
  static const String foundation = home;
  static const String debugData = '/debug/data';
  static const String debugAgent = '/debug/agent';
  static const String debugTts = '/debug/tts';
  static const String admin = '/admin';

  static String storeProductPath(String id) => '/store/product/$id';
  static String orderDetailPath(String id) => '/orders/$id';
  static String cropDoctorResultPath(String scanId) => '/crop-doctor/result/$scanId';
  static String mandiAdvisorPath({String? cropId, String? cityId}) {
    final params = <String, String>{};
    if (cropId != null && cropId.isNotEmpty) params['cropId'] = cropId;
    if (cityId != null && cityId.isNotEmpty) params['cityId'] = cityId;
    if (params.isEmpty) return mandiAdvisor;
    return Uri(path: mandiAdvisor, queryParameters: params).toString();
  }

  static String schedulerPath({String? taskId}) {
    if (taskId == null || taskId.isEmpty) return scheduler;
    return Uri(
      path: scheduler,
      queryParameters: {'taskId': taskId},
    ).toString();
  }
}

/// Persistent local storage keys used across the application.
abstract final class AppStorageKeys {
  static const String preferredLocale = 'preferred_locale';
  static const String languageChosen = 'language_chosen';
  static const String authSession = 'auth_session';
  static const String farmProfile = 'farm_profile';
  static const String cartItems = 'cart_items';
  static const String lastDeliveryAddress = 'last_delivery_address';
  static const String demoOrders = 'demo_orders';
  static const String priceAlerts = 'mandi_price_alerts';
  static const String sprayTasks = 'spray_tasks';
  static const String sprayRescheduleLog = 'spray_reschedule_log';
  static const String scanRecords = 'crop_doctor_scans';
  static const String scanMonthlyQuota = 'crop_doctor_monthly_quota';
  static const String aiPhotoConsentAccepted = 'crop_doctor_ai_consent';
  static const String migratedToCloudV1Prefix = 'migrated_to_cloud_v1_';
  static const String legacyLocalMigrationDisabled =
      'legacy_local_migration_disabled';
  static const String accountLinkBannerDismissedAt =
      'account_link_banner_dismissed_at';
  static const String catalogProductsFetchAt = 'catalog_products_fetch_at';
  static const String catalogDiseasesFetchAt = 'catalog_diseases_fetch_at';
  static const String catalogTreatmentsFetchAt = 'catalog_treatments_fetch_at';
  static const String mandiLastLiveFetchAt = 'mandi_last_live_fetch_at';
  static const String notificationPermissionAsked =
      'notification_permission_asked';
  static const String notificationRationalePrompted =
      'notification_rationale_prompted';
  static const String notificationSettings = 'notification_settings_v1';
  static const String notificationInboxPrefix = 'notification_inbox_v1_';
  static const String notificationDedupePrefix = 'notification_dedupe_v1_';
  static const String scheduledRemindersPrefix = 'scheduled_reminders_v1_';
  static const String demoProPrefix = 'demo_pro_enabled_v1_';
  static const String scanDemoProQuotaPrefix = 'scan_demo_pro_quota_v1_';
}
