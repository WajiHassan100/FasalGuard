import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/demo_data_label.dart';
import '../../../mandi/domain/price_alert.dart';
import '../../../mandi/presentation/mandi_formatters.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/presentation/weather_date_formatter.dart';

/// Card displaying a weather-derived agent rain alert, triggered mandi price
/// alert, or calm empty state.
class AlertCard extends StatelessWidget {
  const AlertCard.rain({
    super.key,
    required RainAlert this.alert,
    required this.activeLanguage,
  }) : priceAlert = null,
       cropName = null,
       cityName = null,
       onView = null;

  const AlertCard.price({
    super.key,
    required PriceAlert this.priceAlert,
    required String this.cropName,
    required String this.cityName,
    required VoidCallback this.onView,
    required this.activeLanguage,
  }) : alert = null;

  const AlertCard.empty({
    super.key,
    required this.activeLanguage,
  }) : alert = null,
       priceAlert = null,
       cropName = null,
       cityName = null,
       onView = null;

  final RainAlert? alert;
  final PriceAlert? priceAlert;
  final String? cropName;
  final String? cityName;
  final VoidCallback? onView;
  final AppLanguage activeLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final currentAlert = alert;
    final currentPriceAlert = priceAlert;

    if (currentPriceAlert != null) {
      final displayPrice =
          currentPriceAlert.triggeredPrice ?? currentPriceAlert.targetPrice;
      return AppCard(
        key: ValueKey('home_price_alert_${currentPriceAlert.id}'),
        backgroundColor: AppColors.accentSoft,
        borderColor: AppColors.accent.withValues(alpha: 0.65),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.trending_up_rounded,
                color: AppColors.soilBrown,
                size: 24,
              ),
            ),
            const SizedBox(width: AppTokens.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.homeTriggeredPriceAlert(
                      cropName ?? currentPriceAlert.cropId,
                      MandiFormatters.formatPkr(l10n, displayPrice),
                      cityName ?? currentPriceAlert.cityId,
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.soilBrown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  Wrap(
                    spacing: AppTokens.spaceSm,
                    runSpacing: AppTokens.spaceXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DemoDataLabel(label: l10n.demoDataBadge),
                      TextButton(
                        key: ValueKey(
                          'home_price_alert_view_${currentPriceAlert.id}',
                        ),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            AppTokens.touchTargetMin,
                            AppTokens.touchTargetMin,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.spaceSm,
                          ),
                        ),
                        onPressed: onView,
                        child: Text(l10n.homeAlertViewAction),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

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
