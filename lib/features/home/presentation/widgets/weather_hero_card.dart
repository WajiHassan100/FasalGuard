import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/motion_helpers.dart';
import '../../../../shared/widgets/status_banner.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/presentation/weather_date_formatter.dart';
import 'weather_scene_painter.dart';

/// Illustrated live weather hero card with code-drawn sky/crop scene, frosted
/// metric pills, and status-colored spray suitability banner.
class WeatherHeroCard extends StatelessWidget {
  const WeatherHeroCard({
    super.key,
    required this.forecast,
    required this.spraySuitability,
    required this.activeLanguage,
    this.currentTime,
  });

  final WeatherForecast forecast;
  final SpraySuitability? spraySuitability;
  final AppLanguage activeLanguage;

  /// Real or injected clock in UTC/local to determine Karachi day vs. night.
  final DateTime? currentTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final current = forecast.current;
    final condition = current.condition;
    final todayDaily = forecast.daily.isNotEmpty ? forecast.daily.first : null;
    final rainProbToday = todayDaily?.precipitationProbabilityMax ?? 0;
    final isTodaySimulated = todayDaily?.isSimulated == true;

    final scene = resolveWeatherScene(
      condition.category,
      currentTime ?? current.time,
      sunrise: todayDaily?.sunrise,
      sunset: todayDaily?.sunset,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeatherSceneBackdrop(
          sceneType: scene,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceLg,
              AppTokens.spaceLg,
              AppTokens.spaceMd + 4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            condition.icon,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              WeatherDateFormatter.conditionLabel(
                                condition.category,
                                l10n,
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isTodaySimulated)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius:
                              BorderRadius.circular(AppTokens.pillRadius),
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: CountUpNumber(
                        value: current.temperatureC.round(),
                        builder: (context, val) => Text(
                          '${val.round()}°C',
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontSize: 52,
                            height: 1.05,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (todayDaily != null) ...[
                      const SizedBox(width: AppTokens.spaceSmMd),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              borderRadius:
                                  BorderRadius.circular(AppTokens.pillRadius),
                            ),
                            child: Text(
                              '${todayDaily.tempMaxC.round()}° / ${todayDaily.tempMinC.round()}°',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: [
                    _GlassMetricPill(
                      icon: Icons.water_drop_rounded,
                      label: l10n.weatherRainChanceLabel,
                      value: '$rainProbToday%',
                    ),
                    _GlassMetricPill(
                      icon: Icons.air_rounded,
                      label: l10n.weatherWindLabel,
                      value: '${current.windSpeedKmh.round()} km/h',
                    ),
                    _GlassMetricPill(
                      icon: Icons.opacity_rounded,
                      label: l10n.weatherHumidityLabel,
                      value: '${current.relativeHumidity}%',
                    ),
                  ],
                ),
                if (forecast.isFromCache) ...[
                  const SizedBox(height: AppTokens.spaceSmMd),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceSmMd,
                      vertical: AppTokens.spaceXs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.36),
                      borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.weatherLastUpdatedOffline(
                              KarachiTime.formatWallClock12h(
                                forecast.fetchedAt,
                              ),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (spraySuitability != null) ...[
          const SizedBox(height: AppTokens.spaceSmMd),
          _SprayStatusBanner(
            suitability: spraySuitability!,
            forecast: forecast,
            activeLanguage: activeLanguage,
          ),
        ],
      ],
    );
  }
}

class _GlassMetricPill extends StatelessWidget {
  const _GlassMetricPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSmMd,
        vertical: AppTokens.spaceSm,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(AppTokens.pillRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: AppColors.primarySoft),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label: $value',
              style: theme.textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SprayStatusBanner extends StatelessWidget {
  const _SprayStatusBanner({
    required this.suitability,
    required this.forecast,
    required this.activeLanguage,
  });

  final SpraySuitability suitability;
  final WeatherForecast forecast;
  final AppLanguage activeLanguage;

  String _reasonText(SprayReason reason, AppLocalizations l10n) {
    return switch (reason) {
      SprayReason.rainExpected => l10n.sprayReasonRain,
      SprayReason.tooWindy => l10n.sprayReasonWind,
      SprayReason.tooHot => l10n.sprayReasonHeat,
      SprayReason.noDataAvailable => l10n.sprayReasonNoData,
    };
  }

  String _buildMessage(AppLocalizations l10n) {
    switch (suitability.level) {
      case SpraySuitabilityLevel.good:
        final isMorning = suitability.bestWindow?.isMorning ?? true;
        return isMorning ? l10n.spraySafeMorning : l10n.spraySafeEvening;
      case SpraySuitabilityLevel.caution:
        final reasons =
            suitability.reasons.map((r) => _reasonText(r, l10n)).join(', ');
        return l10n.sprayCautionPrefix(reasons);
      case SpraySuitabilityLevel.avoid:
        if (suitability.reasons.contains(SprayReason.rainExpected) &&
            forecast.daily.isNotEmpty) {
          final dayName = WeatherDateFormatter.fullDayName(
            forecast.daily.first.date,
            activeLanguage,
            l10n,
          );
          return l10n.sprayAvoidRain(dayName);
        }
        final reasons =
            suitability.reasons.map((r) => _reasonText(r, l10n)).join(', ');
        return l10n.sprayAvoidGeneral(reasons);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isRainAvoid = suitability.level == SpraySuitabilityLevel.avoid &&
        suitability.reasons.contains(SprayReason.rainExpected);

    final (tone, icon) = switch (suitability.level) {
      SpraySuitabilityLevel.good => (
          StatusBannerTone.good,
          Icons.check_circle_rounded,
        ),
      SpraySuitabilityLevel.caution => (
          StatusBannerTone.caution,
          Icons.warning_amber_rounded,
        ),
      SpraySuitabilityLevel.avoid => (
          StatusBannerTone.warning,
          isRainAvoid ? Icons.umbrella_rounded : Icons.block_rounded,
        ),
    };

    final isTodaySimulated =
        forecast.daily.isNotEmpty && forecast.daily.first.isSimulated;

    return StatusBanner(
      key: const ValueKey('home_hero_spray_banner'),
      tone: tone,
      icon: icon,
      message: _buildMessage(l10n),
      trailing: isTodaySimulated
          ? Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceSm,
                vertical: AppTokens.spaceXs,
              ),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                border: Border.all(color: AppColors.accent),
              ),
              child: Text(
                l10n.schedulerSimulatedTag,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.soilBrown,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}
