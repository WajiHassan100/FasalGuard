import 'notification_inbox_item.dart';

/// Device-local storage contract for the per-account notification inbox and
/// notification de-duplication keys.
abstract interface class NotificationInboxRepository {
  static const int maxInboxItems = 50;
  static const int maxDedupeKeys = 200;

  Future<List<NotificationInboxItem>> loadInbox(String accountScopeKey);

  Future<void> saveInbox(
    String accountScopeKey,
    List<NotificationInboxItem> items,
  );

  Future<void> clearInbox(String accountScopeKey);

  Future<List<String>> loadDedupeKeys(String accountScopeKey);

  Future<void> recordDedupeKey(String accountScopeKey, String key);

  Future<void> clearDedupeKeys(String accountScopeKey);
}
