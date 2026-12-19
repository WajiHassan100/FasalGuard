import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/catalog_origin_provider.dart';
import '../../../../core/data/data_providers.dart';
import '../../../../core/data/data_unavailable.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../crops/domain/crop.dart';
import '../../../diseases/domain/disease.dart';
import '../../../diseases/domain/treatment.dart';
import '../../../profile/presentation/farm_profile_provider.dart';
import '../../../store/domain/product.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../domain/dosage_planner.dart';
import '../../domain/spray_scheduler_service.dart';
import '../../domain/spray_task.dart';
import '../scheduler_formatters.dart';
import '../scheduler_providers.dart';

Future<bool> _confirmUnsafeDayDialog(
  BuildContext context, {
  required DaySuitability day,
  required AppLanguage lang,
}) async {
  final l10n = context.l10n;
  final dateText = SchedulerFormatters.shortDateWithWeekday(
    day.date,
    lang,
    l10n,
  );
  final reasonsText = SchedulerFormatters.sprayReasonList(
    l10n,
    day.suitability.reasons,
  );
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.schedulerUnsafeDayTitle),
      content: Text(l10n.schedulerUnsafeDayBody(dateText, reasonsText)),
      actions: [
        TextButton(
          key: const ValueKey('unsafe_day_cancel_button'),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.schedulerActionCancel),
        ),
        FilledButton(
          key: const ValueKey('unsafe_day_confirm_button'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.warningRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.schedulerProceedAnywayCta),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Opens the Add Spray planning bottom sheet.
Future<bool?> showAddSprayBottomSheet(
  BuildContext context, {
  required WeatherForecast forecast,
  required List<Crop> allCrops,
  required DateTime initialFocusDay,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AddSpraySheet(
      forecast: forecast,
      allCrops: allCrops,
      initialFocusDay: initialFocusDay,
    ),
  );
}

class _AddSpraySheet extends ConsumerStatefulWidget {
  const _AddSpraySheet({
    required this.forecast,
    required this.allCrops,
    required this.initialFocusDay,
  });

  final WeatherForecast forecast;
  final List<Crop> allCrops;
  final DateTime initialFocusDay;

  @override
  ConsumerState<_AddSpraySheet> createState() => _AddSpraySheetState();
}

class _AddSpraySheetState extends ConsumerState<_AddSpraySheet> {
  late String _cropId;
  String? _diseaseId;
  String? _productId;
  DateTime? _chosenDate;
  bool _isSubmitting = false;

  List<Disease> _diseases = const [];
  Treatment? _treatment;
  List<Product> _recommendedProducts = const [];
  late final List<DaySuitability> _dayOptions;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(farmProfileProvider);
    final profileCrop = profile?.crops.isNotEmpty == true
        ? profile!.crops.first
        : null;
    _cropId = profileCrop ??
        (widget.allCrops.isNotEmpty ? widget.allCrops.first.id : 'wheat');

    final todayDay = KarachiTime.karachiDay(ref.read(schedulerNowProvider)());
    _dayOptions = SpraySchedulerService.suggestSafeDaysInForecast(
      forecast: widget.forecast,
      fromDate: todayDay,
    );

    DaySuitability? firstGood;
    for (final d in _dayOptions) {
      if (d.suitability.level == SpraySuitabilityLevel.good) {
        firstGood = d;
        break;
      }
    }
    _chosenDate = firstGood?.date;

    Future.microtask(_loadCropDetails);
  }

  Future<void> _loadCropDetails() async {
    final diseaseRepo = ref.read(diseaseRepositoryProvider);
    try {
      final list = await diseaseRepo.getByCrop(_cropId);
      if (!mounted) return;
      setState(() {
        _diseases = list;
        _diseaseId = null;
        _treatment = null;
        _recommendedProducts = const [];
        _productId = null;
      });
    } on DataUnavailable {
      if (!mounted) return;
      setState(() {
        _diseases = const [];
        _diseaseId = null;
        _treatment = null;
        _recommendedProducts = const [];
        _productId = null;
      });
    }
  }

  Future<void> _onDiseaseChanged(String? nextDiseaseId) async {
    setState(() {
      _diseaseId = nextDiseaseId;
      _treatment = null;
      _recommendedProducts = const [];
      _productId = null;
    });

    if (nextDiseaseId == null || nextDiseaseId.isEmpty) return;

    try {
      final treatment = await ref
          .read(treatmentRepositoryProvider)
          .getForDisease(nextDiseaseId);
      final productRepo = ref.read(productRepositoryProvider);
      final products = <Product>[];
      for (final pid in treatment.medicineProductIds) {
        try {
          products.add(await productRepo.getById(pid));
        } on DataUnavailable {
          continue;
        }
      }
      if (!mounted || _diseaseId != nextDiseaseId) return;
      setState(() {
        _treatment = treatment;
        _recommendedProducts = List<Product>.unmodifiable(products);
        _productId = products.isNotEmpty ? products.first.id : null;
      });
    } on DataUnavailable {
      if (!mounted) return;
      setState(() {
        _treatment = null;
        _recommendedProducts = const [];
        _productId = null;
      });
    }
  }

  Future<void> _submit(AppLanguage lang) async {
    if (_isSubmitting) return;

    DaySuitability? selectedDayInfo;
    if (_chosenDate != null) {
      for (final d in _dayOptions) {
        if (d.date == _chosenDate) {
          selectedDayInfo = d;
          break;
        }
      }
    }

    if (selectedDayInfo != null &&
        selectedDayInfo.suitability.level == SpraySuitabilityLevel.avoid) {
      final proceed = await _confirmUnsafeDayDialog(
        context,
        day: selectedDayInfo,
        lang: lang,
      );
      if (!proceed || !mounted) return;
    }

    setState(() => _isSubmitting = true);
    try {
      Product? selectedProduct;
      if (_productId != null) {
        for (final p in _recommendedProducts) {
          if (p.id == _productId) {
            selectedProduct = p;
            break;
          }
        }
      }

      await ref.read(spraySchedulerServiceProvider).scheduleSpray(
            cropId: _cropId,
            diseaseId: _diseaseId,
            productId: _productId,
            treatment: _treatment,
            productName: selectedProduct?.names,
            explicitDate: _chosenDate,
            forecastOverride: widget.forecast,
            createdBy: SprayTaskSource.user,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lang = ref.watch(localeControllerProvider);
    final profile = ref.watch(farmProfileProvider);
    final acres = (profile != null && profile.landAcres > 0)
        ? profile.landAcres
        : 1.0;

    final farmerCropIds = profile?.crops ?? const <String>[];
    final availableCrops = farmerCropIds.isNotEmpty
        ? widget.allCrops
              .where((c) => farmerCropIds.contains(c.id))
              .toList(growable: false)
        : widget.allCrops;
    final cropDropdownItems = availableCrops.isNotEmpty
        ? availableCrops
        : widget.allCrops;
    final effectiveCropId = cropDropdownItems.any((c) => c.id == _cropId)
        ? _cropId
        : (cropDropdownItems.isNotEmpty ? cropDropdownItems.first.id : null);
    final effectiveDiseaseId =
        (_diseaseId != null && _diseases.any((d) => d.id == _diseaseId))
        ? _diseaseId
        : null;
    final effectiveProductId = (_productId != null &&
            _recommendedProducts.any((p) => p.id == _productId))
        ? _productId
        : null;

    final dosagePlan = DosagePlanner.fromTreatment(_treatment, acres: acres);
    final treatmentOrigin = ref.watch(
      catalogOriginProvider.select((s) => s.treatments ?? s.overall),
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.spaceMd,
          AppTokens.spaceMd,
          AppTokens.spaceMd,
          AppTokens.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.schedulerAddSheetTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),

            if (cropDropdownItems.isNotEmpty)
              DropdownButtonFormField<String>(
                key: const ValueKey('add_spray_crop_dropdown'),
                initialValue: effectiveCropId,
                isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.mandiCropLabel,
                prefixIcon: const Icon(
                  Icons.grass_rounded,
                  color: AppColors.primary,
                ),
              ),
              items: [
                for (final crop in cropDropdownItems)
                  DropdownMenuItem<String>(
                    value: crop.id,
                    child: Text(
                      crop.names.resolve(lang),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val == null || val == _cropId) return;
                setState(() => _cropId = val);
                _loadCropDetails();
              },
            ),
            const SizedBox(height: AppTokens.spaceMd),

            DropdownButtonFormField<String?>(
              key: const ValueKey('add_spray_disease_dropdown'),
              initialValue: effectiveDiseaseId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.schedulerDiseaseOptionalLabel,
                prefixIcon: const Icon(
                  Icons.biotech_outlined,
                  color: AppColors.soilBrown,
                ),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    l10n.schedulerNoneOption,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final disease in _diseases)
                  DropdownMenuItem<String?>(
                    value: disease.id,
                    child: Text(
                      disease.names.resolve(lang),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _onDiseaseChanged,
            ),

            if (_treatment != null) ...[
              const SizedBox(height: AppTokens.spaceMd),
              if (_treatment!.hasChemicalMedicine &&
                  dosagePlan.hasChemicalDosage) ...[
                if (_recommendedProducts.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    key: const ValueKey('add_spray_product_dropdown'),
                    initialValue: effectiveProductId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.schedulerProductOptionalLabel,
                      prefixIcon: const Icon(
                        Icons.science_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          _treatment!.activeIngredient ??
                              l10n.schedulerNoneOption,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final product in _recommendedProducts)
                        DropdownMenuItem<String?>(
                          value: product.id,
                          child: Text(
                            product.names.resolve(lang),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (val) => setState(() => _productId = val),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                ],
                AppCard(
                  backgroundColor: AppColors.surfaceTint,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_treatment!.activeIngredient != null)
                        Text(
                          '${l10n.productActiveIngredient}: ${_treatment!.activeIngredient!}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const SizedBox(height: AppTokens.spaceXs),
                      Text(
                        SchedulerFormatters.farmTotalDosageLine(
                          l10n,
                          dosagePlan,
                        ),
                        key: const ValueKey('add_spray_dosage_preview'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      TreatmentVerificationBanner(
                        treatment: _treatment!,
                        unverifiedLabel: l10n.schedulerDosageDemoDisclaimer,
                      ),
                      const SizedBox(height: AppTokens.spaceXs + 2),
                      DataOriginBadge(origin: treatmentOrigin),
                    ],
                  ),
                ),
              ] else ...[
                StatusBanner(
                  tone: StatusBannerTone.info,
                  icon: Icons.info_outline_rounded,
                  message:
                      '${l10n.schedulerManagementReminder}\n${_treatment!.culturalAdvice.resolve(lang)}',
                ),
                const SizedBox(height: AppTokens.spaceXs + 2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DataOriginBadge(origin: treatmentOrigin),
                ),
              ],
            ],

            const SizedBox(height: AppTokens.spaceMd),
            Text(
              l10n.schedulerChooseDateLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),

            for (final day in _dayOptions) ...[
              _DayChoiceTile(
                key: ValueKey(
                  'add_spray_date_${day.date.toIso8601String().split('T').first}',
                ),
                day: day,
                selected: _chosenDate == day.date,
                lang: lang,
                onTap: () => setState(() => _chosenDate = day.date),
              ),
              const SizedBox(height: AppTokens.spaceXs),
            ],

            if (_chosenDate == null && _dayOptions.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceXs),
              StatusBanner(
                tone: StatusBannerTone.caution,
                icon: Icons.warning_amber_rounded,
                message: l10n.schedulerNeedsAttentionNoSafeDay,
              ),
            ],

            const SizedBox(height: AppTokens.spaceMd),
            PrimaryButton(
              key: const ValueKey('add_spray_submit_button'),
              icon: Icons.check_rounded,
              isLoading: _isSubmitting,
              label: l10n.schedulerPlanButton,
              onPressed: () => _submit(lang),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the Manual Reschedule day-picker bottom sheet.
Future<void> showManualRescheduleBottomSheet(
  BuildContext context, {
  required SprayTask task,
  required WeatherForecast forecast,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ManualRescheduleSheet(task: task, forecast: forecast),
  );
}

class _ManualRescheduleSheet extends ConsumerWidget {
  const _ManualRescheduleSheet({
    required this.task,
    required this.forecast,
  });

  final SprayTask task;
  final WeatherForecast forecast;

  Future<void> _pickDay(
    BuildContext context,
    WidgetRef ref,
    DaySuitability day,
    AppLanguage lang,
  ) async {
    if (day.suitability.level == SpraySuitabilityLevel.avoid) {
      final proceed = await _confirmUnsafeDayDialog(
        context,
        day: day,
        lang: lang,
      );
      if (!proceed || !context.mounted) return;
    }

    await ref.read(sprayTasksProvider.notifier).manualReschedule(
          task.id,
          newDate: day.date,
          window: SprayWindowSlot.fromSprayWindow(day.suitability.bestWindow),
        );
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lang = ref.watch(localeControllerProvider);
    final todayDay = KarachiTime.karachiDay(ref.watch(schedulerNowProvider)());
    final days = SpraySchedulerService.suggestSafeDaysInForecast(
      forecast: forecast,
      fromDate: todayDay,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceMd,
        AppTokens.spaceMd,
        AppTokens.spaceLg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.schedulerManualSheetTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          for (var i = 0; i < days.length; i++) ...[
            _DayChoiceTile(
              key: ValueKey('manual_reschedule_day_$i'),
              day: days[i],
              selected:
                  KarachiTime.karachiDay(task.scheduledDate) == days[i].date,
              lang: lang,
              onTap: () => _pickDay(context, ref, days[i], lang),
            ),
            const SizedBox(height: AppTokens.spaceSm),
          ],
        ],
      ),
    );
  }
}

class _DayChoiceTile extends StatelessWidget {
  const _DayChoiceTile({
    super.key,
    required this.day,
    required this.selected,
    required this.lang,
    required this.onTap,
  });

  final DaySuitability day;
  final bool selected;
  final AppLanguage lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final level = day.suitability.level;

    final (StatusLevel chipLevel, String chipText) = switch (level) {
      SpraySuitabilityLevel.good => (
        StatusLevel.healthy,
        l10n.schedulerSuitabilityGoodChip,
      ),
      SpraySuitabilityLevel.caution => (
        StatusLevel.attention,
        l10n.schedulerSuitabilityCautionChip,
      ),
      SpraySuitabilityLevel.avoid => (
        StatusLevel.warning,
        l10n.schedulerSuitabilityAvoidChip,
      ),
    };

    final subtitle = level == SpraySuitabilityLevel.avoid
        ? SchedulerFormatters.sprayReasonList(l10n, day.suitability.reasons)
        : SchedulerFormatters.windowFromSprayWindow(
            l10n,
            day.suitability.bestWindow,
          );

    return AppCard(
      borderColor: selected ? AppColors.primary : null,
      backgroundColor: selected
          ? AppColors.primarySoft.withValues(alpha: 0.45)
          : AppColors.card,
      onTap: onTap,
      child: Wrap(
        spacing: AppTokens.spaceSm,
        runSpacing: AppTokens.spaceXs,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    SchedulerFormatters.shortDateWithWeekday(
                      day.date,
                      lang,
                      l10n,
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (day.daily.isSimulated)
                    Text(
                      l10n.schedulerSimulatedTag,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.soilBrown,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: level == SpraySuitabilityLevel.avoid
                      ? AppColors.warningText
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          StatusChip(level: chipLevel, label: chipText),
        ],
      ),
    );
  }
}
