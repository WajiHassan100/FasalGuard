import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/catalog_origin_provider.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../mandi/domain/mandi_rate.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../mandi/presentation/mandi_providers.dart';
import '../../voice/presentation/voice_providers.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/presentation/weather_providers.dart';
import '../domain/plan_pricing.dart';
import 'plan_providers.dart';

/// /about-data: Explains honestly what data is live, cached, sample, or
/// simulated from real provider state (no hard-coded status claims).
class AboutDataScreen extends ConsumerWidget {
  const AboutDataScreen({super.key});

  String _formatDateIso(DateTime instant) {
    final day = KarachiTime.karachiDay(instant);
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '${day.year}-$m-$d';
  }

  String _mandiSourceLabel(MandiRate rate, AppLocalizations l10n) {
    if (rate.isDemo) return l10n.aboutDataSourceSample;
    return switch (rate.source) {
      MandiPriceSource.adminManual => l10n.mandiSourceAdminManual,
      MandiPriceSource.amisImport => l10n.mandiSourceAmisImport,
      MandiPriceSource.demoGenerator => l10n.aboutDataSourceSample,
    };
  }

  String _planStatusLabel(
    AppLocalizations l10n,
    EffectiveUserPlan effective,
    int usedThisMonth,
  ) {
    if (effective.isCloudPro) {
      return l10n.profilePlanProTitle;
    }
    if (effective.isDemoProActive) {
      return l10n.profilePlanProDemoLabel;
    }
    return '${l10n.profilePlanFreeTitle} (${l10n.profilePlanUsageLine(usedThisMonth, PlanPricing.freeMonthlyScanLimit)})';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final weatherAsync = ref.watch(weatherForecastProvider);
    final mandiAsync = ref.watch(mandiRatesDataProvider);
    final catalogOrigin = ref.watch(catalogOriginProvider).overall;
    final treatmentsAsync = ref.watch(catalogTreatmentsProvider);
    final voiceSettings = ref.watch(voiceSettingsProvider);
    final authAccount = ref.watch(authAccountStateProvider);
    final effectivePlan = ref.watch(effectiveUserPlanProvider);
    final scanQuota = ref.watch(scanQuotaProvider);

    return Scaffold(
      appBar: FasalAppBar.light(title: l10n.aboutDataTitle),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          children: [
            StatusBanner(
              key: const ValueKey('about_data_intro_banner'),
              tone: StatusBannerTone.info,
              message: l10n.aboutDataIntro,
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _DataSectionCard(
              key: const ValueKey('about_data_weather_card'),
              icon: Icons.wb_sunny_outlined,
              iconColor: AppColors.primary,
              iconBg: AppColors.primarySoft,
              title: l10n.aboutDataWeatherTitle,
              description: l10n.aboutDataWeatherDesc,
              statusChild: weatherAsync.when(
                data: (forecast) {
                  final timeText = KarachiTime.formatWallClock12h(
                    forecast.fetchedAt,
                  );
                  return StatusBanner(
                    tone: forecast.isFromCache
                        ? StatusBannerTone.caution
                        : StatusBannerTone.good,
                    icon: forecast.isFromCache
                        ? Icons.cloud_off_outlined
                        : Icons.cloud_done_outlined,
                    message: forecast.isFromCache
                        ? l10n.aboutDataWeatherCached(timeText)
                        : l10n.aboutDataWeatherLive(timeText),
                  );
                },
                loading: () => StatusBanner(
                  tone: StatusBannerTone.info,
                  message: l10n.aboutDataWeatherLoading,
                ),
                error: (_, _) => StatusBanner(
                  tone: StatusBannerTone.warning,
                  message: l10n.aboutDataWeatherUnavailable,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _DataSectionCard(
              key: const ValueKey('about_data_mandi_card'),
              icon: Icons.storefront_outlined,
              iconColor: AppColors.soilBrown,
              iconBg: AppColors.soilSoft,
              title: l10n.aboutDataMandiTitle,
              description: l10n.aboutDataMandiDesc,
              statusChild: mandiAsync.when(
                data: (data) {
                  final cropName = data.crop.names.resolve(lang);
                  final cityName = data.city.localizedName(lang);
                  final rate = data.currentRate;
                  if (rate == null) {
                    return StatusBanner(
                      tone: StatusBannerTone.caution,
                      message: l10n.aboutDataMandiNoPrice(cropName, cityName),
                    );
                  }
                  final sourceText = _mandiSourceLabel(rate, l10n);
                  final dateText = _formatDateIso(rate.asOf);
                  final priceText = MandiFormatters.formatPkr(
                    l10n,
                    rate.pricePerMaund,
                  );
                  final hasSampleHistory = data.history?.includesDemo == true;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StatusBanner(
                        tone: rate.isDemo
                            ? StatusBannerTone.caution
                            : StatusBannerTone.good,
                        message: l10n.aboutDataMandiRecorded(
                          cropName,
                          cityName,
                          priceText,
                          dateText,
                          sourceText,
                        ),
                      ),
                      if (hasSampleHistory) ...[
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          l10n.aboutDataMandiSampleHistoryNote,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.soilBrown,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  );
                },
                loading: () => StatusBanner(
                  tone: StatusBannerTone.info,
                  message: l10n.aboutDataMandiLoading,
                ),
                error: (_, _) => StatusBanner(
                  tone: StatusBannerTone.caution,
                  message: l10n.mandiNoPriceRecordedTitle,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _DataSectionCard(
              key: const ValueKey('about_data_catalog_card'),
              icon: Icons.inventory_2_outlined,
              iconColor: AppColors.primaryDark,
              iconBg: AppColors.primarySoft,
              title: l10n.aboutDataCatalogTitle,
              description: l10n.aboutDataCatalogDesc,
              statusChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DataOriginBadge(origin: catalogOrigin),
                  treatmentsAsync.maybeWhen(
                    data: (treatments) {
                      final total = treatments.length;
                      final verified = treatments
                          .where((treatment) => treatment.verified)
                          .length;
                      return Padding(
                        padding: const EdgeInsets.only(top: AppTokens.spaceSm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              key: const ValueKey(
                                'about_data_treatments_count',
                              ),
                              l10n.aboutDataCatalogVerifiedCount(
                                verified,
                                total,
                              ),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                            if (verified < total) ...[
                              const SizedBox(height: 2),
                              Text(
                                l10n.aboutDataCatalogUnverifiedNote,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _DataSectionCard(
              key: const ValueKey('about_data_store_card'),
              icon: Icons.local_shipping_outlined,
              iconColor: AppColors.soilBrown,
              iconBg: AppColors.accentSoft,
              title: l10n.aboutDataStoreTitle,
              description: l10n.aboutDataStoreDesc,
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _DataSectionCard(
              key: const ValueKey('about_data_ai_card'),
              icon: Icons.mic_none_rounded,
              iconColor: AppColors.primary,
              iconBg: AppColors.primarySoft,
              title: l10n.aboutDataAiTitle,
              description: l10n.aboutDataAiDesc,
              statusChild: StatusBanner(
                tone: StatusBannerTone.info,
                message:
                    voiceSettings.voiceQuality.id == 'better_online'
                        ? l10n.aboutDataAiBetterVoiceOn
                        : l10n.aboutDataAiBetterVoiceOff,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _DataSectionCard(
              key: const ValueKey('about_data_account_card'),
              icon: Icons.verified_user_outlined,
              iconColor: AppColors.primary,
              iconBg: AppColors.primarySoft,
              title: l10n.aboutDataAccountTitle,
              description: l10n.aboutDataAccountDesc,
              statusChild: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StatusBanner(
                    tone: authAccount.isGoogleLinked
                        ? StatusBannerTone.good
                        : StatusBannerTone.info,
                    message: authAccount.isGoogleLinked
                        ? l10n.aboutDataAccountGoogle
                        : l10n.aboutDataAccountAnonymous,
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(
                    key: const ValueKey('about_data_plan_line'),
                    l10n.aboutDataStatusPlanLine(
                      _planStatusLabel(
                        l10n,
                        effectivePlan,
                        scanQuota.usedThisMonth,
                      ),
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceLg),
          ],
        ),
      ),
    );
  }
}

class _DataSectionCard extends StatelessWidget {
  const _DataSectionCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.description,
    this.statusChild,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String description;
  final Widget? statusChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: AppTokens.spaceSm + 4),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (statusChild != null) ...[
            const SizedBox(height: AppTokens.spaceSm),
            statusChild!,
          ],
        ],
      ),
    );
  }
}
