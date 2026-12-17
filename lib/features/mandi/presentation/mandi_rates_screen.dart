import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../crops/domain/crop.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../domain/price_alert_evaluator.dart';
import 'mandi_formatters.dart';
import 'mandi_providers.dart';
import 'widgets/mandi_change_badge.dart';

/// Screen 10: Live-style Demo Mandi Rates with city/crop switchers,
/// custom price trend chart, nearest mandis, and city crop overview.
class MandiRatesScreen extends ConsumerStatefulWidget {
  const MandiRatesScreen({super.key});

  @override
  ConsumerState<MandiRatesScreen> createState() => _MandiRatesScreenState();
}

class _MandiRatesScreenState extends ConsumerState<MandiRatesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(priceAlertEvaluatorProvider).evaluateAll();
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(mandiRatesDataProvider);
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final selection = ref.watch(mandiSelectionProvider);
    final selectedCityId = ref.watch(effectiveMandiCityIdProvider);
    final selectedCity =
        PakistanCities.findById(selectedCityId) ?? PakistanCities.all.first;
    final asyncData = ref.watch(mandiRatesDataProvider);

    final appBarTitle =
        '${l10n.mandiRatesTitle} • ${selectedCity.localizedName(lang)}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.shell(title: appBarTitle),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: asyncData.when(
          loading: () => const _MandiLoadingView(),
          error: (error, _) => ListView(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            children: [
              DemoDataLabel(label: l10n.mandiDemoStrip),
              const SizedBox(height: AppTokens.spaceMd),
              ErrorStateCard(
                message: l10n.mandiLoadError,
                retryLabel: l10n.retryLabel,
                onRetry: () => ref.invalidate(mandiRatesDataProvider),
              ),
            ],
          ),
          data: (data) {
            if (data.allCrops.isEmpty || data.allCropRatesInCity.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                children: [
                  DemoDataLabel(label: l10n.mandiDemoStrip),
                  const SizedBox(height: AppTokens.spaceMd),
                  EmptyStateCard(
                    icon: Icons.trending_up_rounded,
                    title: l10n.mandiEmptyTitle,
                    actionLabel: l10n.retryLabel,
                    onAction: () => ref.invalidate(mandiRatesDataProvider),
                  ),
                ],
              );
            }

            return _MandiLoadedView(
              data: data,
              lang: lang,
              historyDays: selection.historyDays,
            );
          },
        ),
      ),
    );
  }
}

class _MandiLoadedView extends ConsumerWidget {
  const _MandiLoadedView({
    required this.data,
    required this.lang,
    required this.historyDays,
  });

  final MandiRatesData data;
  final AppLanguage lang;
  final int historyDays;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(mandiSelectionProvider.notifier);
    final points = data.history.points
        .map(
          (p) => PriceChartPoint(
            date: p.date,
            value: p.pricePerMaund.toDouble(),
          ),
        )
        .toList(growable: false);
    final isDownTrend =
        points.length >= 2 && points.last.value < points.first.value;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceMd,
        AppTokens.spaceMd,
        AppTokens.spaceXl + 48,
      ),
      children: [
        DemoDataLabel(label: l10n.mandiDemoStrip),
        const SizedBox(height: AppTokens.spaceMd),

        // City selector + crop selector
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: const ValueKey('mandi_city_dropdown'),
                initialValue: data.city.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.cityLabel,
                  prefixIcon: const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                  ),
                ),
                items: [
                  for (final city in PakistanCities.all)
                    DropdownMenuItem<String>(
                      value: city.id,
                      child: Text(
                        city.localizedName(lang),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) notifier.selectCity(value);
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.mandiCropLabel,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Flexible(
                    child: Text(
                      l10n.mandiPerMannUnit,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: [
                  for (final crop in data.allCrops)
                    ChoiceChip(
                      key: ValueKey('mandi_crop_chip_${crop.id}'),
                      selected: crop.id == data.crop.id,
                      avatar: Icon(
                        MandiFormatters.cropIcon(crop.iconKey),
                        size: 18,
                        color: crop.id == data.crop.id
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                      ),
                      label: Text(crop.names.resolve(lang)),
                      onSelected: (_) => notifier.selectCrop(crop.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),

        // Hero Current Price Card
        _HeroPriceCard(data: data, lang: lang),
        const SizedBox(height: AppTokens.spaceMd),

        // Price History CustomPaint Chart Card
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.mandiChartTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    spacing: AppTokens.spaceSm,
                    children: [
                      ChoiceChip(
                        key: const ValueKey('mandi_range_7d'),
                        label: Text(l10n.mandiSevenDays),
                        selected: historyDays <= 7,
                        onSelected: (_) => notifier.setHistoryDays(7),
                      ),
                      ChoiceChip(
                        key: const ValueKey('mandi_range_30d'),
                        label: Text(l10n.mandiThirtyDays),
                        selected: historyDays > 7,
                        onSelected: (_) => notifier.setHistoryDays(30),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              PriceLineChart(
                points: points,
                isDownTrend: isDownTrend,
                minLabelPrefix: l10n.mandiChartMin,
                maxLabelPrefix: l10n.mandiChartMax,
                emptyText: l10n.mandiChartEmpty,
                formatValue: (v) => MandiFormatters.formatPkr(l10n, v.round()),
                formatAxisDate: (d) => MandiFormatters.formatShortAxisDate(
                  l10n,
                  d,
                  isShortRange: historyDays <= 7,
                ),
                formatScrubDate: (d) =>
                    MandiFormatters.formatScrubDate(l10n, d),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),

        // Primary CTA -> Sell-Time Advisor
        PrimaryButton(
          key: const ValueKey('mandi_open_advisor_button'),
          icon: Icons.calculate_rounded,
          label: l10n.mandiOpenAdvisorCta,
          onPressed: () {
            context.push(
              AppRoutes.mandiAdvisorPath(
                cropId: data.crop.id,
                cityId: data.city.id,
              ),
            );
          },
        ),
        const SizedBox(height: AppTokens.spaceLg),

        // Nearest Mandis List
        SectionHeader(title: l10n.mandiNearestMandisTitle),
        const SizedBox(height: AppTokens.spaceSm),
        for (final entry in data.nearestMarkets) ...[
          AppCard(
            key: ValueKey('nearest_mandi_${entry.market.cityId}'),
            borderColor: entry.market.cityId == data.city.id
                ? AppColors.primary
                : null,
            backgroundColor: entry.market.cityId == data.city.id
                ? AppColors.primarySoft.withValues(alpha: 0.45)
                : AppColors.card,
            onTap: () => notifier.selectCity(entry.market.cityId),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.market.names.resolve(lang),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceXs),
                      Text(
                        MandiFormatters.formatDistance(l10n, entry.distanceKm),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      MandiFormatters.formatPerMann(l10n, entry.pricePerMaund),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    MandiChangeBadge(changePct: entry.changePct),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],
        const SizedBox(height: AppTokens.spaceMd),

        // All Crops in Selected City
        SectionHeader(
          title: l10n.mandiAllCropsInCityTitle(data.city.localizedName(lang)),
        ),
        const SizedBox(height: AppTokens.spaceSm),
        for (final rate in data.allCropRatesInCity) ...[
          _CityCropRow(
            crop: _findCrop(data.allCrops, rate.cropId),
            cropId: rate.cropId,
            pricePerMaund: rate.pricePerMaund,
            changePct: rate.changePct,
            selected: rate.cropId == data.crop.id,
            lang: lang,
            onTap: () => notifier.selectCrop(rate.cropId),
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],
      ],
    );
  }

  Crop? _findCrop(List<Crop> crops, String cropId) {
    for (final crop in crops) {
      if (crop.id == cropId) return crop;
    }
    return null;
  }
}

class _HeroPriceCard extends StatelessWidget {
  const _HeroPriceCard({required this.data, required this.lang});

  final MandiRatesData data;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rate = data.currentRate;
    final historyPts = data.history.points;
    final yesterdayPrice = historyPts.length >= 2
        ? historyPts[historyPts.length - 2].pricePerMaund
        : null;
    final diff = MandiFormatters.priceDiffVsYesterday(
      rate,
      yesterdayPrice: yesterdayPrice,
    );
    final diffColor = diff > 0
        ? AppColors.primaryDark
        : (diff < 0 ? AppColors.warningText : AppColors.textMuted);

    return AppCard(
      borderColor: data.isSimulated ? AppColors.accent : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(
                        AppTokens.chipRadius,
                      ),
                    ),
                    child: Icon(
                      MandiFormatters.cropIcon(data.crop.iconKey),
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.crop.names.resolve(lang),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          data.city.localizedName(lang),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              MandiChangeBadge(changePct: rate.changePct),
            ],
          ),
          if (data.isSimulated) ...[
            const SizedBox(height: AppTokens.spaceSm),
            SimulatedEventBadge(label: l10n.mandiSimulatedBadge),
          ],
          const SizedBox(height: AppTokens.spaceMd),
          Text(
            MandiFormatters.formatPerMann(l10n, rate.pricePerMaund),
            key: const ValueKey('mandi_hero_price'),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Wrap(
            spacing: AppTokens.spaceMd,
            runSpacing: AppTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                MandiFormatters.formatDelta(
                  l10n,
                  rate,
                  yesterdayPrice: yesterdayPrice,
                ),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: diffColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                l10n.mandiUpdatedToday,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CityCropRow extends StatelessWidget {
  const _CityCropRow({
    required this.crop,
    required this.cropId,
    required this.pricePerMaund,
    required this.changePct,
    required this.selected,
    required this.lang,
    required this.onTap,
  });

  final Crop? crop;
  final String cropId;
  final int pricePerMaund;
  final double changePct;
  final bool selected;
  final AppLanguage lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cropName =
        crop?.names.resolve(lang) ??
        MandiFormatters.fallbackCropName(cropId, l10n, lang);

    return AppCard(
      key: ValueKey('city_crop_row_$cropId'),
      borderColor: selected ? AppColors.primary : null,
      backgroundColor: selected
          ? AppColors.primarySoft.withValues(alpha: 0.45)
          : AppColors.card,
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            MandiFormatters.cropIcon(crop?.iconKey ?? cropId),
            color: selected ? AppColors.primary : AppColors.soilBrown,
            size: 24,
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Text(
              cropName,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                MandiFormatters.formatPerMann(l10n, pricePerMaund),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              MandiChangeBadge(changePct: changePct),
            ],
          ),
        ],
      ),
    );
  }
}

class _MandiLoadingView extends StatelessWidget {
  const _MandiLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      children: const [
        _SkeletonBox(height: 36),
        SizedBox(height: AppTokens.spaceMd),
        _SkeletonBox(height: 120),
        SizedBox(height: AppTokens.spaceMd),
        _SkeletonBox(height: 140),
        SizedBox(height: AppTokens.spaceMd),
        _SkeletonBox(height: 220),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
      ),
    );
  }
}
