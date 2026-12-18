import '../../features/crop_doctor/domain/diagnosis_rules.dart';

/// Central Firestore collection/document paths, schema version, and rule limits.
abstract final class FirestorePaths {
  FirestorePaths._();

  static const int schemaVersion = 1;

  /// Must stay in sync with `firestore.rules` free monthly scan quota check.
  static const int freeMonthlyScanLimit = DiagnosisRules.freeMonthlyScanLimit;

  /// Upper bound on documents permitted per Firestore WriteBatch.
  static const int maxBatchWrites = 500;

  static const String usersCollection = 'users';
  static const String sprayTasksSubcollection = 'sprayTasks';
  static const String rescheduleEventsSubcollection = 'rescheduleEvents';
  static const String priceAlertsSubcollection = 'priceAlerts';
  static const String cartItemsSubcollection = 'cartItems';
  static const String ordersSubcollection = 'orders';
  static const String scansSubcollection = 'scans';
  static const String metaSubcollection = 'meta';
  static const String scanQuotaDocId = 'scanQuota';

  static String userDoc(String uid) => '$usersCollection/$uid';

  static String sprayTasks(String uid) =>
      '${userDoc(uid)}/$sprayTasksSubcollection';

  static String sprayTaskDoc(String uid, String taskId) =>
      '${sprayTasks(uid)}/$taskId';

  static String rescheduleEvents(String uid) =>
      '${userDoc(uid)}/$rescheduleEventsSubcollection';

  static String rescheduleEventDoc(String uid, String eventId) =>
      '${rescheduleEvents(uid)}/$eventId';

  static String priceAlerts(String uid) =>
      '${userDoc(uid)}/$priceAlertsSubcollection';

  static String priceAlertDoc(String uid, String alertId) =>
      '${priceAlerts(uid)}/$alertId';

  static String cartItems(String uid) =>
      '${userDoc(uid)}/$cartItemsSubcollection';

  static String cartItemDoc(String uid, String productId) =>
      '${cartItems(uid)}/$productId';

  static String orders(String uid) => '${userDoc(uid)}/$ordersSubcollection';

  static String orderDoc(String uid, String orderId) => '${orders(uid)}/$orderId';

  static String scans(String uid) => '${userDoc(uid)}/$scansSubcollection';

  static String scanDoc(String uid, String scanId) => '${scans(uid)}/$scanId';

  static String scanQuotaDoc(String uid) =>
      '${userDoc(uid)}/$metaSubcollection/$scanQuotaDocId';
}
