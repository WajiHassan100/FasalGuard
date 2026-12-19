import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../crops/domain/crop.dart';
import '../../../diseases/domain/disease.dart';
import '../../../home/presentation/widgets/my_crops_section.dart';
import '../../../mandi/presentation/mandi_formatters.dart';
import '../../domain/dosage_planner.dart';
import '../../domain/spray_task.dart';
import '../scheduler_formatters.dart';

/// Card presenting one [SprayTask] with dosage totals, reschedule banner, and actions.
class SprayTaskCard extends StatelessWidget {
  const SprayTaskCard({
    super.key,
    required this.task,
    required this.crops,
    required this.diseases,
    required this.todayDay,
    required this.lang,
    this.highlighted = false,
    this.onMarkDone,
    this.onReschedule,
    this.onCancel,
    this.onDelete,
    this.onCheckAgain,
  });

  final SprayTask task;
  final List<Crop> crops;
  final List<Disease> diseases;
  final DateTime todayDay;
  final AppLanguage lang;
  final bool highlighted;
  final VoidCallback? onMarkDone;
  final VoidCallback? onReschedule;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;
  final VoidCallback? onCheckAgain;

  Crop? _findCrop() {
    for (final c in crops) {
      if (c.id == task.cropId) return c;
    }
    return null;
  }

  Disease? _findDisease() {
    final id = task.diseaseId;
    if (id == null) return null;
    for (final d in diseases) {
      if (d.id == id) return d;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final crop = _findCrop();
    final disease = _findDisease();
    final cropName =
        crop?.names.resolve(lang) ??
        MandiFormatters.fallbackCropName(task.cropId, l10n, lang);

    final medicineTitle = _medicineHeadline(l10n);
    final dosagePlan = DosagePlanner.fromTask(task);
    final isOverdue = task.isOverdue(todayDay);
    final (statusLevel, statusLabel) = _statusChipMeta(l10n, isOverdue);

    final isWeatherMoved =
        task.status == SprayTaskStatus.rescheduled &&
        task.lastRescheduleReason != null &&
        task.lastRescheduleReason != RescheduleReason.manual;
    final needsUrgentBorder =
        task.status == SprayTaskStatus.needsAttention || isOverdue;

    return AppCard(
      key: ValueKey('scheduler_task_card_${task.id}'),
      variant: (highlighted || needsUrgentBorder)
          ? AppCardVariant.tinted
          : AppCardVariant.elevated,
      elevation: highlighted
          ? AppElevationLevel.medium
          : (needsUrgentBorder
                ? AppElevationLevel.low
                : AppElevationLevel.medium),
      borderColor: highlighted
          ? AppColors.primary
          : needsUrgentBorder
          ? AppColors.accent
          : null,
      borderWidth: (highlighted || needsUrgentBorder) ? 1.5 : null,
      backgroundColor: highlighted
          ? AppColors.primarySoft.withValues(alpha: 0.3)
          : (needsUrgentBorder
                ? AppColors.warningSoft.withValues(alpha: 0.25)
                : AppColors.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CropIllustration(cropId: task.cropId, size: 42),
                  const SizedBox(width: AppTokens.spaceSmMd),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cropName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (disease != null)
                          Text(
                            disease.names.resolve(lang),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              StatusChip(level: statusLevel, label: statusLabel),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),

          // Medicine or Management reminder title
          Text(
            medicineTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.soilBrown,
            ),
          ),

          if (task.createdBy == SprayTaskSource.agent) ...[
            const SizedBox(height: AppTokens.spaceSm),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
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
                    l10n.cartAddedByAgent,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.soilBrown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (task.agentReason != null && task.agentReason!.isNotEmpty)
                  Text(
                    task.agentReason!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ],

          const SizedBox(height: AppTokens.spaceSm),

          // Date & Window Row
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (task.originalDate != task.scheduledDate)
                Text(
                  SchedulerFormatters.shortDateWithWeekday(
                    task.originalDate,
                    lang,
                    l10n,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppTokens.spaceXs),
                  Flexible(
                    child: Text(
                      '${SchedulerFormatters.shortDateWithWeekday(task.scheduledDate, lang, l10n)} • ${SchedulerFormatters.windowLabel(l10n, task.window)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Dosage Summary + Demo disclaimer (only when chemical dosage exists)
          if (dosagePlan.hasChemicalDosage && task.dosage != null) ...[
            const SizedBox(height: AppTokens.spaceSm),
            Container(
              padding: const EdgeInsets.all(AppTokens.spaceSm),
              decoration: BoxDecoration(
                color: AppColors.surfaceTint,
                borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    SchedulerFormatters.farmTotalDosageLine(l10n, dosagePlan),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  Wrap(
                    spacing: AppTokens.spaceMd,
                    runSpacing: AppTokens.spaceXs,
                    children: [
                      Text(
                        l10n.schedulerPerAcreDosage(
                          DosagePlanner.formatAmount(task.dosage!.amountPerAcre),
                          task.dosage!.unit,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (task.dosage!.applicationIntervalDays != null &&
                          task.dosage!.applicationIntervalDays! > 0)
                        Text(
                          l10n.schedulerIntervalDays(
                            task.dosage!.applicationIntervalDays!,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  DemoDataLabel(label: l10n.schedulerDosageDemoDisclaimer),
                ],
              ),
            ),
          ],

          // Weather Rescheduled Coral Notice + Mint New Schedule Strip
          if (isWeatherMoved) ...[
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              key: ValueKey('scheduler_rescheduled_banner_${task.id}'),
              tone: StatusBannerTone.warning,
              icon: Icons.umbrella_rounded,
              message: l10n.schedulerReasonMovedBanner(
                SchedulerFormatters.rescheduleReasonLabel(
                  l10n,
                  task.lastRescheduleReason!,
                ),
                SchedulerFormatters.dayAndMonth(task.originalDate, lang),
                SchedulerFormatters.dayAndMonth(task.scheduledDate, lang),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              tone: StatusBannerTone.good,
              icon: Icons.check_circle_rounded,
              message: l10n.schedulerNewScheduleStrip(
                SchedulerFormatters.shortDateWithWeekday(
                  task.scheduledDate,
                  lang,
                  l10n,
                ),
                SchedulerFormatters.windowLabel(l10n, task.window),
              ),
            ),
          ],

          // Needs Attention Banner + Check Again button
          if (task.status == SprayTaskStatus.needsAttention) ...[
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              key: ValueKey('scheduler_attention_banner_${task.id}'),
              tone: StatusBannerTone.caution,
              icon: Icons.warning_amber_rounded,
              message: task.rescheduleCount >= 3
                  ? l10n.schedulerNeedsAttentionMaxMoves
                  : l10n.schedulerNeedsAttentionNoSafeDay,
            ),
            if (task.rescheduleCount < 3 && onCheckAgain != null) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  key: ValueKey('scheduler_check_again_${task.id}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppTokens.touchTargetMin),
                  ),
                  onPressed: onCheckAgain,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.schedulerCheckAgainCta),
                ),
              ),
            ],
          ],

          const SizedBox(height: AppTokens.spaceSm),
          // Actions Row (>= 48dp touch targets)
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            children: [
              if (task.status != SprayTaskStatus.completed &&
                  task.status != SprayTaskStatus.cancelled &&
                  onMarkDone != null)
                TextButton.icon(
                  key: ValueKey('scheduler_task_done_${task.id}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppTokens.touchTargetMin,
                      AppTokens.touchTargetMin,
                    ),
                  ),
                  onPressed: onMarkDone,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: Text(l10n.schedulerActionDone),
                ),
              if (task.status != SprayTaskStatus.completed &&
                  task.status != SprayTaskStatus.cancelled &&
                  onReschedule != null)
                TextButton.icon(
                  key: ValueKey('scheduler_task_reschedule_${task.id}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppTokens.touchTargetMin,
                      AppTokens.touchTargetMin,
                    ),
                  ),
                  onPressed: onReschedule,
                  icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                  label: Text(l10n.schedulerActionReschedule),
                ),
              if (task.status != SprayTaskStatus.completed &&
                  task.status != SprayTaskStatus.cancelled &&
                  onCancel != null)
                TextButton.icon(
                  key: ValueKey('scheduler_task_cancel_${task.id}'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.soilBrown,
                    minimumSize: const Size(
                      AppTokens.touchTargetMin,
                      AppTokens.touchTargetMin,
                    ),
                  ),
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(l10n.schedulerActionCancel),
                ),
              if (onDelete != null)
                TextButton.icon(
                  key: ValueKey('scheduler_task_delete_${task.id}'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.warningRed,
                    minimumSize: const Size(
                      AppTokens.touchTargetMin,
                      AppTokens.touchTargetMin,
                    ),
                  ),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.schedulerActionDelete),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _medicineHeadline(AppLocalizations l10n) {
    final med = task.medicine;
    if (med == null ||
        (med.activeIngredient == null && med.productName == null)) {
      return l10n.schedulerManagementReminder;
    }
    if (med.productName != null && med.activeIngredient != null) {
      return '${med.productName!.resolve(lang)} (${med.activeIngredient!})';
    }
    return med.productName?.resolve(lang) ??
        med.activeIngredient ??
        l10n.schedulerManagementReminder;
  }

  (StatusLevel, String) _statusChipMeta(
    AppLocalizations l10n,
    bool isOverdue,
  ) {
    if (isOverdue) {
      return (StatusLevel.attention, l10n.schedulerStatusOverdue);
    }
    return switch (task.status) {
      SprayTaskStatus.scheduled => (
        StatusLevel.healthy,
        l10n.schedulerStatusScheduled,
      ),
      SprayTaskStatus.rescheduled => (
        StatusLevel.attention,
        l10n.schedulerStatusRescheduled,
      ),
      SprayTaskStatus.completed => (
        StatusLevel.healthy,
        l10n.schedulerStatusCompleted,
      ),
      SprayTaskStatus.cancelled => (
        StatusLevel.warning,
        l10n.schedulerStatusCancelled,
      ),
      SprayTaskStatus.needsAttention => (
        StatusLevel.warning,
        l10n.schedulerStatusNeedsAttention,
      ),
    };
  }
}
