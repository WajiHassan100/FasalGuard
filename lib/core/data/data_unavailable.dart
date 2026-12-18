/// Explicit typed error thrown when required data is missing, invalid, or unavailable.
///
/// Never substitute invented fallback numbers or text when this is thrown.
class DataUnavailable implements Exception {
  const DataUnavailable(
    this.reason, {
    this.entity,
    this.id,
  });

  static const String noPriceRecordedReason = 'noPriceRecorded';

  final String reason;
  final String? entity;
  final String? id;

  bool get isNoPriceRecorded => reason == noPriceRecordedReason;

  @override
  String toString() {
    final target = [
      if (entity != null) entity,
      if (id != null) id,
    ].join(':');
    if (target.isEmpty) {
      return 'DataUnavailable: $reason';
    }
    return 'DataUnavailable($target): $reason';
  }
}
