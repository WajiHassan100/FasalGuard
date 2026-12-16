/// Route path constants for FasalGuard navigation.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String language = '/language';
  static const String login = '/login';
  static const String farmSetup = '/farm-setup';
  static const String home = '/';
  static const String cropDoctor = '/crop-doctor';
  static const String mandi = '/mandi';
  static const String store = '/store';
  static const String storeProduct = '/store/product/:id';
  static const String cart = '/cart';
  static const String orders = '/orders';
  static const String orderDetail = '/orders/:id';
  static const String profile = '/profile';
  static const String foundation = home;
  static const String debugData = '/debug/data';

  static String storeProductPath(String id) => '/store/product/$id';
  static String orderDetailPath(String id) => '/orders/$id';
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
}
