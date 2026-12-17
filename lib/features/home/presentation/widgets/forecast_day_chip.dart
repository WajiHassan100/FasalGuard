import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/presentation/weather_date_formatter.dart';

/// Compact vertical chip for one day inside the 5-day forecast strip.
class ForecastDayChip extends StatelessWidget {
  const ForecastDayChip({
    super.key,
    required this.day,
    required this.isToday,
    required this.activeLanguage,
  });

  final DailyForecast day;
  final bool isToday;
  final AppLanguage activeLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final condition = day.condition;

    return Container(
      constraints: const BoxConstraints(minWidth: 88),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: isToday ? AppColors.primarySoft : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isToday
              ? AppColors.primary
              : AppColors.border.withValues(alpha: 0.7),
          width: isToday ? 1.8 : 1,
        ),
        boxShadow: isToday ? null : AppTokens.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            WeatherDateFormatter.shortDayName(
              day.date,
              activeLanguage,
              l10n,
              isToday: isToday,
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isToday ? AppColors.primaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Icon(
            condition.icon,
            size: 28,
            color: isToday ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${day.tempMaxC.round()}° / ${day.tempMinC.round()}°',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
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
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  color: AppColors.rainBlue,
                  fontWeight: FontWeight.w600,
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
                  fontSize: 10,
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
