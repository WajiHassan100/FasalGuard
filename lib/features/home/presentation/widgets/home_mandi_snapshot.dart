import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/demo_data_label.dart';
import '../../../../shared/widgets/empty_state_illustration.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../../../shared/widgets/motion_helpers.dart';
import '../../../../shared/widgets/price_line_chart.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/state_cards.dart';
import '../../../../shared/widgets/status_banner.dart';
import '../../../mandi/presentation/mandi_formatters.dart';
import '../../../mandi/presentation/mandi_providers.dart';
import '../../../mandi/presentation/widgets/mandi_change_badge.dart';
import '../../../mandi/presentation/widgets/mandi_honesty_widgets.dart';
import '../../../store/domain/store_rules.dart';

/// Compact Home card showing the farmer's primary crop + city mandi rate,
/// sparkline history, daily change, and full source/staleness honesty labels.
class HomeMandiSnapshot extends ConsumerWidget {
  const HomeMandiSnapshot({
    super.key,
    required this.cropId,
    required this.cityId,
    required this.activeLanguage,
    required this.onOpenAdvisor,
    required this.onOpenMandi,
  });

  final String cropId;
  final String cityId;
  final AppLanguage activeLanguage;
  final VoidCallback onOpenAdvisor;
  final VoidCallback onOpenMandi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final query = (cropId: cropId, cityId: cityId);
    final mandiAsync = ref.watch(mandiAdvisorDataProvider(query));

    return mandiAsync.when(
      loading: () => AppCard.outlined(
        key: const ValueKey('home_mandi_snapshot_loading'),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShimmerSkeletonBox(width: 140, height: 22),
            SizedBox(height: 12),
            ShimmerSkeletonBox(width: 180, height: 34),
            SizedBox(height: 12),
            ShimmerSkeletonBox(width: double.infinity, height: 64),
          ],
        ),
      ),
      error: (_, _) => ErrorStateCard(
        message: l10n.mandiLoadError,
        retryLabel: l10n.retryLabel,
        onRetry: () => ref.invalidate(mandiAdvisorDataProvider(query)),
      ),
      data: (data) {
        final rate = data.currentRate;
        if (rate == null) {
          return EmptyStateCard(
            key: const ValueKey('home_mandi_empty_card'),
            icon: Icons.price_change_outlined,
            illustration: EmptyIllustrationKind.price,
            title: l10n.mandiNoPriceRecordedTitle,
            subtitle: l10n.mandiNoPriceRecordedBody,
            actionLabel: l10n.homeSeeAllAction,
            onAction: onOpenMandi,
          );
        }

        final historyPoints = (data.history?.points ?? const [])
            .map(
              (p) => PriceChartPoint(
                date: p.date,
                value: p.pricePerMaund.toDouble(),
              ),
            )
            .toList(growable: false);
        final lastSeven = historyPoints.length > 7
            ? historyPoints.sublist(historyPoints.length - 7)
            : historyPoints;
        final previousRecordedPrice = lastSeven.length >= 2
            ? lastSeven[lastSeven.length - 2].value.round()
            : null;
        final isDownTrend = rate.changePct < -0.05;

        return AppCard.elevated(
          key: const ValueKey('home_mandi_snapshot_card'),
          onTap: onOpenAdvisor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: MandiFormatters.cropIcon(data.crop.iconKey),
                    color: AppColors.primary,
                    backgroundColor: AppColors.primarySoft,
                    size: IconBadgeSize.md,
                  ),
                  const SizedBox(width: AppTokens.spaceSmMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.crop.names.resolve(activeLanguage),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          data.city.localizedName(activeLanguage),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  MandiChangeBadge(changePct: rate.changePct),
                ],
              ),
              if (data.isSimulated || rate.isDemo) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  children: [
                    if (rate.isDemo) DemoDataLabel(label: l10n.demoDataBadge),
                    if (data.isSimulated)
                      SimulatedEventBadge(label: l10n.mandiSimulatedBadge),
                  ],
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CountUpNumber(
                          value: rate.pricePerMaund,
                          builder: (context, animatedVal) => Text(
                            l10n.mandiRatePerMann(
                              StoreRules.formatNumber(animatedVal.round()),
                            ),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          MandiFormatters.formatDelta(
                            l10n,
                            rate,
                            yesterdayPrice: previousRecordedPrice,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDownTrend
                                ? AppColors.warningText
                                : AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (lastSeven.length >= 2) ...[
                    const SizedBox(width: AppTokens.spaceSmMd),
                    SizedBox(
                      width: 112,
                      child: PriceLineChart(
                        points: lastSeven,
                        isDownTrend: isDownTrend,
                        compact: true,
                        height: 60,
                        formatValue: (v) =>
                            MandiFormatters.formatPkr(l10n, v.round()),
                        formatAxisDate: (_) => '',
                        formatScrubDate: (_) => '',
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppTokens.spaceSmMd),
              if (rate.isStale) ...[
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  icon: Icons.schedule_rounded,
                  message: l10n.mandiStaleWarningBanner(
                    MandiSourceDisplay.shortDate(rate.asOf),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
              ],
              MandiSourceLine(rate: rate),
              if (data.history?.includesDemo == true) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.mandiChartIncludesDemo,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.soilBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
