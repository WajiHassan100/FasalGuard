import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../agent/domain/agent_events.dart';
import '../../../agent/presentation/agent_session_provider.dart';
import '../../../cart/presentation/cart_providers.dart';
import '../../../store/domain/product.dart';
import '../../../store/presentation/widgets/product_visual_tile.dart';
import '../../domain/voice_confirmation_gate.dart';
import '../voice_controller.dart';

/// User speech transcript or typed query bubble aligned cleanly to directional end.
class VoiceUserBubble extends StatelessWidget {
  const VoiceUserBubble({
    super.key,
    required this.entry,
    required this.showEditAction,
    required this.canEdit,
    required this.onEditAndResend,
  });

  final AgentChatEntry entry;
  final bool showEditAction;
  final bool canEdit;
  final VoidCallback onEditAndResend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(AppTokens.cardRadius),
      topRight: const Radius.circular(AppTokens.cardRadius),
      bottomLeft: Radius.circular(
        isRtl ? AppTokens.spaceXs : AppTokens.cardRadius,
      ),
      bottomRight: Radius.circular(
        isRtl ? AppTokens.cardRadius : AppTokens.spaceXs,
      ),
    );

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: bubbleRadius,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
            boxShadow: AppTokens.elevationLow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    entry.isVoiceOrigin
                        ? Icons.graphic_eq_rounded
                        : Icons.keyboard_alt_outlined,
                    size: 16,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: AppTokens.spaceXs + 2),
                  Flexible(
                    child: Text(
                      entry.isVoiceOrigin
                          ? l10n.voiceYouSaidLabel
                          : l10n.voiceTypedLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXs + 2),
              Text(
                entry.text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
              if (showEditAction) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    key: const ValueKey('voice_edit_resend_btn'),
                    onPressed: canEdit ? onEditAndResend : null,
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: Text(l10n.voiceEditResend),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceSm,
                        vertical: AppTokens.spaceXs,
                      ),
                      minimumSize: const Size(0, AppTokens.spaceXl),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Assistant reply card with TTS replay, unverified guard, collapsible steps,
/// confirmation cards, and quick navigation action cards for side effects.
class VoiceAssistantCard extends StatefulWidget {
  const VoiceAssistantCard({
    super.key,
    required this.entry,
    required this.activeLanguage,
    required this.confirmations,
    required this.confirmingRequestIds,
    required this.isPlayingThisEntry,
    required this.onPlay,
    required this.onStop,
    required this.onConfirmRequest,
    required this.onCancelRequest,
    required this.onNavigateRoute,
  });

  final AgentChatEntry entry;
  final AppLanguage activeLanguage;
  final List<VoiceConfirmationAttachment> confirmations;
  final Set<String> confirmingRequestIds;
  final bool isPlayingThisEntry;
  final VoidCallback onPlay;
  final VoidCallback onStop;
  final ValueChanged<VoiceConfirmationRequest> onConfirmRequest;
  final ValueChanged<VoiceConfirmationRequest> onCancelRequest;
  final ValueChanged<String> onNavigateRoute;

  @override
  State<VoiceAssistantCard> createState() => _VoiceAssistantCardState();
}

class _VoiceAssistantCardState extends State<VoiceAssistantCard> {
  bool _stepsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final entry = widget.entry;
    final executedSideEffects = entry.steps
        .where((s) => s.status == AgentStepStatus.done && s.sideEffect)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard.elevated(
          elevation: AppElevationLevel.medium,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    backgroundColor: AppColors.primarySoft,
                    borderColor: AppColors.primary.withValues(alpha: 0.25),
                    size: IconBadgeSize.sm,
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      l10n.voiceAssistantReplyLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  IconButton(
                    key: ValueKey('voice_play_btn_${entry.id}'),
                    tooltip: widget.isPlayingThisEntry
                        ? l10n.voiceStopPlayback
                        : l10n.voicePlayReply,
                    onPressed: widget.isPlayingThisEntry
                        ? widget.onStop
                        : widget.onPlay,
                    icon: Icon(
                      widget.isPlayingThisEntry
                          ? Icons.stop_circle_rounded
                          : Icons.volume_up_rounded,
                      color: widget.isPlayingThisEntry
                          ? AppColors.warningRed
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (entry.unverifiedFigures) ...[
                const SizedBox(height: AppTokens.spaceSm),
                StatusBanner(
                  tone: StatusBannerTone.caution,
                  message: l10n.voiceUnverifiedNotice,
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    key: ValueKey('voice_listen_anyway_${entry.id}'),
                    onPressed: widget.isPlayingThisEntry
                        ? widget.onStop
                        : widget.onPlay,
                    icon: Icon(
                      widget.isPlayingThisEntry
                          ? Icons.stop_rounded
                          : Icons.volume_up_outlined,
                      size: 18,
                    ),
                    label: Text(
                      widget.isPlayingThisEntry
                          ? l10n.voiceStopPlayback
                          : l10n.voiceListenAnyway,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.soilBrown,
                      side: const BorderSide(color: AppColors.accent),
                    ),
                  ),
                ),
              ],
              if (entry.text.trim().isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  entry.text,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
              if (entry.steps.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceMd),
                InkWell(
                  key: ValueKey('voice_steps_toggle_${entry.id}'),
                  onTap: () => setState(() => _stepsExpanded = !_stepsExpanded),
                  borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceSm + 4,
                      vertical: AppTokens.spaceSm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.checklist_rounded,
                          size: 18,
                          color: AppColors.soilBrown,
                        ),
                        const SizedBox(width: AppTokens.spaceSm),
                        Expanded(
                          child: Text(
                            l10n.voiceWhatIDidTitle(entry.steps.length),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          _stepsExpanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_stepsExpanded) ...[
                  const SizedBox(height: AppTokens.spaceSm),
                  AgentActivityTimeline(
                    steps: entry.steps,
                    showHeader: false,
                  ),
                ],
              ],
            ],
          ),
        ),
        for (final item in widget.confirmations) ...[
          const SizedBox(height: AppTokens.spaceSm),
          VoiceConfirmationCard(
            key: ValueKey('voice_confirm_card_${item.request.id}'),
            request: item.request,
            activeLanguage: widget.activeLanguage,
            isLoading: widget.confirmingRequestIds.contains(item.request.id),
            onConfirm: () => widget.onConfirmRequest(item.request),
            onCancel: () => widget.onCancelRequest(item.request),
          ),
        ],
        for (final step in executedSideEffects) ...[
          const SizedBox(height: AppTokens.spaceSm),
          VoiceSideEffectActionCard(
            step: step,
            onNavigateRoute: widget.onNavigateRoute,
            activeLanguage: widget.activeLanguage,
          ),
        ],
      ],
    );
  }
}

/// Interactive Confirm/Cancel card rendered for gated voice actions (`create_price_alert`, `schedule_spray`).
class VoiceConfirmationCard extends StatelessWidget {
  const VoiceConfirmationCard({
    super.key,
    required this.request,
    required this.activeLanguage,
    required this.isLoading,
    required this.onConfirm,
    required this.onCancel,
  });

  final VoiceConfirmationRequest request;
  final AppLanguage activeLanguage;
  final bool isLoading;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isAlert = request.kind == VoiceConfirmationKind.createPriceAlert;
    final cropLabel = request.cropNames?.resolve(activeLanguage) ?? request.cropId;

    String detail;
    if (isAlert) {
      final cityLabel =
          request.cityNames?.resolve(activeLanguage) ?? request.cityId ?? '';
      detail = l10n.voiceConfirmTargetDetail(
        cropLabel,
        cityLabel,
        request.targetPrice ?? 0,
        request.currentPrice ?? 0,
      );
    } else {
      final diseaseLabel = request.diseaseNames?.resolve(activeLanguage);
      final base = l10n.voiceConfirmSprayDetail(
        cropLabel,
        request.scheduledDate ?? '',
        request.windowHours ?? '',
      );
      detail = diseaseLabel != null ? '$diseaseLabel • $base' : base;
    }

    final borderColor = switch (request.status) {
      VoiceConfirmationStatus.pending => AppColors.accent,
      VoiceConfirmationStatus.confirmed => AppColors.primary,
      VoiceConfirmationStatus.cancelled => AppColors.border,
      VoiceConfirmationStatus.failed => AppColors.warningRed,
    };

    return AppCard(
      borderColor: borderColor.withValues(alpha: 0.75),
      backgroundColor: request.status == VoiceConfirmationStatus.pending
          ? AppColors.accentSoft
          : AppColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isAlert
                    ? Icons.notifications_active_outlined
                    : Icons.event_available_outlined,
                color: AppColors.soilBrown,
                size: 22,
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Text(
                  isAlert
                      ? l10n.voiceConfirmAlertTitle
                      : l10n.voiceConfirmSprayTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (request.status != VoiceConfirmationStatus.pending)
                StatusChip(
                  level: switch (request.status) {
                    VoiceConfirmationStatus.confirmed => StatusLevel.healthy,
                    VoiceConfirmationStatus.cancelled => StatusLevel.attention,
                    VoiceConfirmationStatus.failed => StatusLevel.warning,
                    VoiceConfirmationStatus.pending => StatusLevel.attention,
                  },
                  label: switch (request.status) {
                    VoiceConfirmationStatus.confirmed =>
                      l10n.voiceStatusConfirmed,
                    VoiceConfirmationStatus.cancelled =>
                      l10n.voiceStatusCancelled,
                    VoiceConfirmationStatus.failed => l10n.voiceStatusFailed,
                    VoiceConfirmationStatus.pending => '',
                  },
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            detail,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!isAlert && request.isSafe == false) ...[
            const SizedBox(height: AppTokens.spaceSm),
            StatusBanner(
              tone: StatusBannerTone.caution,
              message: l10n.voiceConfirmSprayUnsafeWarning,
            ),
          ],
          if (request.status == VoiceConfirmationStatus.pending) ...[
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    key: ValueKey('voice_cancel_btn_${request.id}'),
                    label: l10n.voiceCancelButton,
                    onPressed: isLoading ? null : onCancel,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: PrimaryButton(
                    key: ValueKey('voice_confirm_btn_${request.id}'),
                    label: l10n.voiceConfirmButton,
                    isLoading: isLoading,
                    onPressed: onConfirm,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Inline jump card shown below replies whenever an agent action saved state (`cart`, `scheduler`, `mandi`).
class VoiceSideEffectActionCard extends ConsumerWidget {
  const VoiceSideEffectActionCard({
    super.key,
    required this.step,
    required this.onNavigateRoute,
    this.activeLanguage,
  });

  final AgentStep step;
  final ValueChanged<String> onNavigateRoute;
  final AppLanguage? activeLanguage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final AppLanguage watchedLang = ref.watch(localeControllerProvider);
    final lang = activeLanguage ?? watchedLang;

    final (icon, title, actionLabel, route) = switch (step.toolName) {
      'add_to_cart' => (
        Icons.shopping_cart_checkout_rounded,
        l10n.voiceActionAddedToCart,
        l10n.voiceActionViewCart,
        AppRoutes.cart,
      ),
      'schedule_spray' => (
        Icons.event_available_rounded,
        l10n.voiceActionSprayScheduled,
        l10n.voiceActionViewScheduler,
        AppRoutes.scheduler,
      ),
      'create_price_alert' => (
        Icons.notifications_active_rounded,
        l10n.voiceActionAlertCreated,
        l10n.voiceActionViewMandi,
        AppRoutes.mandiAdvisor,
      ),
      _ => (null, null, null, null),
    };

    if (icon == null || title == null || actionLabel == null || route == null) {
      return const SizedBox.shrink();
    }

    Product? matchedProduct;
    if (step.toolName == 'add_to_cart') {
      final productId = step.params['productId']?.trim();
      if (productId != null && productId.isNotEmpty) {
        final products = ref.watch(catalogProductsProvider).asData?.value;
        if (products != null) {
          for (final product in products) {
            if (product.id == productId) {
              matchedProduct = product;
              break;
            }
          }
        }
      }
    }

    return AppCard.tinted(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm + 4,
      ),
      backgroundColor: AppColors.primarySoft,
      borderColor: AppColors.primary.withValues(alpha: 0.35),
      elevation: AppElevationLevel.low,
      child: Row(
        children: [
          if (matchedProduct != null)
            ProductVisualTile(
              iconKey: matchedProduct.iconKey,
              product: matchedProduct,
              language: lang,
              width: 44,
              height: 44,
              borderRadius: 10,
            )
          else
            IconBadge(
              icon: icon,
              color: AppColors.primary,
              backgroundColor: AppColors.card,
              borderColor: AppColors.primary.withValues(alpha: 0.25),
              size: IconBadgeSize.sm,
            ),
          const SizedBox(width: AppTokens.spaceSm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                if (matchedProduct != null)
                  Text(
                    matchedProduct.names.resolve(lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          OutlinedButton(
            key: ValueKey('voice_action_link_${step.toolName}'),
            onPressed: () => onNavigateRoute(route),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              backgroundColor: AppColors.card,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceSm + 4,
                vertical: AppTokens.spaceSm,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

/// Calm instruction card displayed when Urdu Text-to-Speech voice data is absent on the phone.
class VoiceMissingUrduCard extends StatelessWidget {
  const VoiceMissingUrduCard({
    super.key,
    required this.onOpenTtsSettings,
    required this.onRecheck,
  });

  final VoidCallback onOpenTtsSettings;
  final VoidCallback onRecheck;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AppCard(
      key: const ValueKey('voice_missing_urdu_card'),
      backgroundColor: AppColors.soilSoft,
      borderColor: AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.record_voice_over_outlined,
                color: AppColors.soilBrown,
                size: 22,
              ),
              const SizedBox(width: AppTokens.spaceSm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.voiceUrduMissingTitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    Text(
                      l10n.voiceUrduMissingSteps,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm + 2),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('voice_open_tts_settings_btn'),
                onPressed: onOpenTtsSettings,
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: Text(l10n.voiceUrduMissingOpenSettings),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.soilBrown,
                  side: const BorderSide(color: AppColors.soilBrown),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('voice_recheck_urdu_tts_btn'),
                onPressed: onRecheck,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(l10n.voiceUrduMissingRecheck),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
