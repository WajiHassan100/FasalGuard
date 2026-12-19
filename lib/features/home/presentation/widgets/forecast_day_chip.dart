import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/presentation/weather_date_formatter.dart';
import 'weather_scene_painter.dart';

/// Compact vertical chip for one day inside the 5-day forecast strip.
class ForecastDayChip extends StatelessWidget {
  const ForecastDayChip({
    super.key,
    required this.day,
    required this.isToday,
    required this.activeLanguage,
    this.sprayLevel,
  });

  final DailyForecast day;
  final bool isToday;
  final AppLanguage activeLanguage;
  final SpraySuitabilityLevel? sprayLevel;

  Color _dotColor(SpraySuitabilityLevel level) {
    return switch (level) {
      SpraySuitabilityLevel.good => AppColors.primary,
      SpraySuitabilityLevel.caution => AppColors.accent,
      SpraySuitabilityLevel.avoid => AppColors.warningRed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final condition = day.condition;

    return Container(
      constraints: const BoxConstraints(minWidth: 92),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSmMd,
        vertical: AppTokens.spaceSmMd,
      ),
      decoration: BoxDecoration(
        gradient: isToday
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primarySoft,
                  AppColors.primarySoft.withValues(alpha: 0.6),
                ],
              )
            : null,
        color: isToday ? null : AppColors.card,
        borderRadius: BorderRadius.circular(AppTokens.tileRadius),
        border: Border.all(
          color: isToday
              ? AppColors.primary
              : AppColors.border.withValues(alpha: 0.75),
          width: isToday ? 1.8 : 1.0,
        ),
        boxShadow: isToday ? AppTokens.elevationLow : AppTokens.elevationLow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                WeatherDateFormatter.shortDayName(
                  day.date,
                  activeLanguage,
                  l10n,
                  isToday: isToday,
                ),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isToday ? AppColors.primaryDark : AppColors.textPrimary,
                ),
              ),
              if (sprayLevel != null) ...[
                const SizedBox(width: 5),
                Container(
                  key: ValueKey('forecast_spray_dot_${day.date.toIso8601String()}'),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _dotColor(sprayLevel!),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          WeatherGlyphIcon(
            category: condition.category,
            size: 30,
            highlight: isToday,
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${day.tempMaxC.round()}° / ${day.tempMinC.round()}°',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.water_drop_rounded,
                size: 14,
                color: AppColors.rainBlue,
              ),
              const SizedBox(width: 2),
              Text(
                '${day.precipitationProbabilityMax}%',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.rainDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (day.isSimulated) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                border: Border.all(color: AppColors.accent),
              ),
              child: Text(
                l10n.schedulerSimulatedTag,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.soilBrown,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
