import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';

/// Category of an in-app notification center entry.
enum NotificationInboxType {
  sprayReminder,
  weatherAlert,
  priceAlert,
  test;

  static NotificationInboxType fromName(String raw) {
    return switch (raw) {
      'sprayReminder' => NotificationInboxType.sprayReminder,
      'weatherAlert' => NotificationInboxType.weatherAlert,
      'priceAlert' => NotificationInboxType.priceAlert,
      'test' => NotificationInboxType.test,
      _ => throw DataUnavailable(
        'Unknown NotificationInboxType: $raw',
        entity: 'notification_inbox',
      ),
    };
  }
}

/// Persistent notification entry displayed inside `/notifications`.
@immutable
class NotificationInboxItem {
  const NotificationInboxItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.payload,
    required this.createdAt,
    this.dedupeKey,
    this.isRead = false,
    this.isSimulated = false,
    this.isSampleData = false,
  });

  factory NotificationInboxItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final typeRaw = json['type'];
    final title = json['title'];
    final body = json['body'];
    final payload = json['payload'];
    final createdAtRaw = json['createdAt'];

    if (id is! String ||
        id.isEmpty ||
        typeRaw is! String ||
        title is! String ||
        body is! String ||
        payload is! String ||
        createdAtRaw is! String) {
      throw const DataUnavailable(
        'Malformed notification inbox item',
        entity: 'notification_inbox',
      );
    }

    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw DataUnavailable(
        'Invalid notification createdAt timestamp',
        entity: 'notification_inbox',
        id: id,
      );
    }

    final dedupeRaw = json['dedupeKey'];
    return NotificationInboxItem(
      id: id,
      dedupeKey: dedupeRaw is String && dedupeRaw.isNotEmpty ? dedupeRaw : null,
      type: NotificationInboxType.fromName(typeRaw),
      title: title,
      body: body,
      payload: payload,
      createdAt: createdAt.toUtc(),
      isRead: json['isRead'] == true,
      isSimulated: json['isSimulated'] == true,
      isSampleData: json['isSampleData'] == true,
    );
  }

  final String id;
  final String? dedupeKey;
  final NotificationInboxType type;
  final String title;
  final String body;
  final String payload;
  final DateTime createdAt;
  final bool isRead;
  final bool isSimulated;
  final bool isSampleData;

  NotificationInboxItem copyWith({
    bool? isRead,
  }) {
    return NotificationInboxItem(
      id: id,
      dedupeKey: dedupeKey,
      type: type,
      title: title,
      body: body,
      payload: payload,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      isSimulated: isSimulated,
      isSampleData: isSampleData,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        if (dedupeKey != null) 'dedupeKey': dedupeKey,
        'type': type.name,
        'title': title,
        'body': body,
        'payload': payload,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'isRead': isRead,
        'isSimulated': isSimulated,
        'isSampleData': isSampleData,
      };
}
