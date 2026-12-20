import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../../orders/domain/order.dart';
import '../../../orders/domain/payment_accounts.dart';
import '../../../orders/domain/payment_verification.dart';
import '../../../orders/presentation/orders_providers.dart';
import '../../../orders/presentation/widgets/payment_widgets.dart';
import '../../domain/pakistan_cities.dart';
import '../../domain/plan_pricing.dart';
import '../farm_profile_provider.dart';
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

/// Modal bottom sheet letting the farmer upgrade to Pro via JazzCash /
/// EasyPaisa (WhatsApp screenshot + Admin activation) or toggle local Demo Pro.
class DemoProSheet extends ConsumerStatefulWidget {
  const DemoProSheet({super.key});

  @override
  ConsumerState<DemoProSheet> createState() => _DemoProSheetState();
}

class _DemoProSheetState extends ConsumerState<DemoProSheet> {
  PaymentMethod _selectedMethod = PaymentMethod.jazzCash;
  bool _busy = false;
  bool _refreshing = false;
  String? _errorMessage;

  Future<void> _setDemoPro(bool enabled) async {
    if (_busy || _refreshing) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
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

  Future<void> _submitProAndOpenWhatsApp() async {
    if (_busy || _refreshing) return;
    final l10n = context.l10n;
    final lang = ref.read(localeControllerProvider);
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    try {
      final result = await ref
          .read(proUpgradeRequestProvider.notifier)
          .submitRequest(method: _selectedMethod);
      if (!mounted) return;
      final record = result.record;
      if (!result.isOk || record == null) {
        setState(() => _errorMessage = l10n.proPaymentSubmitError);
        return;
      }

      final cityId = ref.read(farmProfileProvider)?.cityId;
      final cityName = cityId == null
          ? null
          : PakistanCities.findById(cityId)?.localizedName(lang) ?? cityId;
      final uri = PaymentAccounts.buildProWhatsAppUri(
        requestId: record.orderId,
        method: _selectedMethod,
        amountPkr: record.total,
        cityName: cityName,
      );
      final opened = await ref.read(externalUrlLauncherProvider).openUrl(uri);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                l10n.paymentWhatsAppOpenError(PaymentAccounts.whatsAppDisplay),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendWhatsAppForRecord(PaymentVerificationRecord record) async {
    final l10n = context.l10n;
    final lang = ref.read(localeControllerProvider);
    final cityName =
        PakistanCities.findById(record.city)?.localizedName(lang) ??
            record.city;
    final uri = PaymentAccounts.buildProWhatsAppUri(
      requestId: record.orderId,
      method: record.paymentMethod,
      amountPkr: record.total,
      cityName: cityName,
    );
    final opened = await ref.read(externalUrlLauncherProvider).openUrl(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.paymentWhatsAppOpenError(PaymentAccounts.whatsAppDisplay),
            ),
          ),
        );
    }
  }

  Future<void> _refreshStatus() async {
    if (_busy || _refreshing) return;
    setState(() {
      _refreshing = true;
      _errorMessage = null;
    });
    try {
      await ref.read(proUpgradeRequestProvider.notifier).refreshFromCloud();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String _requestStatusText(
    AppLocalizations l10n,
    PaymentVerificationRecord record,
  ) {
    final methodLabel = record.paymentMethod == PaymentMethod.jazzCash
        ? l10n.paymentJazzCashTitle
        : l10n.paymentEasyPaisaTitle;
    return switch (record.paymentStatus) {
      PaymentVerificationStatus.approved =>
        '${record.orderId} ($methodLabel) — ${l10n.paymentStatusApprovedTitle}',
      PaymentVerificationStatus.rejected =>
        '${record.orderId} ($methodLabel) — ${l10n.paymentStatusRejectedTitle}',
      PaymentVerificationStatus.pendingVerification ||
      PaymentVerificationStatus.notRequired =>
        '${record.orderId} ($methodLabel) — ${l10n.paymentStatusPendingTitle}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final effective = ref.watch(effectiveUserPlanProvider);
    final proRequest = ref.watch(proUpgradeRequestProvider);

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
            Text(
              l10n.profilePlanProPricePlanned(PlanPricing.plannedProMonthlyPkr),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            if (effective.isCloudPro) ...[
              StatusBanner(
                key: const ValueKey('demo_pro_cloud_active_banner'),
                tone: StatusBannerTone.good,
                icon: Icons.verified_rounded,
                message: l10n.profilePlanCloudProActiveNote,
              ),
              if (proRequest?.adminNote != null &&
                  proRequest!.adminNote!.trim().isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSm),
                StatusBanner(
                  key: const ValueKey('pro_admin_note_banner'),
                  tone: StatusBannerTone.info,
                  icon: Icons.admin_panel_settings_outlined,
                  message:
                      '${l10n.orderAdminNoteLabel}: ${proRequest.adminNote!}',
                ),
              ],
            ] else ...[
              Text(
                l10n.proPaymentSectionTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.proPaymentSectionSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              PaymentOptionCard(
                key: const ValueKey('pro_payment_option_jazzcash'),
                method: PaymentMethod.jazzCash,
                title: l10n.paymentJazzCashTitle,
                subtitle: l10n.paymentJazzCashDesc,
                selected: _selectedMethod == PaymentMethod.jazzCash,
                onTap: () =>
                    setState(() => _selectedMethod = PaymentMethod.jazzCash),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              PaymentOptionCard(
                key: const ValueKey('pro_payment_option_easypaisa'),
                method: PaymentMethod.easyPaisa,
                title: l10n.paymentEasyPaisaTitle,
                subtitle: l10n.paymentEasyPaisaDesc,
                selected: _selectedMethod == PaymentMethod.easyPaisa,
                onTap: () =>
                    setState(() => _selectedMethod = PaymentMethod.easyPaisa),
              ),
              const SizedBox(height: AppTokens.spaceSm + 2),
              PaymentAccountInstructionsCard(
                key: const ValueKey('pro_wallet_instructions_card'),
                account: PaymentAccounts.forMethod(_selectedMethod)!,
                amountPkr: PlanPricing.plannedProMonthlyPkr,
                amountLabel: l10n.profilePlanProTitle,
                copyButtonKey: const ValueKey('pro_copy_payment_number'),
              ),
              if (proRequest != null) ...[
                const SizedBox(height: AppTokens.spaceSm + 2),
                StatusBanner(
                  key: const ValueKey('pro_request_status_banner'),
                  tone: proRequest.paymentStatus ==
                          PaymentVerificationStatus.rejected
                      ? StatusBannerTone.warning
                      : proRequest.paymentStatus ==
                              PaymentVerificationStatus.approved
                          ? StatusBannerTone.good
                          : StatusBannerTone.caution,
                  icon: proRequest.paymentStatus ==
                          PaymentVerificationStatus.rejected
                      ? Icons.error_outline_rounded
                      : Icons.schedule_rounded,
                  message: _requestStatusText(l10n, proRequest),
                ),
                if (proRequest.adminNote != null &&
                    proRequest.adminNote!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppTokens.spaceXs),
                  StatusBanner(
                    key: const ValueKey('pro_admin_note_banner'),
                    tone: StatusBannerTone.info,
                    icon: Icons.admin_panel_settings_outlined,
                    message:
                        '${l10n.orderAdminNoteLabel}: ${proRequest.adminNote!}',
                  ),
                ],
                const SizedBox(height: AppTokens.spaceXs),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('pro_refresh_status_button'),
                        onPressed: _refreshing ? null : _refreshStatus,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(l10n.orderRefreshStatusTooltip),
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('pro_resend_whatsapp_button'),
                        onPressed: _busy
                            ? null
                            : () => _resendWhatsAppForRecord(proRequest),
                        icon: const Icon(Icons.chat_outlined, size: 18),
                        label: Text(l10n.proResendWhatsAppShort),
                      ),
                    ),
                  ],
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: AppTokens.spaceSm),
                StatusBanner(
                  key: const ValueKey('pro_payment_error_banner'),
                  tone: StatusBannerTone.warning,
                  message: _errorMessage!,
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              PrimaryButton(
                key: const ValueKey('pro_submit_whatsapp_button'),
                icon: Icons.chat_rounded,
                label: l10n.proRequestWhatsAppCta,
                isLoading: _busy,
                onPressed: _busy ? null : _submitProAndOpenWhatsApp,
              ),
              const Divider(height: 28),
              StatusBanner(
                key: const ValueKey('demo_pro_honesty_banner'),
                tone: StatusBannerTone.info,
                icon: Icons.info_outline_rounded,
                message: l10n.profilePlanDemoSheetNotice,
              ),
              const SizedBox(height: AppTokens.spaceSm + 2),
              if (effective.isDemoProActive)
                SecondaryButton(
                  key: const ValueKey('demo_pro_turn_off_button'),
                  icon: Icons.power_settings_new_rounded,
                  label: l10n.profilePlanDemoTurnOff,
                  onPressed: _busy ? null : () => _setDemoPro(false),
                )
              else
                SecondaryButton(
                  key: const ValueKey('demo_pro_turn_on_button'),
                  icon: Icons.workspace_premium_outlined,
                  label: l10n.profilePlanDemoTurnOn,
                  onPressed: _busy ? null : () => _setDemoPro(true),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
