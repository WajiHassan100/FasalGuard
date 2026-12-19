import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/data/data_providers.dart';
import '../../../../core/data/data_unavailable.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../mandi/domain/demo_event_controller.dart';
import '../../../mandi/domain/price_alert.dart';
import '../../../mandi/domain/price_alert_evaluator.dart';
import '../../../mandi/presentation/mandi_formatters.dart';
import '../../../notifications/domain/notification_channel_spec.dart';
import '../../../notifications/domain/notification_inbox_item.dart';
import '../../../notifications/domain/notification_service.dart';
import '../../../notifications/presentation/notification_inbox_provider.dart';
import '../../../notifications/presentation/notification_service_providers.dart';
import '../../../profile/domain/crop_type.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../../profile/presentation/farm_profile_provider.dart';
import '../../../scheduler/domain/spray_scheduler_service.dart';
import '../../../scheduler/domain/spray_task.dart';
import '../../../scheduler/presentation/scheduler_formatters.dart';
import '../../../scheduler/presentation/scheduler_providers.dart';
import '../../../weather/domain/demo_weather_controller.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/presentation/weather_providers.dart';

/// Admin-only simulation controls moved out of farmer-facing screens.
///
/// Covers:
/// - In-memory rain overlay + Spray Scheduler reschedule evaluation
/// - In-memory mandi price spike simulation + Price Alert evaluation
/// - Sample test notification dispatch to device + inbox
class AdminDemoControlsSection extends ConsumerStatefulWidget {
  const AdminDemoControlsSection({
    super.key,
    required this.onFeedback,
  });

  final void Function(String message) onFeedback;

  @override
  ConsumerState<AdminDemoControlsSection> createState() =>
      _AdminDemoControlsSectionState();
}

class _AdminDemoControlsSectionState
    extends ConsumerState<AdminDemoControlsSection> {
  DateTime? _selectedSimDay;
  late String _priceCropId;
  late String _priceCityId;
  bool _sendingTest = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(farmProfileProvider);
    _priceCropId = (profile != null && profile.crops.isNotEmpty)
        ? profile.crops.first
        : CropType.wheat.id;
    _priceCityId = (profile != null &&
            PakistanCities.findById(profile.cityId) != null)
        ? profile.cityId
        : PakistanCities.all.first.id;
  }

  DateTime _defaultSimDay(
    WeatherForecast forecast,
    List<SprayTask> tasks,
    DateTime todayDay,
  ) {
    final firstDay = KarachiTime.karachiDay(forecast.daily.first.date);
    final lastDay = KarachiTime.karachiDay(forecast.daily.last.date);

    for (final task in tasks) {
      if (!task.isActiveForAutoReschedule) continue;
      final d = KarachiTime.karachiDay(task.scheduledDate);
      if (!d.isBefore(todayDay) &&
          !d.isBefore(firstDay) &&
          !d.isAfter(lastDay)) {
        return d;
      }
    }
    if (forecast.daily.length > 1) {
      return KarachiTime.karachiDay(forecast.daily[1].date);
    }
    return firstDay;
  }

  Future<void> _simulateRain(
    WeatherForecast forecast,
    DateTime targetDate,
  ) async {
    final l10n = context.l10n;
    final lang = ref.read(localeControllerProvider);

    ref.read(demoWeatherControllerProvider.notifier).simulateRain(targetDate);
    final events = await ref
        .read(spraySchedulerServiceProvider)
        .evaluateReschedules();
    if (!mounted) return;

    final dateLabel = SchedulerFormatters.shortDateWithWeekday(
      targetDate,
      lang,
      l10n,
    );
    widget.onFeedback(l10n.schedulerSimulatedSnack(dateLabel, events.length));
  }

  Future<void> _resetRainSimulation() async {
    final l10n = context.l10n;
    ref.read(demoWeatherControllerProvider.notifier).clear();
    await ref.read(spraySchedulerServiceProvider).evaluateReschedules();
    if (!mounted) return;
    widget.onFeedback(l10n.adminDemoRainClearedSnack);
  }

  Future<void> _simulatePriceHit() async {
    final l10n = context.l10n;
    final lang = ref.read(localeControllerProvider);
    final alerts = ref.read(priceAlertsProvider);

    var targetPrice = 0;
    for (final alert in alerts) {
      if (alert.cropId == _priceCropId &&
          alert.cityId == _priceCityId &&
          alert.status == PriceAlertStatus.active) {
        targetPrice = alert.targetPrice;
        break;
      }
    }
    if (targetPrice <= 0) {
      try {
        final rate = await ref
            .read(mandiRepositoryProvider)
            .getCurrentPrice(_priceCropId, _priceCityId);
        targetPrice = (rate.pricePerMaund * 1.08).round();
      } on DataUnavailable {
        targetPrice = 4000;
      }
    }
    if (targetPrice <= 0) targetPrice = 4000;

    ref.read(demoEventControllerProvider.notifier).simulatePriceHit(
          cropId: _priceCropId,
          cityId: _priceCityId,
          targetPrice: targetPrice,
        );
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
    if (!mounted) return;

    final cropName = MandiFormatters.fallbackCropName(
      _priceCropId,
      l10n,
      lang,
    );
    final cityName =
        PakistanCities.findById(_priceCityId)?.localizedName(lang) ??
            _priceCityId;
    widget.onFeedback(l10n.adminDemoPriceAppliedSnack(cropName, cityName));
  }

  Future<void> _resetPriceSimulation() async {
    final l10n = context.l10n;
    ref.read(demoEventControllerProvider.notifier).clear();
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
    if (!mounted) return;
    widget.onFeedback(l10n.adminDemoPriceClearedSnack);
  }

  Future<void> _sendTestNotification() async {
    if (_sendingTest) return;
    setState(() => _sendingTest = true);
    try {
      final l10n = context.l10n;
      final service = ref.read(notificationServiceProvider);
      final language = ref.read(localeControllerProvider);
      final nowUtc = ref.read(notificationNowProvider)().toUtc();

      await service.initialize();
      await syncLocalizedNotificationChannels(service, language);

      final notificationId =
          900000 + (nowUtc.millisecondsSinceEpoch % 100000);
      await service.showNow(
        NotificationDispatchRequest(
          id: notificationId,
          channelId: NotificationChannelIds.sprayReminders,
          channelName: l10n.notificationsChannelSprayName,
          channelDescription: l10n.notificationsChannelSprayDesc,
          title: l10n.notificationsTestTitle,
          body: l10n.notificationsTestBody,
          payload: AppRoutes.notifications,
        ),
      );

      await ref.read(notificationInboxProvider.notifier).addItem(
            NotificationInboxItem(
              id: 'test_${nowUtc.microsecondsSinceEpoch}',
              type: NotificationInboxType.test,
              title: l10n.notificationsTestTitle,
              body: l10n.notificationsTestBody,
              payload: AppRoutes.notifications,
              createdAt: nowUtc,
            ),
          );

      if (!mounted) return;
      widget.onFeedback(l10n.notificationsTestSentSnack);
    } finally {
      if (mounted) {
        setState(() => _sendingTest = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lang = ref.watch(localeControllerProvider);
    final weatherAsync = ref.watch(weatherForecastProvider);
    final rainSimState = ref.watch(demoWeatherControllerProvider);
    final priceSimActive = ref.watch(hasActivePriceSimulationProvider);
    final tasks = ref.watch(sprayTasksProvider);
    final todayDay = KarachiTime.karachiDay(ref.watch(schedulerNowProvider)());

    return Column(
      key: const ValueKey('admin_demo_controls_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.adminDemoControlsTitle),
        const SizedBox(height: AppTokens.spaceXs),
        Text(
          l10n.adminDemoControlsSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppTokens.spaceSm),

        // 1. Rain simulation card
        AppCard(
          borderColor: AppColors.accent.withValues(alpha: 0.7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.adminDemoRainTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (rainSimState.isActive)
                    Container(
                      key: const ValueKey('scheduler_sim_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceSm,
                        vertical: AppTokens.spaceXs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(
                          AppTokens.pillRadius,
                        ),
                        border: Border.all(color: AppColors.accent),
                      ),
                      child: Text(
                        l10n.schedulerSimulatedTag,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.soilBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminDemoRainBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              weatherAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => StatusBanner(
                  tone: StatusBannerTone.caution,
                  message: l10n.adminDemoRainNoForecast,
                ),
                data: (forecast) {
                  if (forecast.daily.isEmpty) {
                    return StatusBanner(
                      tone: StatusBannerTone.caution,
                      message: l10n.adminDemoRainNoForecast,
                    );
                  }
                  final simDayCandidate = _selectedSimDay != null &&
                          forecast.daily.any(
                            (d) =>
                                KarachiTime.karachiDay(d.date) ==
                                _selectedSimDay,
                          )
                      ? _selectedSimDay!
                      : _defaultSimDay(forecast, tasks, todayDay);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<DateTime>(
                        key: const ValueKey('scheduler_sim_date_dropdown'),
                        initialValue: simDayCandidate,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.schedulerDemoPickDateLabel,
                          prefixIcon: const Icon(
                            Icons.umbrella_rounded,
                            color: AppColors.rainBlue,
                          ),
                        ),
                        items: [
                          for (final d in forecast.daily.take(7))
                            DropdownMenuItem<DateTime>(
                              value: KarachiTime.karachiDay(d.date),
                              child: Text(
                                SchedulerFormatters.shortDateWithWeekday(
                                  d.date,
                                  lang,
                                  l10n,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedSimDay = val);
                          }
                        },
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      SecondaryButton(
                        key: const ValueKey('scheduler_sim_rain_button'),
                        icon: Icons.cloudy_snowing,
                        label: l10n.schedulerSimulateRainCta,
                        onPressed: () =>
                            _simulateRain(forecast, simDayCandidate),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      SizedBox(
                        height: AppTokens.touchTargetMin,
                        child: TextButton.icon(
                          key: const ValueKey('scheduler_reset_sim_button'),
                          onPressed:
                              rainSimState.isActive ? _resetRainSimulation : null,
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: Text(l10n.schedulerResetRainCta),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),

        // 2. Price hit simulation card
        AppCard(
          borderColor: AppColors.accent.withValues(alpha: 0.7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.adminDemoPriceTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (priceSimActive)
                    Container(
                      key: const ValueKey('admin_demo_price_sim_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceSm,
                        vertical: AppTokens.spaceXs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(
                          AppTokens.pillRadius,
                        ),
                        border: Border.all(color: AppColors.accent),
                      ),
                      child: Text(
                        l10n.schedulerSimulatedTag,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.soilBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminDemoPriceBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<String>(
                key: const ValueKey('admin_demo_price_crop_dropdown'),
                initialValue: _priceCropId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.mandiCropLabel,
                ),
                items: [
                  for (final crop in CropType.values)
                    DropdownMenuItem<String>(
                      value: crop.id,
                      child: Text(
                        MandiFormatters.fallbackCropName(crop.id, l10n, lang),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _priceCropId = val);
                },
              ),
              const SizedBox(height: AppTokens.spaceSm),
              DropdownButtonFormField<String>(
                key: const ValueKey('admin_demo_price_city_dropdown'),
                initialValue: _priceCityId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.cityLabel,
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
                onChanged: (val) {
                  if (val != null) setState(() => _priceCityId = val);
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              SecondaryButton(
                key: const ValueKey('simulate_price_hit_button'),
                icon: Icons.bolt_rounded,
                label: l10n.sellSimulatePriceHitCta,
                onPressed: _simulatePriceHit,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                height: AppTokens.touchTargetMin,
                child: TextButton.icon(
                  key: const ValueKey('reset_simulation_button'),
                  onPressed: priceSimActive ? _resetPriceSimulation : null,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(l10n.sellResetSimulationCta),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),

        // 3. Test notification card
        AppCard(
          borderColor: AppColors.accent.withValues(alpha: 0.7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.adminDemoNotifTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminDemoNotifBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              PrimaryButton(
                key: const ValueKey('notifications_send_test_button'),
                label: l10n.notificationsSendTestButton,
                icon: Icons.notifications_active_outlined,
                isLoading: _sendingTest,
                onPressed: _sendingTest ? null : _sendTestNotification,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
