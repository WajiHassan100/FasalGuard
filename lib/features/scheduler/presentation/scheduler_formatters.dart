import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/domain/spray_advisor.dart';
import '../../weather/presentation/weather_date_formatter.dart';
import '../domain/dosage_planner.dart';
import '../domain/spray_task.dart';

/// Shared localized formatting helpers for Spray Scheduler UI and Home alerts.
abstract final class SchedulerFormatters {
  SchedulerFormatters._();

  static const List<String> _enMonths = [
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

  static String windowLabel(AppLocalizations l10n, SprayWindowSlot slot) {
    return switch (slot) {
      SprayWindowSlot.morning => l10n.schedulerWindowMorning,
      SprayWindowSlot.evening => l10n.schedulerWindowEvening,
    };
  }

  static String windowFromSprayWindow(
    AppLocalizations l10n,
    SprayWindow? window,
  ) {
    return windowLabel(l10n, SprayWindowSlot.fromSprayWindow(window));
  }

  static String shortDateWithWeekday(
    DateTime instant,
    AppLanguage lang,
    AppLocalizations l10n,
  ) {
    final wall = KarachiTime.wallClock(instant);
    final weekday = WeatherDateFormatter.shortDayName(instant, lang, l10n);
    if (lang == AppLanguage.urdu) {
      return '$weekday ${wall.day}/${wall.month}';
    }
    final month = _enMonths[wall.month - 1];
    return '$weekday ${wall.day} $month';
  }

  static String dayAndMonth(
    DateTime instant,
    AppLanguage lang,
  ) {
    final wall = KarachiTime.wallClock(instant);
    if (lang == AppLanguage.urdu) {
      return '${wall.day}/${wall.month}';
    }
    return '${wall.day} ${_enMonths[wall.month - 1]}';
  }

  static String sprayReasonList(
    AppLocalizations l10n,
    List<SprayReason> reasons,
  ) {
    return reasons
        .map(
          (r) => switch (r) {
            SprayReason.rainExpected => l10n.sprayReasonRain,
            SprayReason.tooWindy => l10n.sprayReasonWind,
            SprayReason.tooHot => l10n.sprayReasonHeat,
            SprayReason.noDataAvailable => l10n.sprayReasonNoData,
          },
        )
        .join(', ');
  }

  static String rescheduleReasonLabel(
    AppLocalizations l10n,
    RescheduleReason reason,
  ) {
    return switch (reason) {
      RescheduleReason.rain => l10n.schedulerRescheduleReasonRain,
      RescheduleReason.wind => l10n.schedulerRescheduleReasonWind,
      RescheduleReason.heat => l10n.schedulerRescheduleReasonHeat,
      RescheduleReason.noData => l10n.schedulerRescheduleReasonNoData,
      RescheduleReason.manual => l10n.schedulerRescheduleReasonManual,
      RescheduleReason.noSafeDayInForecast =>
        l10n.schedulerRescheduleReasonNoData,
    };
  }

  static String farmTotalDosageLine(
    AppLocalizations l10n,
    DosagePlanResult plan,
  ) {
    if (!plan.hasChemicalDosage ||
        plan.totalMedicineAmount == null ||
        plan.medicineUnit == null) {
      return l10n.schedulerManagementReminder;
    }
    final med = DosagePlanner.formatAmount(plan.totalMedicineAmount!);
    final acres = DosagePlanner.formatAmount(plan.acres);
    if (plan.totalWaterLitres != null && plan.totalWaterLitres! > 0) {
      final water = DosagePlanner.formatAmount(plan.totalWaterLitres!);
      return l10n.schedulerFarmTotalDosage(med, plan.medicineUnit!, water, acres);
    }
    return l10n.schedulerFarmMedicineOnlyTotal(med, plan.medicineUnit!, acres);
  }
}
