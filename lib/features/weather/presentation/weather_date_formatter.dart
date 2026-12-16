import 'package:intl/intl.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../domain/karachi_time.dart';
import '../domain/weather_condition.dart';

/// Formats Asia/Karachi dates and WMO weather labels across `en`, `ur`, and `ur_Latn`.
abstract final class WeatherDateFormatter {
  static const List<String> _romanMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatHeaderDate(
    DateTime instant,
    AppLanguage language,
    AppLocalizations l10n,
  ) {
    final wall = KarachiTime.wallClock(instant);
    switch (language) {
      case AppLanguage.english:
        return DateFormat('EEEE, d MMM', 'en').format(wall);
      case AppLanguage.urdu:
        try {
          return DateFormat('EEEE، d MMMM', 'ur').format(wall);
        } catch (_) {
          return '${fullDayName(instant, AppLanguage.urdu, l10n)}، ${wall.day}/${wall.month}';
        }
      case AppLanguage.romanUrdu:
        final dayName = fullDayName(instant, AppLanguage.romanUrdu, l10n);
        final month = _romanMonths[wall.month - 1];
        return '$dayName, ${wall.day} $month';
    }
  }

  static String shortDayName(
    DateTime instant,
    AppLanguage language,
    AppLocalizations l10n, {
    bool isToday = false,
  }) {
    if (isToday) return l10n.todayLabel;
    final wall = KarachiTime.wallClock(instant);

    switch (language) {
      case AppLanguage.english:
        return DateFormat('EEE', 'en').format(wall);
      case AppLanguage.urdu:
        try {
          return DateFormat('EEE', 'ur').format(wall);
        } catch (_) {
          return _arbShortDay(wall.weekday, l10n);
        }
      case AppLanguage.romanUrdu:
        return _arbShortDay(wall.weekday, l10n);
    }
  }

  static String fullDayName(
    DateTime instant,
    AppLanguage language,
    AppLocalizations l10n,
  ) {
    final wall = KarachiTime.wallClock(instant);
    switch (language) {
      case AppLanguage.english:
        return DateFormat('EEEE', 'en').format(wall);
      case AppLanguage.urdu:
        try {
          return DateFormat('EEEE', 'ur').format(wall);
        } catch (_) {
          return _arbFullDay(wall.weekday, l10n);
        }
      case AppLanguage.romanUrdu:
        return _arbFullDay(wall.weekday, l10n);
    }
  }

  static String _arbShortDay(int weekday, AppLocalizations l10n) {
    return switch (weekday) {
      DateTime.monday => l10n.weekdayMonShort,
      DateTime.tuesday => l10n.weekdayTueShort,
      DateTime.wednesday => l10n.weekdayWedShort,
      DateTime.thursday => l10n.weekdayThuShort,
      DateTime.friday => l10n.weekdayFriShort,
      DateTime.saturday => l10n.weekdaySatShort,
      _ => l10n.weekdaySunShort,
    };
  }

  static String _arbFullDay(int weekday, AppLocalizations l10n) {
    return switch (weekday) {
      DateTime.monday => l10n.weekdayMonFull,
      DateTime.tuesday => l10n.weekdayTueFull,
      DateTime.wednesday => l10n.weekdayWedFull,
      DateTime.thursday => l10n.weekdayThuFull,
      DateTime.friday => l10n.weekdayFriFull,
      DateTime.saturday => l10n.weekdaySatFull,
      _ => l10n.weekdaySunFull,
    };
  }

  static String conditionLabel(
    WeatherCategory category,
    AppLocalizations l10n,
  ) {
    return switch (category) {
      WeatherCategory.clear => l10n.weatherClear,
      WeatherCategory.partlyCloudy => l10n.weatherPartlyCloudy,
      WeatherCategory.cloudy => l10n.weatherCloudy,
      WeatherCategory.fog => l10n.weatherFog,
      WeatherCategory.drizzle => l10n.weatherDrizzle,
      WeatherCategory.rain => l10n.weatherRain,
      WeatherCategory.heavyRain => l10n.weatherHeavyRain,
      WeatherCategory.thunderstorm => l10n.weatherThunderstorm,
      WeatherCategory.snow => l10n.weatherSnow,
      WeatherCategory.unknown => l10n.weatherUnknown,
    };
  }
}
