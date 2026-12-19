import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/catalog_origin_provider.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../crops/domain/crop.dart';
import '../../notifications/presentation/notification_permission_prompt.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/demo_event_controller.dart';
import '../domain/price_alert.dart';
import '../domain/price_alert_evaluator.dart';
import '../domain/sell_advisor.dart';
import '../domain/sell_rules.dart';
import 'mandi_formatters.dart';
import 'mandi_providers.dart';
import 'widgets/mandi_change_badge.dart';
import 'widgets/mandi_honesty_widgets.dart';

/// Screen 11: Rule-based Sell-Time Advisor with target price slider/steppers,
/// explainable Sell Now / Hold / No Conclusion decision, persisted price alerts,
/// and in-memory demo spike simulation controls.
class SellAdvisorScreen extends ConsumerStatefulWidget {
  const SellAdvisorScreen({
    super.key,
    this.initialCropId,
    this.initialCityId,
  });

  final String? initialCropId;
  final String? initialCityId;

  @override
  ConsumerState<SellAdvisorScreen> createState() => _SellAdvisorScreenState();
}

class _SellAdvisorScreenState extends ConsumerState<SellAdvisorScreen> {
  late String _cropId;
  late String _cityId;
  late final TextEditingController _targetController;
  int? _targetPrice;
  bool _targetInitialized = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _cropId =
        widget.initialCropId ?? ref.read(effectiveMandiCropIdProvider);
    final candidateCity =
        widget.initialCityId ?? ref.read(effectiveMandiCityIdProvider);
    _cityId = PakistanCities.findById(candidateCity)?.id ??
        PakistanCities.all.first.id;
    _targetController = TextEditingController();

    Future.microtask(() {
      if (!mounted) return;
      ref.read(priceAlertEvaluatorProvider).evaluateAll();
    });
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  int _defaultTargetFor(int currentPrice) {
    if (currentPrice <= 0) return 1000;
    final raw = (currentPrice * 1.08).round();
    final step = SellRules.targetStepPkr;
    final rounded = ((raw + step / 2) ~/ step) * step;
    return rounded <= currentPrice ? currentPrice + step : rounded;
  }

  void _syncTargetOnce(int currentPrice) {
    if (_targetInitialized) return;
    _targetInitialized = true;
    final initial = _defaultTargetFor(currentPrice);
    _targetPrice = initial;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_targetController.text.isEmpty) {
        _targetController.text = '$initial';
      }
    });
  }

  void _setTarget(int next) {
    final clamped = next < 0 ? 0 : next;
    setState(() {
      _targetPrice = clamped;
      _validationError = null;
      final nextText = clamped == 0 ? '' : '$clamped';
      _targetController.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextText.length),
      );
    });
  }

  void _onCropChanged(String cropId) {
    if (_cropId == cropId) return;
    setState(() {
      _cropId = cropId;
      _targetInitialized = false;
      _targetPrice = null;
      _validationError = null;
      _targetController.clear();
    });
  }

  void _onCityChanged(String cityId) {
    if (_cityId == cityId) return;
    setState(() {
      _cityId = cityId;
      _targetInitialized = false;
      _targetPrice = null;
      _validationError = null;
      _targetController.clear();
    });
  }

  Future<void> _saveAlert(MandiAdvisorData data, AppLanguage lang) async {
    final currentRate = data.currentRate;
    if (currentRate == null) return;
    final l10n = context.l10n;
    final parsed = int.tryParse(_targetController.text.trim()) ?? 0;

    final result = await ref.read(priceAlertsProvider.notifier).createAlert(
          cropId: data.crop.id,
          cityId: data.city.id,
          targetPrice: parsed,
          currentPrice: currentRate.pricePerMaund,
        );
    if (!mounted) return;

    switch (result) {
      case CreatePriceAlertFailure(:final error, :final minAllowed, :final maxAllowed):
        setState(() {
          _validationError = switch (error) {
            PriceAlertValidationError.nonPositiveTarget =>
              l10n.sellAlertErrorPositive,
            PriceAlertValidationError.outOfRange => l10n.sellAlertErrorOutOfRange(
              MandiFormatters.formatPkr(l10n, minAllowed ?? 0),
              MandiFormatters.formatPkr(l10n, maxAllowed ?? 0),
            ),
            PriceAlertValidationError.maxActiveReached =>
              l10n.sellAlertErrorMaxActive,
          };
        });
      case CreatePriceAlertSuccess():
        setState(() => _validationError = null);
        await ref.read(priceAlertEvaluatorProvider).evaluateAll();
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                l10n.sellAlertSavedSnack(
                  data.crop.names.resolve(lang),
                  data.city.localizedName(lang),
                ),
              ),
            ),
          );
        await maybePromptNotificationPermission(context, ref);
    }
  }

  Future<void> _simulateHit(MandiAdvisorData data) async {
    final currentRate = data.currentRate;
    if (currentRate == null) return;
    final typed = int.tryParse(_targetController.text.trim());
    final target = (typed != null && typed > 0)
        ? typed
        : (_targetPrice != null && _targetPrice! > 0
              ? _targetPrice!
              : _defaultTargetFor(currentRate.pricePerMaund));

    ref.read(demoEventControllerProvider.notifier).simulatePriceHit(
          cropId: data.crop.id,
          cityId: data.city.id,
          targetPrice: target,
        );
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
  }

  Future<void> _resetSimulation() async {
    ref.read(demoEventControllerProvider.notifier).clear();
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final origin = ref.watch(mandiOriginProvider);
    final query = (cropId: _cropId, cityId: _cityId);
    final asyncData = ref.watch(mandiAdvisorDataProvider(query));
    final alerts = ref.watch(priceAlertsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(
        title: l10n.sellAdvisorTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.mandi);
          }
        },
      ),
      body: asyncData.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ListView(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          children: [
            MandiHonestyHeader(origin: origin),
            const SizedBox(height: AppTokens.spaceMd),
            ErrorStateCard(
              message: l10n.mandiLoadError,
              retryLabel: l10n.retryLabel,
              onRetry: () => ref.invalidate(mandiAdvisorDataProvider(query)),
            ),
          ],
        ),
        data: (data) {
          final currentRate = data.currentRate;
          if (currentRate != null) {
            _syncTargetOnce(currentRate.pricePerMaund);
          }

          final activeTarget = currentRate == null
              ? 0
              : (int.tryParse(_targetController.text.trim()) ??
                    _targetPrice ??
                    _defaultTargetFor(currentRate.pricePerMaund));

          final decision = currentRate == null
              ? SellAdvisor.evaluate(
                  currentPrice: 0,
                  targetPrice: 0,
                  history: const [],
                  nearestRates: data.nearestMarkets,
                  localCityId: data.city.id,
                  asOf: KarachiTime.karachiDay(DateTime.now()),
                )
              : SellAdvisor.evaluate(
                  currentPrice: currentRate.pricePerMaund,
                  targetPrice: activeTarget,
                  history: data.history?.points ?? const [],
                  nearestRates: data.nearestMarkets,
                  localCityId: data.city.id,
                  asOf: KarachiTime.karachiDay(DateTime.now()),
                  isStale: currentRate.isStale,
                );

          final currentPrice = currentRate?.pricePerMaund ?? 0;
          final sliderMin = math.max(
            50.0,
            (currentPrice * SellRules.targetSliderMinRatio).roundToDouble(),
          );
          final sliderMax = math.max(
            sliderMin + 50.0,
            (currentPrice * SellRules.targetSliderMaxRatio).roundToDouble(),
          );
          final sliderValue =
              activeTarget.toDouble().clamp(sliderMin, sliderMax);
          final progressRatio = activeTarget > 0 && currentPrice > 0
              ? (currentPrice / activeTarget).clamp(0.0, 1.0)
              : 0.0;

          final (minAllowed, maxAllowed) =
              PriceAlertValidator.allowedTargetRange(currentPrice);
          final inlineRangeWarning = _validationError ??
              (currentRate != null &&
                      activeTarget > 0 &&
                      (activeTarget < minAllowed || activeTarget > maxAllowed)
                  ? l10n.sellAlertErrorOutOfRange(
                      MandiFormatters.formatPkr(l10n, minAllowed),
                      MandiFormatters.formatPkr(l10n, maxAllowed),
                    )
                  : null);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceMd,
              AppTokens.spaceMd,
              AppTokens.spaceXl,
            ),
            children: [
              MandiHonestyHeader(
                origin: origin,
                currentRate: currentRate,
              ),
              const SizedBox(height: AppTokens.spaceMd),

              // Crop & City selectors
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      key: const ValueKey('advisor_city_dropdown'),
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
                      onChanged: (val) {
                        if (val != null) _onCityChanged(val);
                      },
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('advisor_crop_dropdown'),
                      initialValue: data.crop.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.mandiCropLabel,
                        prefixIcon: Icon(
                          MandiFormatters.cropIcon(data.crop.iconKey),
                          color: AppColors.primary,
                        ),
                      ),
                      items: [
                        for (final crop in data.allCrops)
                          DropdownMenuItem<String>(
                            value: crop.id,
                            child: Text(
                              crop.names.resolve(lang),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (val) {
                        if (val != null) _onCropChanged(val);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),

              if (currentRate == null) ...[
                EmptyStateCard(
                  key: const ValueKey('advisor_no_price_card'),
                  icon: Icons.price_change_outlined,
                  title: l10n.mandiNoPriceRecordedTitle,
                  subtitle: l10n.mandiNoPriceRecordedBody,
                ),
                const SizedBox(height: AppTokens.spaceMd),
                _DecisionCard(
                  decision: decision,
                  data: data,
                  lang: lang,
                ),
                const SizedBox(height: AppTokens.spaceLg),
              ] else ...[
                // Target Price Input, Steppers, Slider & Progress
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceXs,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.sellCurrentPriceLabel,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                          Text(
                            MandiFormatters.formatPerMann(l10n, currentPrice),
                            key: const ValueKey('advisor_current_price'),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (data.isSimulated)
                            SimulatedEventBadge(
                              label: l10n.mandiSimulatedBadge,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceXs),
                      MandiSourceLine(rate: currentRate),
                    const SizedBox(height: AppTokens.spaceMd),
                    Text(
                      l10n.sellTargetPriceLabel,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Row(
                      children: [
                        _StepperIconButton(
                          key: const ValueKey('target_decrement_button'),
                          icon: Icons.remove_rounded,
                          tooltip: l10n.sellTargetDecreaseTooltip,
                          onPressed: () {
                            final current =
                                int.tryParse(_targetController.text.trim()) ??
                                currentPrice;
                            _setTarget(
                              math.max(50, current - SellRules.targetStepPkr),
                            );
                          },
                        ),
                        const SizedBox(width: AppTokens.spaceSm),
                        Expanded(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: TextField(
                              key: const ValueKey('target_price_input'),
                              controller: _targetController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                              decoration: const InputDecoration(
                                prefixText: 'Rs. ',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: AppTokens.spaceSm,
                                  vertical: AppTokens.spaceSm,
                                ),
                              ),
                              onChanged: (raw) {
                                setState(() {
                                  _targetPrice = int.tryParse(raw.trim()) ?? 0;
                                  _validationError = null;
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.spaceSm),
                        _StepperIconButton(
                          key: const ValueKey('target_increment_button'),
                          icon: Icons.add_rounded,
                          tooltip: l10n.sellTargetIncreaseTooltip,
                          onPressed: () {
                            final current =
                                int.tryParse(_targetController.text.trim()) ??
                                currentPrice;
                            _setTarget(current + SellRules.targetStepPkr);
                          },
                        ),
                      ],
                    ),
                    if (inlineRangeWarning != null) ...[
                      const SizedBox(height: AppTokens.spaceSm),
                      Text(
                        inlineRangeWarning,
                        key: const ValueKey('target_validation_error'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.warningText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceSm),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.primary,
                        inactiveTrackColor: AppColors.border,
                        thumbColor: AppColors.primary,
                      ),
                      child: Slider(
                        key: const ValueKey('target_price_slider'),
                        value: sliderValue,
                        min: sliderMin,
                        max: sliderMax,
                        onChanged: (val) {
                          final step = SellRules.targetStepPkr;
                          final snapped = ((val / step).round()) * step;
                          _setTarget(snapped);
                        },
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Wrap(
                      spacing: AppTokens.spaceSm,
                      runSpacing: AppTokens.spaceXs,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.sellProgressLabel,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        Text(
                          activeTarget <= 0
                              ? '-'
                              : decision.gapAmount > 0
                              ? l10n.sellGapBelow(
                                  MandiFormatters.formatPkr(
                                    l10n,
                                    decision.gapAmount,
                                  ),
                                  decision.gapPercent
                                      .abs()
                                      .toStringAsFixed(1),
                                )
                              : l10n.sellGapMetOrAbove(
                                  MandiFormatters.formatPkr(
                                    l10n,
                                    decision.gapAmount.abs(),
                                  ),
                                ),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: decision.gapAmount <= 0 && activeTarget > 0
                                    ? AppColors.primaryDark
                                    : AppColors.soilBrown,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                      child: LinearProgressIndicator(
                        value: progressRatio,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceTint,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          decision.type == SellDecisionType.sellNow
                              ? AppColors.primary
                              : AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),

              // Rule-based SellDecision Highlight Card
              _DecisionCard(
                decision: decision,
                data: data,
                lang: lang,
              ),
              const SizedBox(height: AppTokens.spaceMd),

              // Save Price Alert CTA
              PrimaryButton(
                key: const ValueKey('save_price_alert_button'),
                icon: Icons.notifications_active_outlined,
                label: l10n.sellSaveAlertCta,
                onPressed: () => _saveAlert(data, lang),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Demo Controls Section
              AppCard(
                borderColor: AppColors.accent.withValues(alpha: 0.7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DemoDataLabel(label: l10n.sellDemoControlsTitle),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      l10n.sellDemoControlsSubtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    SecondaryButton(
                      key: const ValueKey('simulate_price_hit_button'),
                      icon: Icons.bolt_rounded,
                      label: l10n.sellSimulatePriceHitCta,
                      onPressed: () => _simulateHit(data),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    SizedBox(
                      height: AppTokens.touchTargetMin,
                      child: TextButton.icon(
                        key: const ValueKey('reset_simulation_button'),
                        onPressed: data.isSimulated ? _resetSimulation : null,
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: Text(l10n.sellResetSimulationCta),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              ],

              // Persisted Alerts List
              SectionHeader(title: l10n.sellMyAlertsTitle),
              const SizedBox(height: AppTokens.spaceSm),
              if (alerts.isEmpty)
                EmptyStateCard(
                  icon: Icons.notifications_none_rounded,
                  title: l10n.sellNoAlertsYet,
                )
              else
                for (final alert in alerts) ...[
                  _AlertRowCard(
                    alert: alert,
                    crops: data.allCrops,
                    lang: lang,
                    onCancel: () => ref
                        .read(priceAlertsProvider.notifier)
                        .cancelAlert(alert.id),
                    onDelete: () => ref
                        .read(priceAlertsProvider.notifier)
                        .deleteAlert(alert.id),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  const _StepperIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppTokens.touchTargetMin,
      height: AppTokens.touchTargetMin,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(
            AppTokens.touchTargetMin,
            AppTokens.touchTargetMin,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.chipRadius),
          ),
          side: const BorderSide(color: AppColors.border, width: 1.5),
          backgroundColor: AppColors.card,
        ),
        child: Tooltip(
          message: tooltip,
          child: Icon(icon, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _DecisionCard extends StatelessWidget {
  const _DecisionCard({
    required this.decision,
    required this.data,
    required this.lang,
  });

  final SellDecision decision;
  final MandiAdvisorData data;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final Color bgColor;
    final Color borderColor;
    final Color titleColor;
    final IconData icon;
    final String headline;

    switch (decision.type) {
      case SellDecisionType.sellNow:
        bgColor = AppColors.primarySoft;
        borderColor = AppColors.primary;
        titleColor = AppColors.primaryDark;
        icon = Icons.check_circle_rounded;
        headline = l10n.sellDecisionSellNow;
      case SellDecisionType.hold:
        bgColor = AppColors.accentSoft;
        borderColor = AppColors.accent;
        titleColor = AppColors.soilBrown;
        icon = Icons.hourglass_top_rounded;
        headline = l10n.sellDecisionHold;
      case SellDecisionType.noConclusion:
        bgColor = AppColors.surfaceTint;
        borderColor = AppColors.border;
        titleColor = AppColors.textPrimary;
        icon = Icons.info_outline_rounded;
        headline = l10n.sellDecisionNoConclusion;
    }

    final ownMarket = data.ownMarketRate;
    final betterNearby = decision.betterPriceNearby;

    return Container(
      key: const ValueKey('sell_decision_card'),
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: AppTokens.cardShadow,
      ),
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
                  Icon(icon, color: titleColor, size: 30),
                  const SizedBox(width: AppTokens.spaceSm),
                  Flexible(
                    child: Text(
                      headline,
                      key: const ValueKey('sell_decision_title'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: titleColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              if (data.isSimulated)
                SimulatedEventBadge(label: l10n.mandiSimulatedBadge),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          for (final reason in decision.reasons) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spaceXs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Icon(
                      Icons.circle,
                      size: 7,
                      color: titleColor.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      _mapReason(l10n, reason, decision),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (ownMarket != null) ...[
            const SizedBox(height: AppTokens.spaceSm),
            Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  size: 18,
                  color: AppColors.soilBrown,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    l10n.sellNearestMandiLine(
                      ownMarket.market.names.resolve(lang),
                      MandiFormatters.formatDistance(
                        l10n,
                        ownMarket.distanceKm,
                      ),
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.soilBrown,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (betterNearby != null) ...[
            const SizedBox(height: AppTokens.spaceSm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceSm,
                vertical: AppTokens.spaceSm,
              ),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                border: Border.all(color: borderColor.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      l10n.sellBetterPriceNearby(
                        betterNearby.marketRate.market.names.resolve(lang),
                        MandiFormatters.formatPkr(
                          l10n,
                          betterNearby.priceDeltaPkr,
                        ),
                        MandiFormatters.formatDistance(
                          l10n,
                          betterNearby.marketRate.distanceKm,
                        ),
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _mapReason(
    AppLocalizations l10n,
    SellReason reason,
    SellDecision decision,
  ) {
    final absSlope = decision.trend.slopePctPerDay.abs().toStringAsFixed(1);
    return switch (reason) {
      SellReason.insufficientData => l10n.sellReasonInsufficientData,
      SellReason.staleData => l10n.sellReasonStaleData,
      SellReason.invalidInput => l10n.sellReasonInvalidInput,
      SellReason.targetReached => l10n.sellReasonTargetReached,
      SellReason.nearTargetAndFalling => l10n.sellReasonNearTargetAndFalling,
      SellReason.belowTarget => l10n.sellReasonBelowTarget(
        MandiFormatters.formatPkr(l10n, decision.gapAmount),
      ),
      SellReason.approachingTarget => l10n.sellReasonApproachingTarget,
      SellReason.trendRising => l10n.sellReasonTrendRising(absSlope),
      SellReason.trendFlat => l10n.sellReasonTrendFlat(absSlope),
      SellReason.trendFalling => l10n.sellReasonTrendFalling(absSlope),
    };
  }
}

class _AlertRowCard extends StatelessWidget {
  const _AlertRowCard({
    required this.alert,
    required this.crops,
    required this.lang,
    required this.onCancel,
    required this.onDelete,
  });

  final PriceAlert alert;
  final List<Crop> crops;
  final AppLanguage lang;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Crop? crop;
    for (final c in crops) {
      if (c.id == alert.cropId) {
        crop = c;
        break;
      }
    }
    final cropName =
        crop?.names.resolve(lang) ??
        MandiFormatters.fallbackCropName(alert.cropId, l10n, lang);
    final cityName =
        PakistanCities.findById(alert.cityId)?.localizedName(lang) ??
        alert.cityId;

    final (StatusLevel chipLevel, String chipLabel) = switch (alert.status) {
      PriceAlertStatus.triggered => (
        StatusLevel.healthy,
        l10n.sellAlertStatusTriggered,
      ),
      PriceAlertStatus.active => (
        StatusLevel.attention,
        l10n.sellAlertStatusActive,
      ),
      PriceAlertStatus.cancelled => (
        StatusLevel.warning,
        l10n.sellAlertStatusCancelled,
      ),
    };

    return Dismissible(
      key: ValueKey('alert_item_${alert.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceMd),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.warningRed,
        ),
      ),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '$cropName • $cityName',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusChip(level: chipLevel, label: chipLabel),
              ],
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.sellTargetPriceLabel}: ${MandiFormatters.formatPerMann(l10n, alert.targetPrice)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (alert.status == PriceAlertStatus.triggered &&
                          alert.triggeredPrice != null &&
                          alert.triggeredAt != null) ...[
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          l10n.sellAlertTriggeredDetail(
                            MandiFormatters.formatPkr(
                              l10n,
                              alert.triggeredPrice!,
                            ),
                            MandiFormatters.formatDateTimeShort(
                              alert.triggeredAt!,
                            ),
                          ),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (alert.status == PriceAlertStatus.active)
                  IconButton(
                    key: ValueKey('cancel_alert_${alert.id}'),
                    tooltip: l10n.sellAlertCancelTooltip,
                    constraints: const BoxConstraints(
                      minWidth: AppTokens.touchTargetMin,
                      minHeight: AppTokens.touchTargetMin,
                    ),
                    onPressed: onCancel,
                    icon: const Icon(
                      Icons.pause_circle_outline_rounded,
                      color: AppColors.soilBrown,
                    ),
                  ),
                IconButton(
                  key: ValueKey('delete_alert_${alert.id}'),
                  tooltip: l10n.sellAlertDeleteTooltip,
                  constraints: const BoxConstraints(
                    minWidth: AppTokens.touchTargetMin,
                    minHeight: AppTokens.touchTargetMin,
                  ),
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.warningRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
