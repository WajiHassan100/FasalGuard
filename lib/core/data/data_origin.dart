import 'package:flutter/foundation.dart';

/// Origin classification for catalogue and market datasets displayed in the UI.
enum DataOriginType { live, cached, bundledFallback }

/// Truthful metadata describing where a dataset came from and when it was fetched.
@immutable
class DataOrigin {
  const DataOrigin({
    required this.type,
    this.updatedAt,
  });

  const DataOrigin.bundled()
      : type = DataOriginType.bundledFallback,
        updatedAt = null;

  final DataOriginType type;
  final DateTime? updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataOrigin &&
          other.type == type &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(type, updatedAt);
}
