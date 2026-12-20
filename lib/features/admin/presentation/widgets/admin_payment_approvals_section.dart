import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../orders/domain/order.dart';
import '../../../orders/domain/payment_verification.dart';
import '../../../orders/presentation/orders_providers.dart';
import '../../../orders/presentation/widgets/payment_widgets.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../../profile/presentation/farm_profile_provider.dart';
import '../../../profile/presentation/plan_providers.dart';
import '../../../store/domain/store_rules.dart';
import '../admin_providers.dart';

/// Admin queue for verifying WhatsApp JazzCash/EasyPaisa order screenshots,
/// posting an update message to the farmer, and advancing delivery status.
class AdminPaymentApprovalsSection extends ConsumerStatefulWidget {
  const AdminPaymentApprovalsSection({
    super.key,
    required this.onFeedback,
  });

  final void Function(String message, {bool isError}) onFeedback;

  @override
  ConsumerState<AdminPaymentApprovalsSection> createState() =>
      _AdminPaymentApprovalsSectionState();
}

class _AdminPaymentApprovalsSectionState
    extends ConsumerState<AdminPaymentApprovalsSection> {
  static final DateFormat _dateFmt = DateFormat('dd MMM, hh:mm a', 'en_US');

  final Map<String, TextEditingController> _noteControllers =
      <String, TextEditingController>{};
  List<PaymentVerificationRecord> _records = const <PaymentVerificationRecord>[];
  bool _loading = false;
  String? _activeOrderId;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadVerifications);
  }

  @override
  void dispose() {
    for (final c in _noteControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(PaymentVerificationRecord record) {
    return _noteControllers.putIfAbsent(
      record.orderId,
      () => TextEditingController(text: record.adminNote ?? ''),
    );
  }

  Future<void> _loadVerifications() async {
    final repo = ref.read(adminRepositoryProvider);
    if (repo == null || _loading) return;
    setState(() => _loading = true);
    try {
      final list = await repo.fetchPaymentVerifications();
      if (!mounted) return;
      setState(() {
        _records = list;
        for (final record in list) {
          final ctrl = _controllerFor(record);
          if (ctrl.text.isEmpty && (record.adminNote?.isNotEmpty ?? false)) {
            ctrl.text = record.adminNote!;
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      widget.onFeedback(
        context.l10n.adminOfflineOrPermissionError('$e'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _review(
    PaymentVerificationRecord record, {
    required PaymentVerificationStatus nextStatus,
    required int nextOrderSteps,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    if (repo == null || _activeOrderId != null) return;
    final l10n = context.l10n;
    final note = _controllerFor(record).text.trim();

    setState(() => _activeOrderId = record.orderId);
    try {
      await repo.reviewPaymentVerification(
        record: record,
        status: nextStatus,
        adminNote: note,
        nextOrderSteps: nextOrderSteps,
      );
      if (record.isProPlan) {
        await ref.read(farmProfileProvider.notifier).reload();
        await ref.read(proUpgradeRequestProvider.notifier).refreshFromCloud();
      } else {
        await ref.read(ordersProvider.notifier).reload();
      }
      await _loadVerifications();
      if (!mounted) return;
      widget.onFeedback(l10n.adminPaymentsUpdatedSnack(record.orderId));
    } catch (e) {
      if (!mounted) return;
      widget.onFeedback(
        l10n.adminOfflineOrPermissionError('$e'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _activeOrderId = null);
    }
  }

  String _statusLabel(AppLocalizations l10n, PaymentVerificationStatus status) {
    return switch (status) {
      PaymentVerificationStatus.pendingVerification =>
        l10n.paymentStatusPendingTitle,
      PaymentVerificationStatus.approved => l10n.paymentStatusApprovedTitle,
      PaymentVerificationStatus.rejected => l10n.paymentStatusRejectedTitle,
      PaymentVerificationStatus.notRequired => l10n.cartCashOnDelivery,
    };
  }

  StatusLevel _statusLevel(PaymentVerificationStatus status) {
    return switch (status) {
      PaymentVerificationStatus.approved => StatusLevel.healthy,
      PaymentVerificationStatus.rejected => StatusLevel.warning,
      PaymentVerificationStatus.pendingVerification ||
      PaymentVerificationStatus.notRequired => StatusLevel.attention,
    };
  }

  String _orderStepLabel(AppLocalizations l10n, int stepIndex) {
    final clamped = stepIndex.clamp(0, OrderStatus.values.length - 1);
    return switch (OrderStatus.values[clamped]) {
      OrderStatus.placed => l10n.orderStatusPlaced,
      OrderStatus.packed => l10n.orderStatusPacked,
      OrderStatus.outForDelivery => l10n.orderStatusOutForDelivery,
      OrderStatus.delivered => l10n.orderStatusDelivered,
    };
  }

  String _typeLine(
    AppLocalizations l10n,
    PaymentVerificationRecord record,
    String dateLabel,
    String countText,
  ) {
    if (record.isProPlan) {
      return '$dateLabel • ${l10n.adminPaymentsProTag}';
    }
    final stepLabel = _orderStepLabel(l10n, record.orderStatusSteps);
    return record.contactPhoneMasked.isEmpty
        ? '$dateLabel • $countText • $stepLabel'
        : '$dateLabel • $countText • ${record.contactPhoneMasked} • $stepLabel';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = ref.watch(localeControllerProvider);

    return Column(
      key: const ValueKey('admin_payments_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.adminPaymentsTitle),
        const SizedBox(height: AppTokens.spaceXs),
        Text(
          l10n.adminPaymentsSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppTokens.spaceSm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('admin_payments_refresh_button'),
                      onPressed: _loading ? null : _loadVerifications,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(l10n.adminPaymentsRefreshButton),
                    ),
                  ),
                ],
              ),
              if (_loading) ...[
                const SizedBox(height: AppTokens.spaceSm),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: AppTokens.spaceSm + 4),
              if (_records.isEmpty)
                Text(
                  l10n.adminPaymentsEmpty,
                  key: const ValueKey('admin_payments_empty_text'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (var i = 0; i < _records.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppTokens.spaceSm + 4),
                  _PaymentApprovalTile(
                    record: _records[i],
                    noteController: _controllerFor(_records[i]),
                    cityName:
                        PakistanCities.findById(_records[i].city)?.localizedName(
                              language,
                            ) ??
                            _records[i].city,
                    statusLabel: _statusLabel(l10n, _records[i].paymentStatus),
                    statusLevel: _statusLevel(_records[i].paymentStatus),
                    metaLine: _typeLine(
                      l10n,
                      _records[i],
                      _dateFmt.format(_records[i].placedAt),
                      _records[i].itemCount == 1
                          ? l10n.orderSingleItemCount
                          : l10n.orderMultipleItemsCount(_records[i].itemCount),
                    ),
                    busy: _activeOrderId == _records[i].orderId,
                    onApproveAndPack: () => _review(
                      _records[i],
                      nextStatus: PaymentVerificationStatus.approved,
                      nextOrderSteps: _records[i].orderStatusSteps >= 1
                          ? _records[i].orderStatusSteps
                          : 1,
                    ),
                    onReject: () => _review(
                      _records[i],
                      nextStatus: PaymentVerificationStatus.rejected,
                      nextOrderSteps: 0,
                    ),
                    onAdvanceStep: () => _review(
                      _records[i],
                      nextStatus: PaymentVerificationStatus.approved,
                      nextOrderSteps: (_records[i].orderStatusSteps + 1).clamp(
                        1,
                        OrderStatus.values.length - 1,
                      ),
                    ),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PaymentApprovalTile extends StatelessWidget {
  const _PaymentApprovalTile({
    required this.record,
    required this.noteController,
    required this.cityName,
    required this.statusLabel,
    required this.statusLevel,
    required this.metaLine,
    required this.busy,
    required this.onApproveAndPack,
    required this.onReject,
    required this.onAdvanceStep,
  });

  final PaymentVerificationRecord record;
  final TextEditingController noteController;
  final String cityName;
  final String statusLabel;
  final StatusLevel statusLevel;
  final String metaLine;
  final bool busy;
  final VoidCallback onApproveAndPack;
  final VoidCallback onReject;
  final VoidCallback onAdvanceStep;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final totalFormatted =
        l10n.pricePkr(StoreRules.formatNumber(record.total));
    final isApproved = record.paymentStatus == PaymentVerificationStatus.approved;
    final canAdvance = !record.isProPlan &&
        isApproved &&
        record.orderStatusSteps < OrderStatus.values.length - 1;

    return Container(
      key: ValueKey('admin_payment_card_${record.orderId}'),
      padding: const EdgeInsets.all(AppTokens.spaceSm + 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PaymentMethodLogo(method: record.paymentMethod, size: 36),
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.orderId,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$totalFormatted • $cityName',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusChip(level: statusLevel, label: statusLabel),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            metaLine,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          TextField(
            key: ValueKey('admin_payment_note_${record.orderId}'),
            controller: noteController,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: l10n.adminPaymentsNoteLabel,
              counterText: '',
              isDense: true,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            children: [
              if (!isApproved) ...[
                FilledButton.icon(
                  key: ValueKey('admin_approve_payment_${record.orderId}'),
                  onPressed: busy ? null : onApproveAndPack,
                  icon: const Icon(Icons.verified_rounded, size: 18),
                  label: Text(
                    record.isProPlan
                        ? l10n.adminPaymentsApproveProButton
                        : l10n.adminPaymentsApprovePackButton,
                  ),
                ),
                OutlinedButton.icon(
                  key: ValueKey('admin_reject_payment_${record.orderId}'),
                  onPressed: busy ? null : onReject,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(l10n.adminPaymentsRejectButton),
                ),
              ],
              if (canAdvance)
                FilledButton.icon(
                  key: ValueKey('admin_advance_payment_${record.orderId}'),
                  onPressed: busy ? null : onAdvanceStep,
                  icon: const Icon(Icons.local_shipping_outlined, size: 18),
                  label: Text(l10n.adminPaymentsAdvanceButton),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
