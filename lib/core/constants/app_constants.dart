/// Route path constants for FasalGuard navigation.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String language = '/language';
  static const String login = '/login';
  static const String farmSetup = '/farm-setup';
  static const String home = '/';
  static const String foundation = home;
  static const String debugData = '/debug/data';
}

/// Persistent local storage keys used across the application.
abstract final class AppStorageKeys {
  static const String preferredLocale = 'preferred_locale';
  static const String languageChosen = 'language_chosen';
  static const String authSession = 'auth_session';
  static const String farmProfile = 'farm_profile';
}
