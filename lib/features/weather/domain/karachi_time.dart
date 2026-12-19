import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'weather_unavailable.dart';

/// Time helpers anchored to Asia/Karachi (UTC+5, no DST).
///
/// Open-Meteo returns local date/time strings without offsets when
/// `timezone=Asia/Karachi` is requested, so parsing must not rely on the
/// device's system timezone.
abstract final class KarachiTime {
  static const Duration karachiOffset = Duration(hours: 5);
  static const String ianaTimeZone = 'Asia/Karachi';

  static bool _tzInitialized = false;
  static tz.Location? _karachiLocation;

  /// Initializes the timezone database once and returns `Asia/Karachi`.
  static tz.Location karachiTzLocation() {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    return _karachiLocation ??= tz.getLocation(ianaTimeZone);
  }

  /// Converts [instant] to a [tz.TZDateTime] anchored to `Asia/Karachi`.
  static tz.TZDateTime toTzDateTime(DateTime instant) =>
      tz.TZDateTime.from(instant.toUtc(), karachiTzLocation());

  /// Constructs a [tz.TZDateTime] in `Asia/Karachi` wall-clock components.
  static tz.TZDateTime tzWallDateTime(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
    int second = 0,
  ]) => tz.TZDateTime(karachiTzLocation(), year, month, day, hour, minute, second);

  /// Parses an Open-Meteo `YYYY-MM-DD` or `YYYY-MM-DDTHH:MM` string as Asia/Karachi.
  static DateTime parseOpenMeteoLocal(String raw) {
    final trimmed = raw.trim();
    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2})(?::(\d{2}))?)?$',
    ).firstMatch(trimmed);
    if (match == null) {
      throw WeatherUnavailable(
        WeatherErrorReason.parse,
        'Invalid Asia/Karachi time string: $raw',
      );
    }

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = match.group(4) != null ? int.parse(match.group(4)!) : 0;
    final minute = match.group(5) != null ? int.parse(match.group(5)!) : 0;
    final second = match.group(6) != null ? int.parse(match.group(6)!) : 0;

    return DateTime.utc(year, month, day, hour, minute, second)
        .subtract(karachiOffset);
  }

  /// Returns a UTC [DateTime] whose fields represent Asia/Karachi wall-clock time.
  static DateTime wallClock(DateTime instant) =>
      instant.toUtc().add(karachiOffset);

  /// Returns a UTC [DateTime] representing the Asia/Karachi calendar day key.
  static DateTime karachiDay(DateTime instant) {
    final wall = wallClock(instant);
    return DateTime.utc(wall.year, wall.month, wall.day);
  }

  /// Formats an instant in 12-hour Karachi clock time (e.g. `2:35 PM`).
  static String formatWallClock12h(DateTime instant) {
    final wall = wallClock(instant);
    final hour12 = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
    final minute = wall.minute.toString().padLeft(2, '0');
    final suffix = wall.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $suffix';
  }
}
