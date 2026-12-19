import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/catalog_origin_provider.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../agent/domain/agent_events.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../diseases/domain/disease.dart';
import '../../diseases/domain/treatment.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../notifications/presentation/notification_permission_prompt.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../scheduler/domain/dosage_planner.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../../store/domain/product.dart';
import '../../store/domain/store_rules.dart';
import '../../store/presentation/widgets/product_visual_tile.dart';
import '../domain/diagnosis_model.dart';
import '../domain/plan_verifier.dart';
import '../domain/scan_record.dart';
import 'crop_doctor_providers.dart';
import 'diagnosis_flow_controller.dart';

/// Screen 7: Closed-label diagnosis summary, curated treatment & farm dosage,
/// live agent activity timeline, partial-plan manual fallbacks, and COD handoff.
class DiagnosisResultScreen extends ConsumerStatefulWidget {
  const DiagnosisResultScreen({super.key, required this.scanId});

  final String scanId;

  @override
  ConsumerState<DiagnosisResultScreen> createState() =>
      _DiagnosisResultScreenState();
}

class _DiagnosisResultScreenState extends ConsumerState<DiagnosisResultScreen> {
  bool _manualBusy = false;

  Future<void> _handleManualSpray() async {
    if (_manualBusy) return;
    setState(() => _manualBusy = true);
    try {
      await ref
          .read(diagnosisFlowControllerProvider.notifier)
          .completeSprayManually(widget.scanId);
      if (mounted) {
        await maybePromptNotificationPermission(context, ref);
      }
    } finally {
      if (mounted) setState(() => _manualBusy = false);
    }
  }

  Future<void> _handleManualCart() async {
    if (_manualBusy) return;
    setState(() => _manualBusy = true);
    try {
      await ref
          .read(diagnosisFlowControllerProvider.notifier)
          .addMedicineManually(widget.scanId);
    } finally {
      if (mounted) setState(() => _manualBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DiagnosisFlowState>(diagnosisFlowControllerProvider, (
      prev,
      next,
    ) {
      if (prev?.phase == DiagnosisFlowPhase.planningTreatment &&
          next.phase != DiagnosisFlowPhase.planningTreatment &&
          next.latestScan?.sprayTaskId != null &&
          mounted) {
        maybePromptNotificationPermission(context, ref);
      }
    });

    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final theme = Theme.of(context);

    final flow = ref.watch(diagnosisFlowControllerProvider);
    final scansAsync = ref.watch(scanRecordsProvider);
    final diseasesById = ref.watch(cropDoctorDiseaseMapProvider);
    final treatmentsByDiseaseId =
        ref.watch(cropDoctorTreatmentByDiseaseMapProvider);
    final productsById = ref.watch(cropDoctorProductMapProvider);
    final sprayTasks = ref.watch(sprayTasksProvider);
    final cartItems = ref.watch(cartProvider);
    final farmProfile = ref.watch(farmProfileProvider);
    final catalogOrigin = ref.watch(
      catalogOriginProvider.select(
        (s) => s.treatments ?? s.diseases ?? s.overall,
      ),
    );
    final verifier = ref.watch(planVerifierProvider);
    final now = ref.watch(cropDoctorNowProvider)();

    final isActiveFlow = flow.activeScanId == widget.scanId;
    final ScanRecord? persistedScan = scansAsync.asData?.value
        .cast<ScanRecord?>()
        .firstWhere((s) => s?.id == widget.scanId, orElse: () => null);
    final ScanRecord? scan =
        (isActiveFlow ? flow.latestScan : null) ?? persistedScan;

    if (scansAsync.isLoading && !isActiveFlow && scan == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: FasalAppBar.light(title: l10n.cropDoctorResultTitle),
        body: ListView(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          children: const [
            ShimmerSkeletonBox(width: double.infinity, height: 190),
            SizedBox(height: AppTokens.spaceMd),
            ShimmerSkeletonBox(width: double.infinity, height: 120),
            SizedBox(height: AppTokens.spaceMd),
            ShimmerSkeletonBox(width: double.infinity, height: 180),
          ],
        ),
      );
    }

    if (scan == null && !isActiveFlow) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: FasalAppBar.light(title: l10n.cropDoctorResultTitle),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.spaceMd),
              child: EmptyStateCard(
                icon: Icons.search_off_rounded,
                title: l10n.cropDoctorScanNotFound,
                actionLabel: l10n.cropDoctorBackToCapture,
                onAction: () => context.go(AppRoutes.cropDoctor),
              ),
            ),
          ),
        ),
      );
    }

    final cropId = scan?.cropId ?? flow.cropId ?? 'wheat';
    final cropName = MandiFormatters.fallbackCropName(cropId, l10n, lang);
    final isAnalyzingVision =
        isActiveFlow && flow.phase == DiagnosisFlowPhase.analyzingImage;
    final isPlanning =
        isActiveFlow && flow.phase == DiagnosisFlowPhase.planningTreatment;
    final isRunning = isAnalyzingVision || isPlanning;
    final activeError = isActiveFlow ? flow.lastError : null;
    final displaySteps = (isActiveFlow && flow.steps.isNotEmpty)
        ? flow.steps
        : (scan?.steps ?? const <PersistedPlanStep>[]);

    final Disease? disease =
        scan?.diseaseId != null ? diseasesById[scan!.diseaseId!] : null;
    final Treatment? treatment =
        disease != null ? treatmentsByDiseaseId[disease.id] : null;
    final farmAcres = farmProfile?.landAcres ?? 1.0;

    final PlanVerificationResult? verification =
        (scan != null &&
                scan.outcome == DiagnosisOutcome.diseased &&
                disease != null)
            ? verifier.verify(
                disease: disease,
                treatment: treatment,
                tasks: sprayTasks,
                cartItems: cartItems,
                now: now,
                linkedSprayTaskId: scan.sprayTaskId,
                linkedCartProductIds: scan.cartProductIds,
              )
            : null;

    final weatherUnavailable = (isActiveFlow && flow.weatherUnavailable) ||
        displaySteps.any(
          (step) =>
              step.status == AgentStepStatus.failed &&
              (step.errorCode == 'weatherUnavailable' ||
                  step.toolName == 'get_weather_forecast'),
        );

    final unverifiedFigures =
        (isActiveFlow && flow.unverifiedFigures) ||
        (scan?.unverifiedFigures ?? false);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(title: l10n.cropDoctorResultTitle),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceSm,
            AppTokens.spaceMd,
            AppTokens.spaceXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LeafPhotoHeader(
                cropName: cropName,
                memoryBytes: isActiveFlow ? flow.pendingBytes : null,
                photoPath: scan?.photoPath ?? '',
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: DataOriginBadge(
                  key: const ValueKey('diagnosis_data_origin_badge'),
                  origin: catalogOrigin,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),

              // Live status header while analyzing or planning
              if (isRunning) ...[
                _AnalyzingProgressCard(
                  title: isAnalyzingVision
                      ? l10n.cropDoctorAnalyzingTitle
                      : l10n.cropDoctorPlanningTitle,
                  cancelLabel: l10n.cropDoctorConsentCancel,
                  onCancel: () => ref
                      .read(diagnosisFlowControllerProvider.notifier)
                      .cancelCurrentRun(),
                ),
                const SizedBox(height: AppTokens.spaceMd),
              ],

              // Vision failure before diagnosis completed
              if (scan == null && activeError != null && !isRunning) ...[
                ErrorStateCard(
                  message: AgentActivityTimeline.localizeError(l10n, activeError),
                  retryLabel: l10n.cropDoctorTryAgain,
                  onRetry: () => ref
                      .read(diagnosisFlowControllerProvider.notifier)
                      .retryScan(widget.scanId),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                SecondaryButton(
                  label: l10n.cropDoctorChooseAnotherPhoto,
                  icon: Icons.photo_camera_back_outlined,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.cropDoctor);
                    }
                  },
                ),
              ],

              // Outcome: Healthy
              if (scan != null && scan.outcome == DiagnosisOutcome.healthy) ...[
                _HealthyOutcomeCard(
                  confidence: scan.confidence,
                  cropName: cropName,
                ),
                const SizedBox(height: AppTokens.spaceMd),
                if (displaySteps.isNotEmpty) ...[
                  AgentActivityTimeline(
                    steps: _toTimelineSteps(displaySteps),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                PrimaryButton(
                  key: const ValueKey('crop_doctor_new_scan'),
                  label: l10n.cropDoctorNewScan,
                  icon: Icons.camera_alt_rounded,
                  onPressed: () => context.go(AppRoutes.cropDoctor),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                _AiDisclaimerBox(text: l10n.cropDoctorAiDisclaimer),
              ],

              // Outcome: Not sure (zero treatment, zero scheduling, zero cart actions)
              if (scan != null && scan.outcome == DiagnosisOutcome.notSure) ...[
                _NotSureOutcomeCard(scan: scan),
                const SizedBox(height: AppTokens.spaceMd),
                if (displaySteps.isNotEmpty) ...[
                  AgentActivityTimeline(
                    steps: _toTimelineSteps(displaySteps),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                PrimaryButton(
                  key: const ValueKey('crop_doctor_try_again'),
                  label: l10n.cropDoctorTryAgain,
                  icon: Icons.refresh_rounded,
                  onPressed: () => context.go(AppRoutes.cropDoctor),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                _AiDisclaimerBox(text: l10n.cropDoctorAiDisclaimer),
              ],

              // Outcome: Diseased
              if (scan != null && scan.outcome == DiagnosisOutcome.diseased) ...[
                _DiseaseSummaryCard(
                  diseaseName: disease?.names.resolve(lang) ??
                      l10n.cropDoctorOutcomeDiseased,
                  cropName: cropName,
                  confidence: scan.confidence,
                  severity: scan.severity,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                if (activeError != null && !isRunning) ...[
                  ErrorStateCard(
                    message: AgentActivityTimeline.localizeError(
                      l10n,
                      activeError,
                    ),
                    retryLabel: l10n.cropDoctorRetryPlan,
                    onRetry: () => ref
                        .read(diagnosisFlowControllerProvider.notifier)
                        .retryScan(widget.scanId),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ] else if (weatherUnavailable && !isRunning) ...[
                  StatusBanner(
                    tone: StatusBannerTone.caution,
                    icon: Icons.cloud_off_rounded,
                    message: l10n.cropDoctorWeatherUnavailableNotice,
                    trailing: TextButton(
                      onPressed: () => ref
                          .read(diagnosisFlowControllerProvider.notifier)
                          .retryScan(widget.scanId),
                      child: Text(l10n.cropDoctorRetryScheduling),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],

                // Curated Treatment Plan Card
                if (disease != null && treatment != null) ...[
                  _TreatmentPlanCard(
                    disease: disease,
                    treatment: treatment,
                    productsById: productsById,
                    farmAcres: farmAcres,
                    activeLanguage: lang,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],

                // Curated Symptoms
                if (disease != null && disease.symptoms.isNotEmpty) ...[
                  _SymptomsCard(
                    symptoms: disease.symptoms,
                    activeLanguage: lang,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],

                // Agent Activity Timeline (live or saved)
                if (displaySteps.isNotEmpty) ...[
                  AgentActivityTimeline(
                    steps: _toTimelineSteps(displaySteps),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],

                // Partial Plan Warning + Farmer Manual Fallback Buttons
                if (!isRunning &&
                    verification != null &&
                    disease != null &&
                    disease.hasChemicalControl &&
                    verification.missingSteps.isNotEmpty) ...[
                  StatusBanner(
                    tone: StatusBannerTone.caution,
                    message: l10n.cropDoctorPartialPlanNotice,
                  ),
                  const SizedBox(height: AppTokens.spaceSm + 4),
                  if (verification.missingSteps.contains(
                    PlanMissingStep.spraySchedule,
                  )) ...[
                    SecondaryButton(
                      key: const ValueKey('crop_doctor_manual_spray'),
                      label: l10n.cropDoctorScheduleSprayNow,
                      icon: Icons.event_available_rounded,
                      onPressed: _manualBusy ? null : _handleManualSpray,
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                  ],
                  if (verification.missingSteps.contains(
                    PlanMissingStep.cartItem,
                  )) ...[
                    SecondaryButton(
                      key: const ValueKey('crop_doctor_manual_cart'),
                      label: l10n.cropDoctorAddToCartNow,
                      icon: Icons.add_shopping_cart_rounded,
                      onPressed: _manualBusy ? null : _handleManualCart,
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                  ],
                  const SizedBox(height: AppTokens.spaceSm),
                ],

                // "FasalGuard says" Summary Card
                if (scan.agentSummaryText != null &&
                    scan.agentSummaryText!.trim().isNotEmpty) ...[
                  _AgentSummaryCard(
                    summaryText: scan.agentSummaryText!.trim(),
                    unverifiedFigures: unverifiedFigures,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],

                // Bottom Farmer Decision Actions
                if (!isRunning) ...[
                  if (disease != null && disease.hasChemicalControl) ...[
                    Builder(
                      builder: (context) {
                        final hasCartItem =
                            verification != null &&
                            verification.cartProductIds.isNotEmpty;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PrimaryButton(
                              key: const ValueKey('crop_doctor_approve_order'),
                              label: l10n.cropDoctorApproveAndOrder,
                              icon: Icons.shopping_cart_checkout_rounded,
                              onPressed: hasCartItem
                                  ? () => context.push(AppRoutes.cart)
                                  : null,
                            ),
                            if (!hasCartItem) ...[
                              const SizedBox(height: AppTokens.spaceXs + 2),
                              Text(
                                l10n.cropDoctorAddMedicineFirstHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    if (verification?.sprayTask != null) ...[
                      const SizedBox(height: AppTokens.spaceSm + 4),
                      SecondaryButton(
                        key: const ValueKey('crop_doctor_view_schedule'),
                        label: l10n.cropDoctorViewSchedule,
                        icon: Icons.calendar_month_rounded,
                        onPressed: () => context.push(
                          AppRoutes.schedulerPath(
                            taskId: verification!.sprayTask!.id,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceSm),
                    TextButton.icon(
                      key: const ValueKey('crop_doctor_new_scan'),
                      onPressed: () => context.go(AppRoutes.cropDoctor),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(l10n.cropDoctorNewScan),
                    ),
                  ] else ...[
                    PrimaryButton(
                      key: const ValueKey('crop_doctor_new_scan'),
                      label: l10n.cropDoctorNewScan,
                      icon: Icons.camera_alt_rounded,
                      onPressed: () => context.go(AppRoutes.cropDoctor),
                    ),
                  ],
                  const SizedBox(height: AppTokens.spaceMd),
                ],

                _AiDisclaimerBox(text: l10n.cropDoctorAiDisclaimer),
              ],

              // While vision fails before scan saved, still show timeline progress
              if (scan == null && displaySteps.isNotEmpty && !isRunning) ...[
                const SizedBox(height: AppTokens.spaceMd),
                AgentActivityTimeline(steps: _toTimelineSteps(displaySteps)),
              ],
              if (isRunning && scan == null && displaySteps.isNotEmpty) ...[
                AgentActivityTimeline(steps: _toTimelineSteps(displaySteps)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<AgentStep> _toTimelineSteps(List<PersistedPlanStep> steps) {
    return steps.map((s) => s.toAgentStep()).toList(growable: false);
  }
}

class _LeafPhotoHeader extends StatelessWidget {
  const _LeafPhotoHeader({
    required this.cropName,
    required this.memoryBytes,
    required this.photoPath,
  });

  final String cropName;
  final Uint8List? memoryBytes;
  final String photoPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = photoPath.isNotEmpty ? File(photoPath) : null;

    Widget imageWidget;
    if (memoryBytes != null) {
      imageWidget = Image.memory(memoryBytes!, fit: BoxFit.cover);
    } else if (file != null && file.existsSync()) {
      imageWidget = Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackPlaceholder(),
      );
    } else {
      imageWidget = _fallbackPlaceholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTokens.cardRadius),
      child: SizedBox(
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageWidget,
            PositionedDirectional(
              top: AppTokens.spaceSm + 4,
              start: AppTokens.spaceSm + 4,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceSm + 4,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.eco_rounded,
                      size: 16,
                      color: AppColors.accentSoft,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cropName,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackPlaceholder() {
    return Container(
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_rounded,
        size: 56,
        color: AppColors.primary,
      ),
    );
  }
}

class _AnalyzingProgressCard extends StatelessWidget {
  const _AnalyzingProgressCard({
    required this.title,
    required this.cancelLabel,
    required this.onCancel,
  });

  final String title;
  final String cancelLabel;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      backgroundColor: AppColors.primarySoft,
      borderColor: AppColors.primary.withValues(alpha: 0.35),
      child: Row(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm + 4),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('crop_doctor_cancel_run'),
            onPressed: onCancel,
            child: Text(cancelLabel),
          ),
        ],
      ),
    );
  }
}

class _HealthyOutcomeCard extends StatelessWidget {
  const _HealthyOutcomeCard({
    required this.confidence,
    required this.cropName,
  });

  final double confidence;
  final String cropName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pct = (confidence * 100).round().clamp(0, 100);

    return AppCard.gradient(
      gradient: const LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [Color(0xFFF3FBF4), Color(0xFFE0F3E3)],
      ),
      borderColor: AppColors.primary.withValues(alpha: 0.4),
      elevation: AppElevationLevel.medium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusBanner(
            tone: StatusBannerTone.good,
            icon: Icons.verified_rounded,
            message: l10n.cropDoctorHealthyTitle,
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Text(
            cropName,
            style: theme.textTheme.labelLarge?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            l10n.cropDoctorHealthyBody,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          _ConfidenceMeterRow(
            label: l10n.cropDoctorConfidenceLabel,
            percent: pct,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _NotSureOutcomeCard extends StatelessWidget {
  const _NotSureOutcomeCard({required this.scan});

  final ScanRecord scan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final reasons = scan.reasonCodes.isNotEmpty
        ? scan.reasonCodes
        : const <DiagnosisUncertainReason>[
            DiagnosisUncertainReason.unknownLabel,
          ];

    return AppCard.gradient(
      gradient: AppColors.goldAccentGradient,
      borderColor: AppColors.accent.withValues(alpha: 0.65),
      elevation: AppElevationLevel.medium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusBanner(
            tone: StatusBannerTone.caution,
            icon: Icons.help_outline_rounded,
            message: l10n.cropDoctorNotSureTitle,
          ),
          const SizedBox(height: AppTokens.spaceMd),
          for (final reason in reasons) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.soilBrown,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    _localizeReason(l10n, reason),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceXs + 2),
          ],
          const Divider(height: AppTokens.spaceLg),
          Text(
            l10n.cropDoctorRetakeTipsTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.soilBrown,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            l10n.cropDoctorRetakeTipsBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _localizeReason(dynamic l10n, DiagnosisUncertainReason reason) {
    return switch (reason) {
      DiagnosisUncertainReason.notPlantLeaf => l10n.cropDoctorReasonNotLeaf,
      DiagnosisUncertainReason.poorPhotoQuality =>
        l10n.cropDoctorReasonPoorQuality,
      DiagnosisUncertainReason.lowConfidence => l10n.cropDoctorReasonLowConfidence,
      DiagnosisUncertainReason.unknownLabel => l10n.cropDoctorReasonUnknownLabel,
    } as String;
  }
}

class _DiseaseSummaryCard extends StatelessWidget {
  const _DiseaseSummaryCard({
    required this.diseaseName,
    required this.cropName,
    required this.confidence,
    required this.severity,
  });

  final String diseaseName;
  final String cropName;
  final double confidence;
  final DiagnosisSeverity severity;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pct = (confidence * 100).round().clamp(0, 100);

    final (severityText, severityLevel) = switch (severity) {
      DiagnosisSeverity.low => (l10n.cropDoctorSeverityLow, StatusLevel.healthy),
      DiagnosisSeverity.medium => (
        l10n.cropDoctorSeverityMedium,
        StatusLevel.attention,
      ),
      DiagnosisSeverity.high => (
        l10n.cropDoctorSeverityHigh,
        StatusLevel.warning,
      ),
    };

    return AppCard.elevated(
      borderColor: severity == DiagnosisSeverity.high
          ? AppColors.warningRed.withValues(alpha: 0.45)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            children: [
              Text(
                cropName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              StatusChip(
                level: severityLevel,
                label: l10n.cropDoctorSeverityLabel(severityText),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            diseaseName,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          _ConfidenceMeterRow(
            label: l10n.cropDoctorConfidenceLabel,
            percent: pct,
            color: severity == DiagnosisSeverity.high
                ? AppColors.warningRed
                : AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _ConfidenceMeterRow extends StatelessWidget {
  const _ConfidenceMeterRow({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: CountUpNumber(
                value: percent,
                builder: (_, animatedPct) => Text(
                  '${animatedPct.round()}%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.pillRadius),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: (percent / 100.0).clamp(0.0, 1.0),
            backgroundColor: AppColors.surfaceTint,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _TreatmentPlanCard extends StatelessWidget {
  const _TreatmentPlanCard({
    required this.disease,
    required this.treatment,
    required this.productsById,
    required this.farmAcres,
    required this.activeLanguage,
  });

  final Disease disease;
  final Treatment treatment;
  final Map<String, Product> productsById;
  final double farmAcres;
  final AppLanguage activeLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dosagePlan = DosagePlanner.fromTreatment(treatment, acres: farmAcres);
    final matchedProducts = <Product>[
      for (final id in treatment.medicineProductIds)
        if (productsById.containsKey(id)) productsById[id]!,
    ];

    return AppCard.elevated(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cropDoctorTreatmentTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          TreatmentVerificationBanner(
            treatment: treatment,
            unverifiedLabel: l10n.cropDoctorDemoDosageBanner,
          ),
          const SizedBox(height: AppTokens.spaceMd),
          if (!disease.hasChemicalControl) ...[
            StatusBanner(
              tone: StatusBannerTone.info,
              message: l10n.cropDoctorNoChemicalTitle,
            ),
            const SizedBox(height: AppTokens.spaceMd),
          ] else ...[
            if (treatment.activeIngredient != null) ...[
              Text(
                l10n.cropDoctorActiveIngredient(treatment.activeIngredient!),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
            ],
            if (matchedProducts.isNotEmpty) ...[
              Text(
                l10n.cropDoctorRecommendedMedicine,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs + 2),
              for (final product in matchedProducts) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                  child: AppCard.tinted(
                    backgroundColor: AppColors.surfaceWarm,
                    borderColor: AppColors.border,
                    elevation: AppElevationLevel.none,
                    padding: const EdgeInsets.all(AppTokens.spaceSm + 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProductVisualTile(
                          iconKey: product.iconKey,
                          product: product,
                          language: activeLanguage,
                          width: 54,
                          height: 54,
                          borderRadius: 12,
                        ),
                        const SizedBox(width: AppTokens.spaceSmMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.names.resolve(activeLanguage),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Wrap(
                                spacing: AppTokens.spaceSm,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    ProductVisualTile.formatPackSize(
                                      product.packSize,
                                      product.unit,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      l10n.pricePkr(
                                        StoreRules.formatNumber(
                                          product.pricePkr,
                                        ),
                                      ),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            if (treatment.dosagePerAcre != null) ...[
              const SizedBox(height: AppTokens.spaceXs),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _DosageStatTile(
                        title: l10n.cropDoctorPerAcreLabel,
                        value: l10n.cropDoctorDosageValue(
                          DosagePlanner.formatAmount(
                            treatment.dosagePerAcre!.amount,
                          ),
                          treatment.dosagePerAcre!.unit,
                        ),
                        subtitle: treatment.waterPerAcreLitres != null
                            ? l10n.cropDoctorWaterVolume(
                                treatment.waterPerAcreLitres!.toString(),
                              )
                            : null,
                      ),
                    ),
                    if (dosagePlan.hasChemicalDosage &&
                        dosagePlan.totalMedicineAmount != null) ...[
                      const SizedBox(width: AppTokens.spaceSm + 2),
                      Expanded(
                        child: _DosageStatTile(
                          title: l10n.cropDoctorFarmTotalLabel(
                            DosagePlanner.formatAmount(farmAcres),
                          ),
                          value: l10n.cropDoctorDosageValue(
                            DosagePlanner.formatAmount(
                              dosagePlan.totalMedicineAmount!,
                            ),
                            dosagePlan.medicineUnit ??
                                treatment.dosagePerAcre!.unit,
                          ),
                          subtitle: dosagePlan.totalWaterLitres != null
                              ? l10n.cropDoctorWaterVolume(
                                  DosagePlanner.formatAmount(
                                    dosagePlan.totalWaterLitres!,
                                  ),
                                )
                              : null,
                          highlighted: true,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
            ],
            if (treatment.applicationIntervalDays != null &&
                treatment.maxApplications > 0) ...[
              _InfoLineRow(
                icon: Icons.repeat_rounded,
                text: l10n.cropDoctorSprayInterval(
                  treatment.applicationIntervalDays!,
                  treatment.maxApplications,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs + 2),
            ],
            if (treatment.preHarvestIntervalDays > 0) ...[
              _InfoLineRow(
                icon: Icons.timelapse_rounded,
                text: l10n.cropDoctorPreHarvestDays(
                  treatment.preHarvestIntervalDays,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
            ],
            Text(
              l10n.cropDoctorBestSprayTimeTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              treatment.bestSprayConditions.resolve(activeLanguage),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            StatusBanner(
              tone: StatusBannerTone.warning,
              icon: Icons.health_and_safety_outlined,
              message:
                  '${l10n.cropDoctorSafetyNotesTitle}: ${treatment.safetyNotes.resolve(activeLanguage)}',
            ),
            const SizedBox(height: AppTokens.spaceMd),
          ],
          Text(
            l10n.cropDoctorCulturalAdviceTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.soilBrown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            treatment.culturalAdvice.resolve(activeLanguage),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DosageStatTile extends StatelessWidget {
  const _DosageStatTile({
    required this.title,
    required this.value,
    this.subtitle,
    this.highlighted = false,
  });

  final String title;
  final String value;
  final String? subtitle;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceSm + 4),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primarySoft : AppColors.soilSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: highlighted ? AppColors.primaryDark : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoLineRow extends StatelessWidget {
  const _InfoLineRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SymptomsCard extends StatelessWidget {
  const _SymptomsCard({
    required this.symptoms,
    required this.activeLanguage,
  });

  final List<dynamic> symptoms;
  final AppLanguage activeLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AppCard.outlined(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.cropDoctorSymptomsTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          for (final symptom in symptoms) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spaceXs + 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.circle,
                      size: 7,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSm + 2),
                  Expanded(
                    child: Text(
                      symptom.resolve(activeLanguage) as String,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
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
}

class _AgentSummaryCard extends StatelessWidget {
  const _AgentSummaryCard({
    required this.summaryText,
    required this.unverifiedFigures,
  });

  final String summaryText;
  final bool unverifiedFigures;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AppCard.tinted(
      backgroundColor: AppColors.primaryTint,
      borderColor: AppColors.primary.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: Icons.assistant_outlined,
                color: AppColors.primary,
                backgroundColor: AppColors.primarySoft,
                size: IconBadgeSize.sm,
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Text(
                  l10n.cropDoctorAgentSaysTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm + 2),
          Text(
            summaryText,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          if (unverifiedFigures) ...[
            const SizedBox(height: AppTokens.spaceSm + 4),
            StatusBanner(
              tone: StatusBannerTone.caution,
              message: l10n.agentUnverifiedFiguresWarning,
            ),
          ],
        ],
      ),
    );
  }
}

class _AiDisclaimerBox extends StatelessWidget {
  const _AiDisclaimerBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return StatusBanner(
      tone: StatusBannerTone.info,
      icon: Icons.verified_user_outlined,
      message: text,
    );
  }
}
