import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../domain/plan_pricing.dart';
import '../plan_providers.dart';

/// Opens the Demo Pro toggle sheet explaining that payments are disabled in
/// this MVP and letting the farmer turn Demo Pro on or off per phone account.
Future<void> showDemoProBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.cardRadius),
      ),
    ),
    builder: (_) => const DemoProSheet(),
  );
}

/// Free vs Pro comparison section displayed on the Profile tab.
class PlanComparisonSection extends ConsumerWidget {
  const PlanComparisonSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final effective = ref.watch(effectiveUserPlanProvider);
    final quota = ref.watch(scanQuotaProvider);

    final activePlanLabel = effective.isCloudPro
        ? l10n.profilePlanProTitle
        : effective.isDemoProActive
            ? l10n.profilePlanProDemoLabel
            : l10n.profilePlanFreeTitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.profilePlanSectionTitle),
        const SizedBox(height: AppTokens.spaceSm),
        AppCard(
          key: const ValueKey('profile_plan_card'),
          variant: effective.isUnlimited
              ? AppCardVariant.gradient
              : AppCardVariant.elevated,
          elevation: AppElevationLevel.medium,
          borderColor: effective.isUnlimited
              ? (effective.isDemoProActive
                    ? AppColors.accent
                    : AppColors.primary)
              : null,
          borderWidth: effective.isUnlimited ? 1.5 : null,
          gradient: effective.isUnlimited
              ? (effective.isDemoProActive
                    ? AppColors.goldAccentGradient
                    : const LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: [AppColors.primarySoft, AppColors.card],
                      ))
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(
                    key: const ValueKey('profile_active_plan_chip'),
                    level: effective.isUnlimited
                        ? (effective.isDemoProActive
                            ? StatusLevel.attention
                            : StatusLevel.healthy)
                        : StatusLevel.healthy,
                    label: activePlanLabel,
                  ),
                  Text(
                    effective.isUnlimited
                        ? l10n.profilePlanDemoUsageLine(quota.usedThisMonth)
                        : l10n.profilePlanUsageLine(
                            quota.usedThisMonth,
                            quota.monthlyLimit,
                          ),
                    key: const ValueKey('profile_plan_usage_text'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (!effective.isUnlimited) ...[
                const SizedBox(height: AppTokens.spaceSm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    value: (quota.usedThisMonth / quota.monthlyLimit)
                        .clamp(0.0, 1.0),
                    backgroundColor: AppColors.primarySoft,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      quota.canScan ? AppColors.primary : AppColors.warningRed,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _TierColumnCard(
                        key: const ValueKey('plan_tier_free'),
                        title: l10n.profilePlanFreeTitle,
                        highlightColor: !effective.isUnlimited
                            ? AppColors.primary
                            : null,
                        fillColor: !effective.isUnlimited
                            ? AppColors.primarySoft.withValues(alpha: 0.45)
                            : AppColors.background,
                        activeBadgeLabel: !effective.isUnlimited
                            ? l10n.profilePlanActiveChip
                            : null,
                        ruleLine: l10n.profilePlanFreeRule(
                          PlanPricing.freeMonthlyScanLimit,
                        ),
                        footerLine: quota.monthKey,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: _TierColumnCard(
                        key: const ValueKey('plan_tier_pro'),
                        title: effective.isDemoProActive
                            ? l10n.profilePlanProDemoLabel
                            : l10n.profilePlanProTitle,
                        highlightColor: effective.isUnlimited
                            ? (effective.isDemoProActive
                                ? AppColors.accent
                                : AppColors.primary)
                            : AppColors.accent.withValues(alpha: 0.65),
                        fillColor: effective.isUnlimited
                            ? (effective.isDemoProActive
                                ? AppColors.accentSoft.withValues(alpha: 0.4)
                                : AppColors.primarySoft.withValues(alpha: 0.45))
                            : AppColors.background,
                        activeBadgeLabel: effective.isUnlimited
                            ? l10n.profilePlanActiveChip
                            : null,
                        ruleLine: l10n.profilePlanProRule,
                        footerLine: l10n.profilePlanProPricePlanned(
                          PlanPricing.plannedProMonthlyPkr,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              if (effective.isUnlimited)
                SecondaryButton(
                  key: const ValueKey('profile_plan_manage_button'),
                  icon: Icons.workspace_premium_outlined,
                  label: l10n.profilePlanManageCta,
                  onPressed: () => showDemoProBottomSheet(context),
                )
              else
                PrimaryButton(
                  key: const ValueKey('profile_plan_manage_button'),
                  icon: Icons.workspace_premium_outlined,
                  label: l10n.profilePlanUpgradeCta,
                  onPressed: () => showDemoProBottomSheet(context),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TierColumnCard extends StatelessWidget {
  const _TierColumnCard({
    super.key,
    required this.title,
    required this.ruleLine,
    required this.footerLine,
    this.highlightColor,
    this.fillColor,
    this.activeBadgeLabel,
  });

  final String title;
  final String ruleLine;
  final String footerLine;
  final Color? highlightColor;
  final Color? fillColor;
  final String? activeBadgeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceSm + 4),
      decoration: BoxDecoration(
        color: fillColor ?? AppColors.background,
        borderRadius: BorderRadius.circular(AppTokens.chipRadius),
        border: Border.all(
          color: highlightColor ?? AppColors.border,
          width: highlightColor != null ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (activeBadgeLabel != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: highlightColor ?? AppColors.primary,
                borderRadius: BorderRadius.circular(AppTokens.pillRadius),
              ),
              child: Text(
                activeBadgeLabel!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceXs),
          ],
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.check_circle_outline_rounded,
                  size: 15,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ruleLine,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            footerLine,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal bottom sheet letting the farmer enable/disable local Demo Pro safely.
class DemoProSheet extends ConsumerStatefulWidget {
  const DemoProSheet({super.key});

  @override
  ConsumerState<DemoProSheet> createState() => _DemoProSheetState();
}

class _DemoProSheetState extends ConsumerState<DemoProSheet> {
  bool _busy = false;

  Future<void> _setDemoPro(bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(demoProProvider.notifier).setEnabled(enabled);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final effective = ref.watch(effectiveUserPlanProvider);

    return SafeArea(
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
                    l10n.profilePlanDemoSheetTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('demo_pro_sheet_close'),
                  constraints: const BoxConstraints(
                    minWidth: AppTokens.touchTargetMin,
                    minHeight: AppTokens.touchTargetMin,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              key: const ValueKey('demo_pro_honesty_banner'),
              tone: StatusBannerTone.info,
              icon: Icons.info_outline_rounded,
              message: l10n.profilePlanDemoSheetNotice,
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              l10n.profilePlanProPricePlanned(PlanPricing.plannedProMonthlyPkr),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            if (effective.isCloudPro)
              StatusBanner(
                key: const ValueKey('demo_pro_cloud_active_banner'),
                tone: StatusBannerTone.good,
                icon: Icons.verified_rounded,
                message: l10n.profilePlanCloudProActiveNote,
              )
            else if (effective.isDemoProActive)
              SecondaryButton(
                key: const ValueKey('demo_pro_turn_off_button'),
                icon: Icons.power_settings_new_rounded,
                label: l10n.profilePlanDemoTurnOff,
                onPressed: _busy ? null : () => _setDemoPro(false),
              )
            else
              PrimaryButton(
                key: const ValueKey('demo_pro_turn_on_button'),
                icon: Icons.workspace_premium_rounded,
                label: l10n.profilePlanDemoTurnOn,
                isLoading: _busy,
                onPressed: _busy ? null : () => _setDemoPro(true),
              ),
          ],
        ),
      ),
    );
  }
}
