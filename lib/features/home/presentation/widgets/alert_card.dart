import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/presentation/weather_date_formatter.dart';

/// Card displaying a weather-derived agent rain alert or calm empty state.
class AlertCard extends StatelessWidget {
  const AlertCard.rain({
    super.key,
    required RainAlert this.alert,
    required this.activeLanguage,
  });

  const AlertCard.empty({
    super.key,
    required this.activeLanguage,
  }) : alert = null;

  final RainAlert? alert;
  final AppLanguage activeLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final currentAlert = alert;

    if (currentAlert == null) {
      return AppCard(
        backgroundColor: AppColors.card,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: AppTokens.spaceMd),
            Expanded(
              child: Text(
                l10n.noAlertsBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final dayName = WeatherDateFormatter.fullDayName(
      currentAlert.date,
      activeLanguage,
      l10n,
    );

    return AppCard(
      backgroundColor: AppColors.warningSoft,
      borderColor: AppColors.warningRed.withValues(alpha: 0.45),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.warningRed.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.warningRed,
              size: 24,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Text(
              l10n.rainAlertBody(
                dayName,
                currentAlert.precipitationProbabilityMax,
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.warningText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
