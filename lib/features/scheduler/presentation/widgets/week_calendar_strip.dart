import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/presentation/weather_date_formatter.dart';

/// 7-day horizontal weather + spray suitability selector for Screen 8.
class WeekCalendarStrip extends StatelessWidget {
  const WeekCalendarStrip({
    super.key,
    required this.forecast,
    required this.selectedDay,
    required this.plannedDays,
    required this.lang,
    required this.onSelectDay,
  });

  final WeatherForecast forecast;
  final DateTime selectedDay;
  final Set<DateTime> plannedDays;
  final AppLanguage lang;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final days = forecast.daily.take(7).toList(growable: false);
    final selectedKey = KarachiTime.karachiDay(selectedDay);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < days.length; i++) ...[
              Builder(
                builder: (context) {
                  final day = days[i];
                  final dayKey = KarachiTime.karachiDay(day.date);
                  final wall = KarachiTime.wallClock(day.date);
                  final isSelected = dayKey == selectedKey;
                  final suitability = SprayAdvisor.evaluateDay(
                    forecast,
                    dayKey,
                  );
                  final isAvoid =
                      suitability.level == SpraySuitabilityLevel.avoid;
                  final hasTask = plannedDays.contains(dayKey);

                  final Color bgColor;
                  final Color borderColor;
                  if (isSelected && isAvoid) {
                    bgColor = AppColors.warningSoft;
                    borderColor = AppColors.primary;
                  } else if (isSelected) {
                    bgColor = AppColors.primarySoft;
                    borderColor = AppColors.primary;
                  } else if (isAvoid) {
                    bgColor = AppColors.warningSoft.withValues(alpha: 0.65);
                    borderColor = AppColors.warningRed.withValues(alpha: 0.45);
                  } else {
                    bgColor = AppColors.card;
                    borderColor = AppColors.border;
                  }

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey('scheduler_day_cell_$i'),
                      borderRadius: BorderRadius.circular(AppTokens.tileRadius),
                      onTap: () => onSelectDay(dayKey),
                      child: AnimatedContainer(
                        duration: AppTokens.isReducedMotion(context)
                            ? Duration.zero
                            : AppTokens.transitionFast,
                        curve: AppTokens.motionCurve,
                        constraints: const BoxConstraints(
                          minWidth: 74,
                          minHeight: AppTokens.touchTargetMin,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(
                            AppTokens.tileRadius,
                          ),
                          border: Border.all(
                            color: borderColor,
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? AppTokens.elevationMedium
                              : AppTokens.elevationLow,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              WeatherDateFormatter.shortDayName(
                                day.date,
                                lang,
                                l10n,
                                isToday: i == 0,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : (isAvoid
                                          ? AppColors.warningText
                                          : AppColors.textSecondary),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${wall.day}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Icon(
                              day.condition.icon,
                              size: 22,
                              color: isAvoid
                                  ? AppColors.warningRed
                                  : AppColors.primary,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.water_drop_rounded,
                                  size: 12,
                                  color: isAvoid
                                      ? AppColors.warningRed
                                      : AppColors.rainBlue,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${day.precipitationProbabilityMax}%',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isAvoid
                                        ? AppColors.warningText
                                        : AppColors.rainBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            if (day.isSimulated) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.pillRadius,
                                  ),
                                  border: Border.all(color: AppColors.accent),
                                ),
                                child: Text(
                                  l10n.schedulerSimulatedTag,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.soilBrown,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 7,
                              child: hasTask
                                  ? Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: isAvoid
                                            ? AppColors.warningRed
                                            : AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (i < days.length - 1) const SizedBox(width: AppTokens.spaceSm),
            ],
          ],
        ),
      ),
    );
  }
}
