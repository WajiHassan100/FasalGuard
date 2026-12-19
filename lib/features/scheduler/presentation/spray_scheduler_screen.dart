import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_providers.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../crops/domain/crop.dart';
import '../../diseases/domain/disease.dart';
import '../../mandi/presentation/mandi_providers.dart';
import '../../notifications/presentation/notification_permission_prompt.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../weather/domain/demo_weather_controller.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/domain/spray_advisor.dart';
import '../../weather/domain/weather_forecast.dart';
import '../../weather/presentation/weather_providers.dart';
import '../domain/spray_scheduler_service.dart';
import '../domain/spray_task.dart';
import 'scheduler_formatters.dart';
import 'scheduler_providers.dart';
import 'widgets/scheduler_sheets.dart';
import 'widgets/spray_task_card.dart';
import 'widgets/week_calendar_strip.dart';

final _allDiseasesCatalogProvider = FutureProvider<List<Disease>>((ref) async {
  final crops = await ref.watch(allCropsCatalogProvider.future);
  final diseaseRepo = ref.watch(diseaseRepositoryProvider);
  final results = <Disease>[];
  for (final crop in crops) {
    final list = await diseaseRepo.getByCrop(crop.id);
    results.addAll(list);
  }
  return List<Disease>.unmodifiable(results);
}, retry: (_, _) => null);

/// Screen 8: Smart Spray Scheduler with 7-day weather calendar,
/// weather-aware auto-reschedule, dosage calculation, and demo rain trigger.
class SpraySchedulerScreen extends ConsumerStatefulWidget {
  const SpraySchedulerScreen({super.key, this.highlightedTaskId});

  final String? highlightedTaskId;

  @override
  ConsumerState<SpraySchedulerScreen> createState() =>
      _SpraySchedulerScreenState();
}

class _SpraySchedulerScreenState extends ConsumerState<SpraySchedulerScreen> {
  DateTime? _selectedDay;
  DateTime? _selectedSimDay;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(spraySchedulerServiceProvider).evaluateReschedules();
    });
  }

  DateTime _resolveSelectedDay(WeatherForecast forecast) {
    final current = _selectedDay;
    if (current != null &&
        forecast.daily.any(
          (d) => KarachiTime.karachiDay(d.date) == current,
        )) {
      return current;
    }
    final highlighted = widget.highlightedTaskId;
    if (highlighted != null) {
      for (final task in ref.read(sprayTasksProvider)) {
        if (task.id == highlighted) {
          final taskDay = KarachiTime.karachiDay(task.scheduledDate);
          if (forecast.daily.any(
            (d) => KarachiTime.karachiDay(d.date) == taskDay,
          )) {
            return taskDay;
          }
        }
      }
    }
    return KarachiTime.karachiDay(forecast.daily.first.date);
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

    setState(() {
      _selectedDay = KarachiTime.karachiDay(targetDate);
    });

    final dateLabel = SchedulerFormatters.shortDateWithWeekday(
      targetDate,
      lang,
      l10n,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.schedulerSimulatedSnack(dateLabel, events.length)),
        ),
      );
  }

  Future<void> _resetSimulation() async {
    ref.read(demoWeatherControllerProvider.notifier).clear();
    await ref.read(spraySchedulerServiceProvider).evaluateReschedules();
  }

  Future<void> _cancelWithUndo(SprayTask task) async {
    final l10n = context.l10n;
    await ref.read(sprayTasksProvider.notifier).cancelTask(task.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.schedulerTaskCancelledSnack),
          action: SnackBarAction(
            label: l10n.cartUndo,
            onPressed: () {
              ref.read(sprayTasksProvider.notifier).restoreTask(task);
            },
          ),
        ),
      );
  }

  Future<void> _deleteWithUndo(SprayTask task) async {
    final l10n = context.l10n;
    await ref.read(sprayTasksProvider.notifier).deleteTask(task.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.schedulerTaskRemovedSnack),
          action: SnackBarAction(
            label: l10n.cartUndo,
            onPressed: () {
              ref.read(sprayTasksProvider.notifier).restoreTask(task);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final profile = ref.watch(farmProfileProvider);
    final weatherAsync = ref.watch(effectiveWeatherForecastProvider);
    final tasks = ref.watch(sprayTasksProvider);
    final cropsAsync = ref.watch(allCropsCatalogProvider);
    final diseasesAsync = ref.watch(_allDiseasesCatalogProvider);
    final simState = ref.watch(demoWeatherControllerProvider);
    final crops = cropsAsync.asData?.value ?? const <Crop>[];
    final diseases = diseasesAsync.asData?.value ?? const <Disease>[];

    final cityName = profile != null
        ? (PakistanCities.findById(profile.cityId)?.localizedName(lang) ??
              profile.cityId)
        : '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(
        title: l10n.schedulerTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.home);
          }
        },
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await ref.read(weatherForecastProvider.notifier).refresh();
          await ref.read(spraySchedulerServiceProvider).evaluateReschedules();
        },
        child: weatherAsync.when(
          loading: () => const _SchedulerLoadingView(),
          error: (_, _) => ListView(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            children: [
              ErrorStateCard(
                message: l10n.schedulerLoadError,
                retryLabel: l10n.retryLabel,
                onRetry: () =>
                    ref.read(weatherForecastProvider.notifier).refresh(),
              ),
            ],
          ),
          data: (forecast) {
            final todayDay = KarachiTime.karachiDay(
              ref.watch(schedulerNowProvider)(),
            );
            final selectedDay = _resolveSelectedDay(forecast);
            final suitability = SprayAdvisor.evaluateDay(forecast, selectedDay);

            final plannedDays = tasks
                .where(
                  (t) =>
                      t.status != SprayTaskStatus.completed &&
                      t.status != SprayTaskStatus.cancelled,
                )
                .map((t) => KarachiTime.karachiDay(t.scheduledDate))
                .toSet();

            final selectedDayTasksCount = tasks
                .where(
                  (t) =>
                      t.status != SprayTaskStatus.cancelled &&
                      KarachiTime.karachiDay(t.scheduledDate) == selectedDay,
                )
                .length;

            final simDayCandidate = _selectedSimDay != null &&
                    forecast.daily.any(
                      (d) => KarachiTime.karachiDay(d.date) == _selectedSimDay,
                    )
                ? _selectedSimDay!
                : _defaultSimDay(forecast, tasks, todayDay);

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceMd,
                AppTokens.spaceMd,
                AppTokens.spaceXl,
              ),
              children: [
                // Live weather caption & optional offline cached notice
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wb_sunny_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppTokens.spaceXs),
                        Flexible(
                          child: Text(
                            l10n.schedulerLiveWeatherCity(cityName),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ),
                      ],
                    ),
                    if (forecast.isFromCache)
                      Text(
                        l10n.weatherLastUpdatedOffline(
                          KarachiTime.formatWallClock12h(forecast.fetchedAt),
                        ),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.soilBrown,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // 7-day calendar strip
                WeekCalendarStrip(
                  forecast: forecast,
                  selectedDay: selectedDay,
                  plannedDays: plannedDays,
                  lang: lang,
                  onSelectDay: (day) => setState(() => _selectedDay = day),
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Selected day suitability banner
                _DaySuitabilityBanner(
                  suitability: suitability,
                  isSimulatedDay: simState.isSimulatedDay(selectedDay),
                ),
                if (selectedDayTasksCount > 0) ...[
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(
                    l10n.schedulerDayTasksCount(selectedDayTasksCount),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.spaceMd),

                // Add spray CTA
                PrimaryButton(
                  key: const ValueKey('scheduler_add_spray_button'),
                  icon: Icons.add_circle_outline_rounded,
                  label: l10n.schedulerAddSprayCta,
                  onPressed: () async {
                    final created = await showAddSprayBottomSheet(
                      context,
                      forecast: forecast,
                      allCrops: crops,
                      initialFocusDay: selectedDay,
                    );
                    if (created == true && context.mounted) {
                      await maybePromptNotificationPermission(context, ref);
                    }
                  },
                ),
                const SizedBox(height: AppTokens.spaceLg),

                // Planned sprays list
                SectionHeader(title: l10n.schedulerPlannedSpraysTitle),
                const SizedBox(height: AppTokens.spaceSm),
                if (tasks.isEmpty)
                  EmptyStateCard(
                    icon: Icons.calendar_today_rounded,
                    title: l10n.schedulerEmptyTitle,
                    subtitle: l10n.schedulerEmptySubtitle,
                    actionKey: const ValueKey('scheduler_empty_plan_button'),
                    actionLabel: l10n.schedulerPlanFirstCta,
                    onAction: () async {
                      final created = await showAddSprayBottomSheet(
                        context,
                        forecast: forecast,
                        allCrops: crops,
                        initialFocusDay: selectedDay,
                      );
                      if (created == true && context.mounted) {
                        await maybePromptNotificationPermission(context, ref);
                      }
                    },
                  )
                else
                  for (final task in tasks) ...[
                    SprayTaskCard(
                      task: task,
                      crops: crops,
                      diseases: diseases,
                      todayDay: todayDay,
                      lang: lang,
                      highlighted: widget.highlightedTaskId == task.id,
                      onMarkDone: () => ref
                          .read(sprayTasksProvider.notifier)
                          .markCompleted(task.id),
                      onReschedule: () => showManualRescheduleBottomSheet(
                        context,
                        task: task,
                        forecast: forecast,
                      ),
                      onCancel: () => _cancelWithUndo(task),
                      onDelete: () => _deleteWithUndo(task),
                      onCheckAgain: () => ref
                          .read(spraySchedulerServiceProvider)
                          .recheckNeedsAttention(task.id),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                  ],

                const SizedBox(height: AppTokens.spaceMd),

                // Demo Rain Simulation Section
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
                          DemoDataLabel(label: l10n.schedulerDemoRainTitle),
                          if (simState.isActive)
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
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: AppColors.soilBrown,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      Text(
                        l10n.schedulerDemoRainSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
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
                        onPressed: () => _simulateRain(forecast, simDayCandidate),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      SizedBox(
                        height: AppTokens.touchTargetMin,
                        child: TextButton.icon(
                          key: const ValueKey('scheduler_reset_sim_button'),
                          onPressed: simState.isActive ? _resetSimulation : null,
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: Text(l10n.schedulerResetRainCta),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DaySuitabilityBanner extends StatelessWidget {
  const _DaySuitabilityBanner({
    required this.suitability,
    required this.isSimulatedDay,
  });

  final SpraySuitability suitability;
  final bool isSimulatedDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final windowText = SchedulerFormatters.windowFromSprayWindow(
      l10n,
      suitability.bestWindow,
    );
    final reasonsText = SchedulerFormatters.sprayReasonList(
      l10n,
      suitability.reasons,
    );

    final (StatusBannerTone tone, IconData icon, String message) =
        switch (suitability.level) {
      SpraySuitabilityLevel.good => (
        StatusBannerTone.good,
        Icons.check_circle_rounded,
        l10n.schedulerDayGoodBanner(windowText),
      ),
      SpraySuitabilityLevel.caution => (
        StatusBannerTone.caution,
        Icons.warning_amber_rounded,
        l10n.schedulerDayCautionBanner(reasonsText, windowText),
      ),
      SpraySuitabilityLevel.avoid => (
        StatusBannerTone.warning,
        suitability.reasons.contains(SprayReason.rainExpected)
            ? Icons.umbrella_rounded
            : Icons.block_rounded,
        l10n.schedulerDayAvoidBanner(reasonsText),
      ),
    };

    return StatusBanner(
      key: const ValueKey('scheduler_day_banner'),
      tone: tone,
      icon: icon,
      message: message,
      trailing: isSimulatedDay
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

class _SchedulerLoadingView extends StatelessWidget {
  const _SchedulerLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      children: const [
        _LoadingSkeleton(height: 24),
        SizedBox(height: AppTokens.spaceMd),
        _LoadingSkeleton(height: 112),
        SizedBox(height: AppTokens.spaceMd),
        _LoadingSkeleton(height: 60),
        SizedBox(height: AppTokens.spaceMd),
        _LoadingSkeleton(height: 180),
      ],
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton({required this.height});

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
