import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../data/shared_preferences_notification_inbox_repository.dart';
import '../domain/notification_inbox_item.dart';
import '../domain/notification_inbox_repository.dart';

final notificationInboxRepositoryProvider =
    Provider<NotificationInboxRepository>((ref) {
      return SharedPreferencesNotificationInboxRepository(
        ref.watch(sharedPreferencesProvider),
      );
    });

/// Per-account in-app notification inbox (max 50 items, local only).
class NotificationInboxNotifier
    extends AsyncNotifier<List<NotificationInboxItem>> {
  String _scopeForCurrentAccount() =>
      SharedPreferencesNotificationInboxRepository.scopeKeyForUid(
        ref.read(currentUidProvider),
      );

  @override
  Future<List<NotificationInboxItem>> build() async {
    final uid = ref.watch(currentUidProvider);
    final repo = ref.watch(notificationInboxRepositoryProvider);
    final scope = SharedPreferencesNotificationInboxRepository.scopeKeyForUid(
      uid,
    );
    return repo.loadInbox(scope);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final scope = _scopeForCurrentAccount();
      return ref.read(notificationInboxRepositoryProvider).loadInbox(scope);
    });
  }

  Future<bool> hasDedupeKey(String key) async {
    final scope = _scopeForCurrentAccount();
    final keys = await ref
        .read(notificationInboxRepositoryProvider)
        .loadDedupeKeys(scope);
    return keys.contains(key);
  }

  Future<void> recordDedupeKey(String key) async {
    final scope = _scopeForCurrentAccount();
    await ref
        .read(notificationInboxRepositoryProvider)
        .recordDedupeKey(scope, key);
  }

  /// Adds [item] to the active account's inbox, skipping duplicates if
  /// [item.dedupeKey] was already recorded. Returns `true` if added.
  Future<bool> addItem(NotificationInboxItem item) async {
    final repo = ref.read(notificationInboxRepositoryProvider);
    final scope = _scopeForCurrentAccount();

    final dedupeKey = item.dedupeKey;
    if (dedupeKey != null && dedupeKey.isNotEmpty) {
      final keys = await repo.loadDedupeKeys(scope);
      if (keys.contains(dedupeKey)) {
        return false;
      }
      await repo.recordDedupeKey(scope, dedupeKey);
    }

    List<NotificationInboxItem> current;
    final existing = state.asData?.value;
    if (existing != null) {
      current = existing;
    } else {
      try {
        current = await repo.loadInbox(scope);
      } catch (_) {
        current = const [];
      }
    }

    if (dedupeKey != null &&
        current.any((existingItem) => existingItem.dedupeKey == dedupeKey)) {
      return false;
    }

    final merged = List<NotificationInboxItem>.of([item, ...current])
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final bounded = List<NotificationInboxItem>.unmodifiable(
      merged.take(NotificationInboxRepository.maxInboxItems),
    );
    await repo.saveInbox(scope, bounded);
    if (ref.mounted && scope == _scopeForCurrentAccount()) {
      state = AsyncData(bounded);
    }
    return true;
  }

  Future<void> markRead(String id) async {
    final current = state.asData?.value;
    if (current == null) return;
    var changed = false;
    final next = current
        .map((item) {
          if (item.id == id && !item.isRead) {
            changed = true;
            return item.copyWith(isRead: true);
          }
          return item;
        })
        .toList(growable: false);
    if (!changed) return;

    final unmodifiable = List<NotificationInboxItem>.unmodifiable(next);
    state = AsyncData(unmodifiable);
    await ref
        .read(notificationInboxRepositoryProvider)
        .saveInbox(_scopeForCurrentAccount(), unmodifiable);
  }

  Future<void> markAllRead() async {
    final current = state.asData?.value;
    if (current == null || current.every((item) => item.isRead)) return;
    final next = List<NotificationInboxItem>.unmodifiable(
      current.map((item) => item.copyWith(isRead: true)),
    );
    state = AsyncData(next);
    await ref
        .read(notificationInboxRepositoryProvider)
        .saveInbox(_scopeForCurrentAccount(), next);
  }

  Future<void> clearAll() async {
    final scope = _scopeForCurrentAccount();
    await ref.read(notificationInboxRepositoryProvider).clearInbox(scope);
    if (ref.mounted) {
      state = const AsyncData(<NotificationInboxItem>[]);
    }
  }

  /// Clears stored inbox and dedupe history for [uid] (e.g. on sign-out).
  Future<void> clearForUid(String? uid) async {
    final repo = ref.read(notificationInboxRepositoryProvider);
    final scope = SharedPreferencesNotificationInboxRepository.scopeKeyForUid(
      uid,
    );
    await repo.clearInbox(scope);
    await repo.clearDedupeKeys(scope);
    if (ref.mounted && scope == _scopeForCurrentAccount()) {
      state = const AsyncData(<NotificationInboxItem>[]);
    }
  }
}

final notificationInboxProvider =
    AsyncNotifierProvider<
      NotificationInboxNotifier,
      List<NotificationInboxItem>
    >(NotificationInboxNotifier.new);

/// Count of unread items in the active account's notification inbox.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationInboxProvider).asData?.value ?? const [];
  var count = 0;
  for (final item in items) {
    if (!item.isRead) count += 1;
  }
  return count;
});
