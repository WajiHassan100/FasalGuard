import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_unavailable.dart';
import '../domain/notification_inbox_item.dart';
import '../domain/notification_inbox_repository.dart';

/// SharedPreferences-backed storage for per-account notification inbox items
/// (capped at 50) and de-duplication keys (capped at 200).
class SharedPreferencesNotificationInboxRepository
    implements NotificationInboxRepository {
  SharedPreferencesNotificationInboxRepository(this.preferences);

  final SharedPreferences? preferences;

  static String scopeKeyForUid(String? uid) {
    final trimmed = uid?.trim() ?? '';
    return trimmed.isEmpty ? 'guest_local' : trimmed;
  }

  static String _inboxStorageKey(String accountScopeKey) =>
      '${AppStorageKeys.notificationInboxPrefix}$accountScopeKey';

  static String _dedupeStorageKey(String accountScopeKey) =>
      '${AppStorageKeys.notificationDedupePrefix}$accountScopeKey';

  /// Reloads SharedPreferences from disk so background isolates & foreground
  /// share up-to-date de-duplication and inbox records.
  Future<void> reloadPreferences() async {
    await preferences?.reload();
  }

  @override
  Future<List<NotificationInboxItem>> loadInbox(String accountScopeKey) async {
    final prefs = preferences;
    if (prefs == null) return const [];
    final raw = prefs.getString(_inboxStorageKey(accountScopeKey));
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const DataUnavailable(
          'Notification inbox payload must be a JSON list',
          entity: 'notification_inbox',
        );
      }
      final items = <NotificationInboxItem>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          try {
            items.add(NotificationInboxItem.fromJson(entry));
          } on DataUnavailable {
            // Skip single malformed record cleanly while preserving others.
          }
        }
      }
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return List<NotificationInboxItem>.unmodifiable(
        items.take(NotificationInboxRepository.maxInboxItems),
      );
    } on FormatException catch (e) {
      throw DataUnavailable(
        'Corrupted notification inbox JSON: ${e.message}',
        entity: 'notification_inbox',
      );
    }
  }

  @override
  Future<void> saveInbox(
    String accountScopeKey,
    List<NotificationInboxItem> items,
  ) async {
    final prefs = preferences;
    if (prefs == null) return;
    final sorted = List<NotificationInboxItem>.of(items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final capped = sorted
        .take(NotificationInboxRepository.maxInboxItems)
        .map((item) => item.toJson())
        .toList(growable: false);
    await prefs.setString(_inboxStorageKey(accountScopeKey), jsonEncode(capped));
  }

  @override
  Future<void> clearInbox(String accountScopeKey) async {
    await preferences?.remove(_inboxStorageKey(accountScopeKey));
  }

  @override
  Future<List<String>> loadDedupeKeys(String accountScopeKey) async {
    final prefs = preferences;
    if (prefs == null) return const [];
    final raw = prefs.getString(_dedupeStorageKey(accountScopeKey));
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return List<String>.unmodifiable(
        decoded.whereType<String>().where((s) => s.isNotEmpty),
      );
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> recordDedupeKey(String accountScopeKey, String key) async {
    final prefs = preferences;
    if (prefs == null || key.isEmpty) return;
    final current = List<String>.from(await loadDedupeKeys(accountScopeKey));
    current.remove(key);
    current.add(key);
    final trimStart = current.length > NotificationInboxRepository.maxDedupeKeys
        ? current.length - NotificationInboxRepository.maxDedupeKeys
        : 0;
    final bounded = current.sublist(trimStart);
    await prefs.setString(
      _dedupeStorageKey(accountScopeKey),
      jsonEncode(bounded),
    );
  }

  @override
  Future<void> clearDedupeKeys(String accountScopeKey) async {
    await preferences?.remove(_dedupeStorageKey(accountScopeKey));
  }
}
