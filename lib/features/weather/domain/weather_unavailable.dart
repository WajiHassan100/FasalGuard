/// Typed error categories for live weather retrieval and cache validation.
enum WeatherErrorReason {
  offline,
  timeout,
  server,
  parse,
}

/// Explicit error thrown when live weather cannot be fetched and no fresh cache exists.
///
/// Never fabricate fallback weather numbers when this is thrown.
class WeatherUnavailable implements Exception {
  const WeatherUnavailable(this.reason, [this.detail]);

  final WeatherErrorReason reason;
  final String? detail;

  @override
  String toString() {
    if (detail == null || detail!.isEmpty) {
      return 'WeatherUnavailable(${reason.name})';
    }
    return 'WeatherUnavailable(${reason.name}): $detail';
  }
}
