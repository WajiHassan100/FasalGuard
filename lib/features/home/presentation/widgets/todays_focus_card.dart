import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/demo_data_label.dart';
import '../../../mandi/domain/price_alert.dart';
import '../../../mandi/presentation/mandi_formatters.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../../scheduler/domain/reschedule_event.dart';
import '../../../scheduler/domain/spray_task.dart';
import '../../../scheduler/presentation/scheduler_formatters.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/presentation/weather_date_formatter.dart';

/// Priority category selected deterministically for Home "Today's focus".
enum TodaysFocusKind {
  priceAlert,
  rescheduleAttention,
  upcomingSpray,
  weatherWarning,
  allClear,
}

/// Resolved Home focus payload pointing straight to existing screens.
@immutable
class TodaysFocusItem {
  const TodaysFocusItem({
    required this.kind,
    required this.destinationRoute,
    this.priceAlert,
    this.sprayTask,
    this.rescheduleEvent,
    this.rainAlert,
    this.isTomorrowSpray = false,
  });

  final TodaysFocusKind kind;
  final String destinationRoute;
  final PriceAlert? priceAlert;
  final SprayTask? sprayTask;
  final RescheduleEvent? rescheduleEvent;
  final RainAlert? rainAlert;
  final bool isTomorrowSpray;
}

/// Selects the single most important Home action by explicit priority:
/// 1. Triggered price alert
/// 2. Needs-attention / weather-rescheduled spray task or recent reschedule event
/// 3. Scheduled spray task for today or tomorrow (Asia/Karachi)
/// 4. Weather avoid / upcoming rain warning
/// 5. Calm "All clear" prompt to scan a crop
TodaysFocusItem resolveTodaysFocus({
  required DateTime now,
  required List<PriceAlert> triggeredPriceAlerts,
  required List<SprayTask> sprayTasks,
  required List<RescheduleEvent> recentRescheduleEvents,
  required SpraySuitability? spraySuitability,
  required List<RainAlert> rainAlerts,
}) {
  if (triggeredPriceAlerts.isNotEmpty) {
    final alert = triggeredPriceAlerts.first;
    return TodaysFocusItem(
      kind: TodaysFocusKind.priceAlert,
      priceAlert: alert,
      destinationRoute: AppRoutes.mandiAdvisorPath(
        cropId: alert.cropId,
        cityId: alert.cityId,
      ),
    );
  }

  for (final task in sprayTasks) {
    if (task.status == SprayTaskStatus.needsAttention ||
        task.status == SprayTaskStatus.rescheduled) {
      return TodaysFocusItem(
        kind: TodaysFocusKind.rescheduleAttention,
        sprayTask: task,
        destinationRoute: AppRoutes.schedulerPath(taskId: task.id),
      );
    }
  }

  if (recentRescheduleEvents.isNotEmpty) {
    final event = recentRescheduleEvents.first;
    return TodaysFocusItem(
      kind: TodaysFocusKind.rescheduleAttention,
      rescheduleEvent: event,
      destinationRoute: AppRoutes.schedulerPath(taskId: event.taskId),
    );
  }

  final todayDay = KarachiTime.karachiDay(now);
  final tomorrowDay = todayDay.add(const Duration(days: 1));
  SprayTask? tomorrowMatch;
  for (final task in sprayTasks) {
    if (task.status != SprayTaskStatus.scheduled) continue;
    final taskDay = KarachiTime.karachiDay(task.scheduledDate);
    if (taskDay == todayDay) {
      return TodaysFocusItem(
        kind: TodaysFocusKind.upcomingSpray,
        sprayTask: task,
        isTomorrowSpray: false,
        destinationRoute: AppRoutes.schedulerPath(taskId: task.id),
      );
    }
    if (taskDay == tomorrowDay && tomorrowMatch == null) {
      tomorrowMatch = task;
    }
  }
  if (tomorrowMatch != null) {
    return TodaysFocusItem(
      kind: TodaysFocusKind.upcomingSpray,
      sprayTask: tomorrowMatch,
      isTomorrowSpray: true,
      destinationRoute: AppRoutes.schedulerPath(taskId: tomorrowMatch.id),
    );
  }

  if ((spraySuitability?.level == SpraySuitabilityLevel.avoid) ||
      rainAlerts.isNotEmpty) {
    return TodaysFocusItem(
      kind: TodaysFocusKind.weatherWarning,
      rainAlert: rainAlerts.isNotEmpty ? rainAlerts.first : null,
      destinationRoute: AppRoutes.scheduler,
    );
  }

  return const TodaysFocusItem(
    kind: TodaysFocusKind.allClear,
    destinationRoute: AppRoutes.cropDoctor,
  );
}

/// Prominent card highlighting the single most actionable item for the farmer.
class TodaysFocusCard extends StatelessWidget {
  const TodaysFocusCard({
    super.key,
    required this.item,
    required this.activeLanguage,
    required this.isWeatherSimulated,
    required this.onTap,
  });

  final TodaysFocusItem item;
  final AppLanguage activeLanguage;
  final bool isWeatherSimulated;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final presentation = _buildPresentation(l10n);

    return AppCard.gradient(
      key: const ValueKey('home_todays_focus_card'),
      gradient: presentation.gradient,
      elevation: AppElevationLevel.high,
      borderColor: presentation.borderColor,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(AppTokens.spaceMd + 2),
      onTap: onTap,
      child: Column(
        key: ValueKey('home_focus_${item.kind.name}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                key: const ValueKey('home_todays_focus_pill'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceSmMd,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: presentation.pillBg,
                  borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                  border: Border.all(color: presentation.pillBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      presentation.icon,
                      size: 16,
                      color: presentation.accentTextColor,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.homeTodaysFocusTitle,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: presentation.accentTextColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (presentation.showDemoBadge)
                DemoDataLabel(label: l10n.demoDataBadge),
              if (presentation.showSimulatedTag)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceSm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                    border: Border.all(color: AppColors.accent),
                  ),
                  child: Text(
                    l10n.schedulerSimulatedTag,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.soilBrown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmMd),
          Text(
            presentation.title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            presentation.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          FilledButton(
            key: const ValueKey('home_todays_focus_cta'),
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: presentation.ctaBgColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, AppTokens.touchTargetMin),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceMd,
                vertical: AppTokens.spaceSmMd,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    presentation.ctaLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _goldGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFFFFFCF2), Color(0xFFFFEEBE)],
  );

  static const _coralGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFFFFF8F8), Color(0xFFFDE0E0)],
  );

  static const _mintGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFFF3FBF4), Color(0xFFD8F0DD)],
  );

  _FocusVisual _buildPresentation(AppLocalizations l10n) {
    switch (item.kind) {
      case TodaysFocusKind.priceAlert:
        final alert = item.priceAlert!;
        final crop = MandiFormatters.fallbackCropName(
          alert.cropId,
          l10n,
          activeLanguage,
        );
        final city =
            PakistanCities.findById(alert.cityId)?.localizedName(activeLanguage) ??
                alert.cityId;
        return _FocusVisual(
          icon: Icons.trending_up_rounded,
          gradient: _goldGradient,
          pillBg: AppColors.accentSoft,
          pillBorder: AppColors.accent.withValues(alpha: 0.75),
          borderColor: AppColors.accent,
          accentTextColor: AppColors.soilBrown,
          ctaBgColor: AppColors.soilBrown,
          title: l10n.homeFocusPriceAlertBadge,
          subtitle: l10n.homeFocusPriceTargetSubtitle(crop, city),
          ctaLabel: l10n.homeAlertViewAction,
          showDemoBadge: true,
        );

      case TodaysFocusKind.rescheduleAttention:
        final task = item.sprayTask;
        final event = item.rescheduleEvent;
        if (event != null) {
          final reason = SchedulerFormatters.rescheduleReasonLabel(
            l10n,
            event.reason,
          );
          final oldDate = SchedulerFormatters.shortDateWithWeekday(
            event.oldDate,
            activeLanguage,
            l10n,
          );
          final newDate = SchedulerFormatters.shortDateWithWeekday(
            event.newDate,
            activeLanguage,
            l10n,
          );
          final crop = MandiFormatters.fallbackCropName(
            event.cropId,
            l10n,
            activeLanguage,
          );
          return _FocusVisual(
            icon: Icons.event_repeat_rounded,
            gradient: _goldGradient,
            pillBg: AppColors.accentSoft,
            pillBorder: AppColors.accent.withValues(alpha: 0.75),
            borderColor: AppColors.accent,
            accentTextColor: AppColors.soilBrown,
            ctaBgColor: AppColors.soilBrown,
            title: l10n.homeFocusNeedsAttentionBadge,
            subtitle: l10n.homeRescheduleAlert(reason, oldDate, crop, newDate),
            ctaLabel: l10n.homeAlertViewAction,
            showSimulatedTag: event.isSimulated,
          );
        }
        final crop = MandiFormatters.fallbackCropName(
          task!.cropId,
          l10n,
          activeLanguage,
        );
        final isAttention = task.status == SprayTaskStatus.needsAttention;
        return _FocusVisual(
          icon: isAttention
              ? Icons.warning_amber_rounded
              : Icons.event_repeat_rounded,
          gradient: isAttention ? _coralGradient : _goldGradient,
          pillBg: isAttention ? AppColors.warningSoft : AppColors.accentSoft,
          pillBorder: isAttention
              ? AppColors.warningRed.withValues(alpha: 0.5)
              : AppColors.accent.withValues(alpha: 0.75),
          borderColor: isAttention
              ? AppColors.warningRed.withValues(alpha: 0.65)
              : AppColors.accent,
          accentTextColor:
              isAttention ? AppColors.warningText : AppColors.soilBrown,
          ctaBgColor:
              isAttention ? AppColors.warningText : AppColors.soilBrown,
          title: l10n.homeFocusNeedsAttentionTitle(crop),
          subtitle: l10n.homeFocusNeedsAttentionBody,
          ctaLabel: l10n.homeFocusWeatherWarningCta,
        );

      case TodaysFocusKind.upcomingSpray:
        final task = item.sprayTask!;
        final crop = MandiFormatters.fallbackCropName(
          task.cropId,
          l10n,
          activeLanguage,
        );
        final windowLabel = task.window == SprayWindowSlot.morning
            ? l10n.notificationsWindowMorning
            : l10n.notificationsWindowEvening;
        return _FocusVisual(
          icon: Icons.event_available_rounded,
          gradient: _goldGradient,
          pillBg: AppColors.accentSoft,
          pillBorder: AppColors.accent.withValues(alpha: 0.75),
          borderColor: AppColors.accent,
          accentTextColor: AppColors.soilBrown,
          ctaBgColor: AppColors.primary,
          title: item.isTomorrowSpray
              ? l10n.homeFocusSprayTomorrowTitle(crop)
              : l10n.homeFocusSprayTodayTitle(crop),
          subtitle: l10n.homeFocusSpraySubtitle(windowLabel),
          ctaLabel: l10n.homeFocusWeatherWarningCta,
        );

      case TodaysFocusKind.weatherWarning:
        final rain = item.rainAlert;
        final subtitle = rain != null
            ? l10n.rainAlertBody(
                WeatherDateFormatter.fullDayName(
                  rain.date,
                  activeLanguage,
                  l10n,
                ),
                rain.precipitationProbabilityMax,
              )
            : l10n.homeFocusNeedsAttentionBody;
        return _FocusVisual(
          icon: Icons.umbrella_rounded,
          gradient: _coralGradient,
          pillBg: AppColors.warningSoft,
          pillBorder: AppColors.warningRed.withValues(alpha: 0.5),
          borderColor: AppColors.warningRed.withValues(alpha: 0.65),
          accentTextColor: AppColors.warningText,
          ctaBgColor: AppColors.warningText,
          title: l10n.homeFocusWeatherWarningTitle,
          subtitle: subtitle,
          ctaLabel: l10n.homeFocusWeatherWarningCta,
          showSimulatedTag: isWeatherSimulated,
        );

      case TodaysFocusKind.allClear:
        return _FocusVisual(
          icon: Icons.verified_outlined,
          gradient: _mintGradient,
          pillBg: AppColors.primarySoft,
          pillBorder: AppColors.primary.withValues(alpha: 0.4),
          borderColor: AppColors.primary.withValues(alpha: 0.55),
          accentTextColor: AppColors.primaryDark,
          ctaBgColor: AppColors.primary,
          title: l10n.homeFocusAllClearTitle,
          subtitle: l10n.homeFocusAllClearBody,
          ctaLabel: l10n.homeFocusAllClearCta,
        );
    }
  }
}

class _FocusVisual {
  const _FocusVisual({
    required this.icon,
    required this.gradient,
    required this.pillBg,
    required this.pillBorder,
    required this.borderColor,
    required this.accentTextColor,
    required this.ctaBgColor,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.showDemoBadge = false,
    this.showSimulatedTag = false,
  });

  final IconData icon;
  final Gradient gradient;
  final Color pillBg;
  final Color pillBorder;
  final Color borderColor;
  final Color accentTextColor;
  final Color ctaBgColor;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final bool showDemoBadge;
  final bool showSimulatedTag;
}
