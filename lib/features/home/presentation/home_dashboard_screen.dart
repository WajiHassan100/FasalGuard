import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../account/presentation/account_providers.dart';
import '../../admin/presentation/admin_providers.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../mandi/presentation/mandi_providers.dart';
import '../../notifications/presentation/notification_inbox_provider.dart';
import '../../onboarding/presentation/onboarding_providers.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../profile/presentation/widgets/edit_farm_profile_sheet.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../../weather/domain/demo_weather_controller.dart';
import '../../weather/domain/spray_advisor.dart';
import '../../weather/domain/weather_forecast.dart';
import '../../weather/presentation/weather_providers.dart';
import 'home_providers.dart';
import 'widgets/alert_card.dart';
import 'widgets/forecast_day_chip.dart';
import 'widgets/home_header.dart';
import 'widgets/home_mandi_snapshot.dart';
import 'widgets/my_crops_section.dart';
import 'widgets/quick_action_tile.dart';
import 'widgets/todays_focus_card.dart';
import 'widgets/weather_hero_card.dart';
import 'widgets/weather_state_cards.dart';

/// Screen 5: Restyled Farmer Home Dashboard with illustrated weather hero,
/// Today's focus card, balanced quick actions, forecast strip, crop cards,
/// mandi sparkline snapshot, and alerts.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  String _firstNameOf(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  Future<void> _resetOnboarding(BuildContext context, WidgetRef ref) async {
    await ref.read(authSessionProvider.notifier).clearSession();
    await ref.read(farmProfileProvider.notifier).clearProfile();
    await ref.read(languageChosenProvider.notifier).reset();
    if (context.mounted) {
      context.go(AppRoutes.language);
    }
  }

  Future<void> _onRefresh(WidgetRef ref, String mainCropId, String mainCityId) {
    ref.invalidate(
      mandiAdvisorDataProvider((cropId: mainCropId, cityId: mainCityId)),
    );
    return ref.read(weatherForecastProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeLanguage = ref.watch(localeControllerProvider);
    final now = ref.watch(homeNowProvider)();
    final profile = ref.watch(farmProfileProvider);
    final weatherAsync = ref.watch(effectiveWeatherForecastProvider);
    final spraySuitability = ref.watch(todaySprayProvider);
    final rainAlerts = ref.watch(rainAlertsProvider);
    final triggeredPriceAlerts = ref.watch(triggeredAlertsProvider);
    final sprayTasks = ref.watch(sprayTasksProvider);
    final recentRescheduleEvents = ref.watch(recentRescheduleEventsProvider);
    final weatherSimState = ref.watch(demoWeatherControllerProvider);
    final cropStatuses = ref.watch(cropStatusMapProvider);
    final diseasesById = ref.watch(cropDoctorDiseaseMapProvider);
    final isAdmin = ref.watch(isAdminProvider).asData?.value ?? false;
    final accountState = ref.watch(authAccountStateProvider);
    final isAccountBannerDismissed = ref.watch(accountBannerDismissedProvider);
    final unreadNotifications = ref.watch(unreadNotificationCountProvider);

    final firstName = _firstNameOf(profile?.fullName ?? '');
    final mainCityId = (profile != null &&
            PakistanCities.findById(profile.cityId) != null)
        ? profile.cityId
        : PakistanCities.all.first.id;
    final mainCropId = (profile != null && profile.crops.isNotEmpty)
        ? profile.crops.first
        : CropType.wheat.id;
    final cityName = profile != null
        ? (PakistanCities.findById(profile.cityId)?.localizedName(
              activeLanguage,
            ) ??
            profile.cityId)
        : '';

    final headerDate = weatherAsync.asData?.value.daily.firstOrNull?.date ?? now;
    final forecastValue = weatherAsync.asData?.value;
    final isTodayWeatherSimulated =
        forecastValue != null &&
        forecastValue.daily.isNotEmpty &&
        forecastValue.daily.first.isSimulated;

    final focusItem = resolveTodaysFocus(
      now: now,
      triggeredPriceAlerts: triggeredPriceAlerts,
      sprayTasks: sprayTasks,
      recentRescheduleEvents: recentRescheduleEvents,
      spraySuitability: spraySuitability,
      rainAlerts: rainAlerts,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.card,
        displacement: 44,
        onRefresh: () => _onRefresh(ref, mainCropId, mainCityId),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Flowing emerald gradient framing Header into Hero edge
              Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 220,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primaryDark,
                            AppColors.primary.withValues(alpha: 0.92),
                            AppColors.background,
                          ],
                          stops: const [0.0, 0.56, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HomeHeader(
                        firstName: firstName,
                        cityName: cityName,
                        date: headerDate,
                        now: now,
                        unreadNotifications: unreadNotifications,
                        activeLanguage: activeLanguage,
                        onNotificationTap: () =>
                            context.push(AppRoutes.notifications),
                        onAvatarTap: () => context.go(AppRoutes.profile),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppTokens.spaceMd,
                          0,
                          AppTokens.spaceMd,
                          AppTokens.spaceMd,
                        ),
                        child: weatherAsync.when(
                          loading: () => const WeatherLoadingSkeleton(),
                          error: (error, _) => WeatherErrorCard(
                            error: error,
                            onRetry: () => ref
                                .read(weatherForecastProvider.notifier)
                                .refresh(),
                          ),
                          data: (forecast) => WeatherHeroCard(
                            forecast: forecast,
                            spraySuitability: spraySuitability,
                            activeLanguage: activeLanguage,
                            currentTime: now,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceMd,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (accountState.isAnonymous &&
                        !isAccountBannerDismissed) ...[
                      _HomeAccountLinkBanner(
                        onSignIn: () => context.push(AppRoutes.account),
                        onDismiss: () => ref
                            .read(accountBannerDismissedProvider.notifier)
                            .dismissFor7Days(),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                    ],

                    StaggeredEntrance(
                      index: 1,
                      child: TodaysFocusCard(
                        item: focusItem,
                        activeLanguage: activeLanguage,
                        isWeatherSimulated: isTodayWeatherSimulated,
                        onTap: () {
                          final route = focusItem.destinationRoute;
                          if (route == AppRoutes.cropDoctor ||
                              route == AppRoutes.mandi) {
                            context.go(route);
                          } else {
                            context.push(route);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceLg),

                    StaggeredEntrance(
                      index: 2,
                      child: _QuickActionsSection(l10n: l10n),
                    ),

                    if (forecastValue != null &&
                        forecastValue.daily.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      StaggeredEntrance(
                        index: 3,
                        child: _FiveDayForecastSection(
                          forecast: forecastValue,
                          activeLanguage: activeLanguage,
                        ),
                      ),
                    ],

                    const SizedBox(height: AppTokens.spaceLg),
                    StaggeredEntrance(
                      index: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: l10n.myCropsTitle,
                            actionLabel: (profile != null &&
                                    profile.crops.isNotEmpty)
                                ? l10n.profileEditProfileCta
                                : null,
                            onAction: (profile != null &&
                                    profile.crops.isNotEmpty)
                                ? () => showEditFarmProfileSheet(
                                      context,
                                      initialProfile: profile,
                                    )
                                : null,
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          MyCropsStrip(
                            cropIds: profile?.crops ?? const <String>[],
                            cropStatuses: cropStatuses,
                            diseasesById: diseasesById,
                            sprayTasks: sprayTasks,
                            activeLanguage: activeLanguage,
                            onAddCropsTap: () => showEditFarmProfileSheet(
                              context,
                              initialProfile: profile,
                            ),
                            onCropTap: (cropId, latestScan) {
                              if (latestScan != null) {
                                context.push(
                                  AppRoutes.cropDoctorResultPath(latestScan.id),
                                );
                              } else {
                                context.go(AppRoutes.cropDoctor);
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppTokens.spaceLg),
                    StaggeredEntrance(
                      index: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: l10n.homeMandiSnapshotTitle,
                            actionLabel: l10n.homeSeeAllAction,
                            onAction: () => context.go(AppRoutes.mandi),
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          HomeMandiSnapshot(
                            cropId: mainCropId,
                            cityId: mainCityId,
                            activeLanguage: activeLanguage,
                            onOpenAdvisor: () => context.push(
                              AppRoutes.mandiAdvisorPath(
                                cropId: mainCropId,
                                cityId: mainCityId,
                              ),
                            ),
                            onOpenMandi: () => context.go(AppRoutes.mandi),
                          ),
                        ],
                      ),
                    ),

                    if (weatherAsync.hasValue ||
                        triggeredPriceAlerts.isNotEmpty ||
                        recentRescheduleEvents.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      StaggeredEntrance(
                        index: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionHeader(title: l10n.agentAlertsTitle),
                            const SizedBox(height: AppTokens.spaceSm),
                            if (rainAlerts.isEmpty &&
                                triggeredPriceAlerts.isEmpty &&
                                recentRescheduleEvents.isEmpty)
                              AlertCard.empty(activeLanguage: activeLanguage)
                            else ...[
                              for (var i = 0;
                                  i < recentRescheduleEvents.length;
                                  i++) ...[
                                AlertCard.reschedule(
                                  rescheduleEvent: recentRescheduleEvents[i],
                                  cropName: MandiFormatters.fallbackCropName(
                                    recentRescheduleEvents[i].cropId,
                                    l10n,
                                    activeLanguage,
                                  ),
                                  activeLanguage: activeLanguage,
                                  onView: () => context.push(
                                    AppRoutes.schedulerPath(
                                      taskId: recentRescheduleEvents[i].taskId,
                                    ),
                                  ),
                                ),
                                if (i < recentRescheduleEvents.length - 1 ||
                                    triggeredPriceAlerts.isNotEmpty ||
                                    rainAlerts.isNotEmpty)
                                  const SizedBox(height: AppTokens.spaceSm),
                              ],
                              for (var i = 0;
                                  i < triggeredPriceAlerts.length;
                                  i++) ...[
                                AlertCard.price(
                                  priceAlert: triggeredPriceAlerts[i],
                                  cropName: MandiFormatters.fallbackCropName(
                                    triggeredPriceAlerts[i].cropId,
                                    l10n,
                                    activeLanguage,
                                  ),
                                  cityName:
                                      PakistanCities.findById(
                                        triggeredPriceAlerts[i].cityId,
                                      )?.localizedName(activeLanguage) ??
                                      triggeredPriceAlerts[i].cityId,
                                  activeLanguage: activeLanguage,
                                  onView: () => context.push(
                                    AppRoutes.mandiAdvisorPath(
                                      cropId: triggeredPriceAlerts[i].cropId,
                                      cityId: triggeredPriceAlerts[i].cityId,
                                    ),
                                  ),
                                ),
                                if (i < triggeredPriceAlerts.length - 1 ||
                                    rainAlerts.isNotEmpty)
                                  const SizedBox(height: AppTokens.spaceSm),
                              ],
                              for (var i = 0; i < rainAlerts.length; i++) ...[
                                AlertCard.rain(
                                  alert: rainAlerts[i],
                                  activeLanguage: activeLanguage,
                                  isSimulated: weatherSimState.isSimulatedDay(
                                    rainAlerts[i].date,
                                  ),
                                ),
                                if (i < rainAlerts.length - 1)
                                  const SizedBox(height: AppTokens.spaceSm),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ],

                    if (isAdmin) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      AppCard.tinted(
                        key: const ValueKey('home_admin_tools_tile'),
                        borderColor: AppColors.primary.withValues(alpha: 0.45),
                        onTap: () => context.push(AppRoutes.admin),
                        child: Row(
                          children: [
                            const IconBadge(
                              icon: Icons.admin_panel_settings_outlined,
                              color: AppColors.primary,
                              backgroundColor: AppColors.primarySoft,
                              size: IconBadgeSize.md,
                            ),
                            const SizedBox(width: AppTokens.spaceMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.homeAdminToolsTitle,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.homeAdminToolsSubtitle,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (kDebugMode) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceSm,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey('reset_onboarding_btn'),
                            onPressed: () => _resetOnboarding(context, ref),
                            icon: const Icon(Icons.restart_alt_rounded),
                            label: Text(l10n.resetOnboardingLabel),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('debug_data_btn'),
                            onPressed: () => context.push(AppRoutes.debugData),
                            icon: const Icon(Icons.dataset_outlined),
                            label: const Text('Debug seed data'),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('debug_agent_btn'),
                            onPressed: () => context.push(AppRoutes.debugAgent),
                            icon: const Icon(Icons.smart_toy_outlined),
                            label: const Text('Debug agent console'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.quickActionsTitle),
        const SizedBox(height: AppTokens.spaceSm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: QuickActionTile(
                  key: const ValueKey('quick_scan_leaf'),
                  label: l10n.actionScanLeaf,
                  icon: Icons.center_focus_strong_rounded,
                  accentColor: AppColors.primary,
                  onTap: () => context.go(AppRoutes.cropDoctor),
                ),
              ),
              const SizedBox(width: AppTokens.spaceSmMd),
              Expanded(
                child: QuickActionTile(
                  key: const ValueKey('quick_mandi_rates'),
                  label: l10n.actionMandiRates,
                  icon: Icons.trending_up_rounded,
                  accentColor: AppColors.accentDark,
                  onTap: () => context.go(AppRoutes.mandi),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmMd),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: QuickActionTile(
                  key: const ValueKey('quick_spray_schedule'),
                  label: l10n.actionSpraySchedule,
                  icon: Icons.calendar_month_rounded,
                  accentColor: AppColors.soilBrown,
                  onTap: () => context.push(AppRoutes.scheduler),
                ),
              ),
              const SizedBox(width: AppTokens.spaceSmMd),
              Expanded(
                child: QuickActionTile(
                  key: const ValueKey('quick_voice_assistant'),
                  label: l10n.actionVoiceAssistant,
                  icon: Icons.mic_rounded,
                  accentColor: AppColors.primaryDark,
                  onTap: () => context.push(AppRoutes.voice),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmMd),
        QuickActionTile(
          key: const ValueKey('quick_store'),
          label: l10n.homeQuickStore,
          icon: Icons.storefront_rounded,
          accentColor: AppColors.primary,
          horizontal: true,
          onTap: () => context.go(AppRoutes.store),
        ),
      ],
    );
  }
}

class _FiveDayForecastSection extends StatelessWidget {
  const _FiveDayForecastSection({
    required this.forecast,
    required this.activeLanguage,
  });

  final WeatherForecast forecast;
  final AppLanguage activeLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fiveDays = forecast.daily.take(5).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.fiveDayForecastTitle),
        const SizedBox(height: AppTokens.spaceSm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < fiveDays.length; i++) ...[
                  ForecastDayChip(
                    day: fiveDays[i],
                    isToday: i == 0,
                    activeLanguage: activeLanguage,
                    sprayLevel:
                        SprayAdvisor.evaluateDay(forecast, fiveDays[i].date)
                            .level,
                  ),
                  if (i < fiveDays.length - 1) const SizedBox(width: 10),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeAccountLinkBanner extends StatelessWidget {
  const _HomeAccountLinkBanner({
    required this.onSignIn,
    required this.onDismiss,
  });

  final VoidCallback onSignIn;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AppCard.tinted(
      key: const ValueKey('home_account_link_banner'),
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceXs,
        AppTokens.spaceSm,
      ),
      borderColor: AppColors.accent.withValues(alpha: 0.65),
      backgroundColor: AppColors.accentSoft.withValues(alpha: 0.45),
      onTap: onSignIn,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const IconBadge(
            icon: Icons.cloud_upload_outlined,
            color: AppColors.soilBrown,
            backgroundColor: AppColors.accentSoft,
            size: IconBadgeSize.sm,
          ),
          const SizedBox(width: AppTokens.spaceSmMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeAccountBannerSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.homeAccountBannerCta,
                  key: const ValueKey('home_account_banner_cta'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('home_account_banner_dismiss'),
            tooltip: l10n.homeAccountBannerDismissTooltip,
            onPressed: onDismiss,
            constraints: const BoxConstraints(
              minWidth: AppTokens.touchTargetMin,
              minHeight: AppTokens.touchTargetMin,
            ),
            icon: const Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
