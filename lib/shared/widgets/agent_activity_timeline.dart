import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/agent/domain/agent_events.dart';
import '../../features/agent/domain/agent_model.dart';
import '../../features/voice/domain/voice_confirmation_gate.dart';
import '../../features/weather/domain/karachi_time.dart';
import 'app_card.dart';

/// Vertical activity timeline rendering real-time and completed agent tool steps.
///
/// Reused across the debug console (M7), Crop Doctor diagnosis (M8), and Voice
/// Assistant (M9). Safe for Urdu RTL and 1.3x font scaling.
class AgentActivityTimeline extends StatelessWidget {
  const AgentActivityTimeline({
    super.key,
    required this.steps,
    this.showHeader = true,
    this.showDebugDetails = false,
    this.title,
  });

  final List<AgentStep> steps;
  final bool showHeader;
  final bool showDebugDetails;
  final String? title;

  /// Maps a tracked [AgentStep] to a farmer-friendly localized step label.
  static String stepTitle(AppLocalizations l10n, AgentStep step) {
    final isWaitingConfirm = step.status == AgentStepStatus.failed &&
        step.errorCode == VoiceConfirmationGate.needsUserConfirmationCode;
    final base = isWaitingConfirm
        ? l10n.agentStepWaitingConfirmation
        : switch ((step.toolName, step.status)) {
      ('diagnose_leaf', AgentStepStatus.running) =>
        l10n.agentStepDiagnoseLeafRunning,
      ('diagnose_leaf', AgentStepStatus.done) =>
        l10n.agentStepDiagnoseLeafDone,
      ('diagnose_leaf', AgentStepStatus.failed) =>
        l10n.agentStepDiagnoseLeafFailed,
      ('get_farm_profile', AgentStepStatus.running) =>
        l10n.agentStepGetFarmProfileRunning,
      ('get_farm_profile', AgentStepStatus.done) =>
        l10n.agentStepGetFarmProfileDone,
      ('get_farm_profile', AgentStepStatus.failed) =>
        l10n.agentStepGetFarmProfileFailed,
      ('get_weather_forecast', AgentStepStatus.running) =>
        l10n.agentStepGetWeatherRunning,
      ('get_weather_forecast', AgentStepStatus.done) =>
        l10n.agentStepGetWeatherDone,
      ('get_weather_forecast', AgentStepStatus.failed) =>
        l10n.agentStepGetWeatherFailed,
      ('check_spray_suitability', AgentStepStatus.running) =>
        l10n.agentStepCheckSprayRunning,
      ('check_spray_suitability', AgentStepStatus.done) =>
        l10n.agentStepCheckSprayDone,
      ('check_spray_suitability', AgentStepStatus.failed) =>
        l10n.agentStepCheckSprayFailed,
      ('get_treatment', AgentStepStatus.running) =>
        l10n.agentStepGetTreatmentRunning,
      ('get_treatment', AgentStepStatus.done) => l10n.agentStepGetTreatmentDone,
      ('get_treatment', AgentStepStatus.failed) =>
        l10n.agentStepGetTreatmentFailed,
      ('list_products', AgentStepStatus.running) =>
        l10n.agentStepListProductsRunning,
      ('list_products', AgentStepStatus.done) => l10n.agentStepListProductsDone,
      ('list_products', AgentStepStatus.failed) =>
        l10n.agentStepListProductsFailed,
      ('schedule_spray', AgentStepStatus.running) =>
        l10n.agentStepScheduleSprayRunning,
      ('schedule_spray', AgentStepStatus.done) =>
        l10n.agentStepScheduleSprayDone,
      ('schedule_spray', AgentStepStatus.failed) =>
        l10n.agentStepScheduleSprayFailed,
      ('add_to_cart', AgentStepStatus.running) => l10n.agentStepAddToCartRunning,
      ('add_to_cart', AgentStepStatus.done) => l10n.agentStepAddToCartDone,
      ('add_to_cart', AgentStepStatus.failed) => l10n.agentStepAddToCartFailed,
      ('get_mandi_price', AgentStepStatus.running) =>
        l10n.agentStepGetMandiPriceRunning,
      ('get_mandi_price', AgentStepStatus.done) =>
        l10n.agentStepGetMandiPriceDone,
      ('get_mandi_price', AgentStepStatus.failed) =>
        l10n.agentStepGetMandiPriceFailed,
      ('get_sell_advice', AgentStepStatus.running) =>
        l10n.agentStepGetSellAdviceRunning,
      ('get_sell_advice', AgentStepStatus.done) =>
        l10n.agentStepGetSellAdviceDone,
      ('get_sell_advice', AgentStepStatus.failed) =>
        l10n.agentStepGetSellAdviceFailed,
      ('create_price_alert', AgentStepStatus.running) =>
        l10n.agentStepCreateAlertRunning,
      ('create_price_alert', AgentStepStatus.done) =>
        l10n.agentStepCreateAlertDone,
      ('create_price_alert', AgentStepStatus.failed) =>
        l10n.agentStepCreateAlertFailed,
      (_, AgentStepStatus.running) => l10n.agentStepGenericRunning(step.toolName),
      (_, AgentStepStatus.done) => l10n.agentStepGenericDone(step.toolName),
      (_, AgentStepStatus.failed) => l10n.agentStepGenericFailed(step.toolName),
    };

    if (step.params.isEmpty) return base;
    final detailParts = <String>[
      ?step.params['cropId'],
      ?step.params['cityId'],
      ?step.params['date'],
    ];
    if (detailParts.isEmpty) return base;
    return '$base (${detailParts.join(', ')})';
  }

  /// Resolves a typed [AgentError] into clean farmer-facing localized copy.
  static String localizeError(AppLocalizations l10n, AgentError error) {
    return switch (error.type) {
      AgentErrorType.offline => l10n.agentErrorOffline,
      AgentErrorType.timeout => l10n.agentErrorTimeout,
      AgentErrorType.quotaOrRateLimited => l10n.agentErrorQuota,
      AgentErrorType.modelUnavailable => l10n.agentErrorUnavailable,
      AgentErrorType.blockedBySafety => l10n.agentErrorSafety,
      AgentErrorType.invalidResponse => l10n.agentErrorInvalid,
      AgentErrorType.cancelled => l10n.agentErrorCancelled,
    };
  }

  static String _formatKarachiHhMm(DateTime instant) {
    final wall = KarachiTime.wallClock(instant);
    final hh = wall.hour.toString().padLeft(2, '0');
    final mm = wall.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showHeader) ...[
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    title ?? l10n.agentTimelineTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
          ],
          for (var i = 0; i < steps.length; i++)
            _TimelineStepRow(
              step: steps[i],
              isLast: i == steps.length - 1,
              showDebugDetails: showDebugDetails,
              timestampText: _formatKarachiHhMm(
                steps[i].finishedAt ?? steps[i].startedAt,
              ),
              label: stepTitle(l10n, steps[i]),
            ),
        ],
      ),
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.step,
    required this.isLast,
    required this.showDebugDetails,
    required this.timestampText,
    required this.label,
  });

  final AgentStep step;
  final bool isLast;
  final bool showDebugDetails;
  final String timestampText;
  final String label;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final Widget node;
    switch (step.status) {
      case AgentStepStatus.running:
        node = Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          padding: const EdgeInsets.all(5),
          child: const CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        );
      case AgentStepStatus.done:
        node = Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: step.sideEffect
                ? Border.all(color: AppColors.accent, width: 2)
                : null,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 16,
            color: Colors.white,
          ),
        );
      case AgentStepStatus.failed:
        final isWaitingConfirm =
            step.errorCode == VoiceConfirmationGate.needsUserConfirmationCode;
        node = Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: isWaitingConfirm ? AppColors.accentSoft : AppColors.warningRed,
            shape: BoxShape.circle,
            border: isWaitingConfirm
                ? Border.all(color: AppColors.accent, width: 1.5)
                : null,
          ),
          child: Icon(
            isWaitingConfirm ? Icons.hourglass_top_rounded : Icons.close_rounded,
            size: 16,
            color: isWaitingConfirm ? AppColors.soilBrown : Colors.white,
          ),
        );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppTokens.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              node,
              if (!isLast)
                Container(
                  width: 2,
                  height: 22,
                  margin: const EdgeInsets.only(top: 4),
                  color: AppColors.border,
                ),
            ],
          ),
          const SizedBox(width: AppTokens.spaceSm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: step.status == AgentStepStatus.failed &&
                            step.errorCode !=
                                VoiceConfirmationGate.needsUserConfirmationCode
                        ? AppColors.warningText
                        : (step.errorCode ==
                                VoiceConfirmationGate.needsUserConfirmationCode
                            ? AppColors.soilBrown
                            : AppColors.textPrimary),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        timestampText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (step.doneByUser && step.status == AgentStepStatus.done)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius:
                              BorderRadius.circular(AppTokens.chipRadius),
                          border: Border.all(
                            color: AppColors.primary,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_outline_rounded,
                              size: 13,
                              color: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              l10n.agentDoneByYouBadge,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (step.sideEffect && step.status == AgentStepStatus.done)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius:
                              BorderRadius.circular(AppTokens.chipRadius),
                          border: Border.all(
                            color: AppColors.accent,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              size: 13,
                              color: AppColors.soilBrown,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              l10n.agentActionTakenBadge,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (step.elapsedMs != null && showDebugDetails)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${step.elapsedMs}ms',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
                if (showDebugDetails) ...[
                  const SizedBox(height: 4),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${step.toolName}(${step.debugArgs ?? const {}})'
                        '${step.debugResultBytes != null ? ' -> ${step.debugResultBytes} B' : ''}'
                        '${step.errorCode != null ? ' [err:${step.errorCode}]' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
