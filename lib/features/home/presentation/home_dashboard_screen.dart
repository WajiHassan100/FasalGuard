import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../account/presentation/account_providers.dart';
import '../../auth/presentation/auth_session_provider.dart';
import '../../admin/presentation/admin_providers.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../notifications/presentation/notification_inbox_provider.dart';
import '../../onboarding/presentation/onboarding_providers.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../../weather/domain/demo_weather_controller.dart';
import '../../weather/presentation/weather_date_formatter.dart';
import '../../weather/presentation/weather_providers.dart';
import 'widgets/alert_card.dart';
import 'widgets/forecast_day_chip.dart';
import 'widgets/my_crops_section.dart';
import 'widgets/quick_action_tile.dart';
import 'widgets/weather_hero_card.dart';
import 'widgets/weather_state_cards.dart';

/// Screen 5: Farmer Home Dashboard displaying live weather, crops, alerts, and quick actions.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeLanguage = ref.watch(localeControllerProvider);
    final profile = ref.watch(farmProfileProvider);
    final weatherAsync = ref.watch(effectiveWeatherForecastProvider);
    final spraySuitability = ref.watch(todaySprayProvider);
    final rainAlerts = ref.watch(rainAlertsProvider);
    final triggeredPriceAlerts = ref.watch(triggeredAlertsProvider);
    final recentRescheduleEvents = ref.watch(recentRescheduleEventsProvider);
    final weatherSimState = ref.watch(demoWeatherControllerProvider);
    final cropStatuses = ref.watch(cropStatusMapProvider);
    final diseasesById = ref.watch(cropDoctorDiseaseMapProvider);
    final isAdmin = ref.watch(isAdminProvider).asData?.value ?? false;
    final accountState = ref.watch(authAccountStateProvider);
    final isAccountBannerDismissed = ref.watch(accountBannerDismissedProvider);

    final firstName = _firstNameOf(profile?.fullName ?? '');
    final cityName = profile != null
        ? (PakistanCities.findById(profile.cityId)?.localizedName(
              activeLanguage,
            ) ??
            profile.cityId)
        : '';
    final avatarInitial =
        firstName.isNotEmpty ? firstName.characters.first.toUpperCase() : 'F';
    final headerDate = WeatherDateFormatter.formatHeaderDate(
      weatherAsync.asData?.value.daily.firstOrNull?.date ?? DateTime.now(),
      activeLanguage,
      l10n,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.read(weatherForecastProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppColors.weatherClearGradient,
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceLg,
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.greetingFirstName(firstName),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 17,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    cityName.isEmpty
                                        ? headerDate
                                        : '$cityName • $headerDate',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontSize: 15,
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceXs),
                      Builder(
                        builder: (context) {
                          final unreadCount = ref.watch(
                            unreadNotificationCountProvider,
                          );
                          return IconButton(
                            key: const ValueKey('home_notification_bell'),
                            onPressed: () =>
                                context.push(AppRoutes.notifications),
                            constraints: const BoxConstraints(
                              minWidth: AppTokens.touchTargetMin,
                              minHeight: AppTokens.touchTargetMin,
                            ),
                            icon: Badge.count(
                              key: const ValueKey(
                                'home_notification_unread_badge',
                              ),
                              count: unreadCount,
                              isLabelVisible: unreadCount > 0,
                              backgroundColor: AppColors.warningRed,
                              textColor: Colors.white,
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: AppTokens.spaceXs),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('home_account_avatar_button'),
                          customBorder: const CircleBorder(),
                          onTap: () => context.push(AppRoutes.account),
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primarySoft,
                            child: Text(
                              avatarInitial,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    weatherAsync.when(
                      loading: () => const WeatherLoadingSkeleton(),
                      error: (error, _) => WeatherErrorCard(
                        error: error,
                        onRetry: () => ref
                            .read(weatherForecastProvider.notifier)
                            .refresh(),
                      ),
                      data: (forecast) {
                        final fiveDays = forecast.daily.take(5).toList();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            WeatherHeroCard(
                              forecast: forecast,
                              spraySuitability: spraySuitability,
                              activeLanguage: activeLanguage,
                            ),
                            const SizedBox(height: AppTokens.spaceLg),
                            SectionHeader(title: l10n.fiveDayForecastTitle),
                            const SizedBox(height: AppTokens.spaceSm),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0;
                                        i < fiveDays.length;
                                        i++) ...[
                                      ForecastDayChip(
                                        day: fiveDays[i],
                                        isToday: i == 0,
                                        activeLanguage: activeLanguage,
                                      ),
                                      if (i < fiveDays.length - 1)
                                        const SizedBox(width: 10),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (accountState.isAnonymous && !isAccountBannerDismissed) ...[
                      const SizedBox(height: AppTokens.spaceMd),
                      _HomeAccountLinkBanner(
                        onSignIn: () => context.push(AppRoutes.account),
                        onDismiss: () => ref
                            .read(accountBannerDismissedProvider.notifier)
                            .dismissFor7Days(),
                      ),
                    ],
                    if (profile != null && profile.crops.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      SectionHeader(title: l10n.myCropsTitle),
                      const SizedBox(height: AppTokens.spaceSm),
                      MyCropsStrip(
                        cropIds: profile.crops,
                        cropStatuses: cropStatuses,
                        diseasesById: diseasesById,
                        activeLanguage: activeLanguage,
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
                    if (weatherAsync.hasValue ||
                        triggeredPriceAlerts.isNotEmpty ||
                        recentRescheduleEvents.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      SectionHeader(title: l10n.agentAlertsTitle),
                      const SizedBox(height: AppTokens.spaceSm),
                      if (rainAlerts.isEmpty &&
                          triggeredPriceAlerts.isEmpty &&
                          recentRescheduleEvents.isEmpty)
                        AlertCard.empty(activeLanguage: activeLanguage)
                      else ...[
                        for (var i = 0; i < recentRescheduleEvents.length; i++) ...[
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
                        for (var i = 0; i < triggeredPriceAlerts.length; i++) ...[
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
                    const SizedBox(height: AppTokens.spaceLg),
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: QuickActionTile(
                              key: const ValueKey('quick_mandi_rates'),
                              label: l10n.actionMandiRates,
                              icon: Icons.trending_up_rounded,
                              accentColor: AppColors.accent,
                              onTap: () => context.go(AppRoutes.mandi),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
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
                          const SizedBox(width: 12),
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
                    if (isAdmin) ...[
                      const SizedBox(height: AppTokens.spaceLg),
                      AppCard(
                        key: const ValueKey('home_admin_tools_tile'),
                        borderColor: AppColors.primary.withValues(alpha: 0.45),
                        onTap: () => context.push(AppRoutes.admin),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.chipRadius,
                                ),
                              ),
                              child: const Icon(
                                Icons.admin_panel_settings_outlined,
                                color: AppColors.primary,
                              ),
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
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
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

    return AppCard(
      key: const ValueKey('home_account_link_banner'),
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceXs,
        AppTokens.spaceSm,
      ),
      borderColor: AppColors.accent.withValues(alpha: 0.65),
      backgroundColor: AppColors.accentSoft.withValues(alpha: 0.35),
      onTap: onSignIn,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppTokens.chipRadius),
            ),
            child: const Icon(
              Icons.cloud_upload_outlined,
              size: 20,
              color: AppColors.soilBrown,
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('home_account_banner_dismiss'),
            tooltip: l10n.homeAccountBannerDismissTooltip,
            onPressed: onDismiss,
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
