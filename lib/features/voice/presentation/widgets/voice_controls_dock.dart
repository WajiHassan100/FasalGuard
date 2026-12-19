import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/silence_detector.dart';
import '../../domain/voice_settings.dart';
import '../voice_controller.dart';

/// Emerald live waveform equalizer rendered while listening.
class VoiceWaveformBars extends StatelessWidget {
  const VoiceWaveformBars({
    super.key,
    required this.levels,
  });

  final List<double> levels;

  @override
  Widget build(BuildContext context) {
    const int barCount = 24;
    final List<double> displayLevels;
    if (levels.length >= barCount) {
      displayLevels = levels.sublist(levels.length - barCount);
    } else {
      displayLevels = <double>[
        ...List<double>.filled(barCount - levels.length, 0.12),
        ...levels,
      ];
    }

    return SizedBox(
      height: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < displayLevels.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: 4,
              height: 8 + (displayLevels[i].clamp(0.05, 1.0) * 30),
              decoration: BoxDecoration(
                color: displayLevels[i] > 0.35
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppTokens.pillRadius),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom Voice / Keyboard interaction bar matching Mockup B Screen 9.
class VoiceControlsDock extends StatelessWidget {
  const VoiceControlsDock({
    super.key,
    required this.state,
    required this.settings,
    required this.keyboardMode,
    required this.textController,
    required this.onToggleKeyboardMode,
    required this.onMicTap,
    required this.onCancelListening,
    required this.onStopSpeaking,
    required this.onCancelThinking,
    required this.onSubmitTyped,
  });

  final VoiceControllerState state;
  final VoiceSettings settings;
  final bool keyboardMode;
  final TextEditingController textController;
  final VoidCallback onToggleKeyboardMode;
  final VoidCallback onMicTap;
  final VoidCallback onCancelListening;
  final VoidCallback onStopSpeaking;
  final VoidCallback onCancelThinking;
  final ValueChanged<String> onSubmitTyped;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.85)),
        ),
        boxShadow: AppTokens.cardShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceSm + 4,
            AppTokens.spaceMd,
            AppTokens.spaceMd,
          ),
          child: switch (state.phase) {
            VoicePhase.listening => _buildListeningDeck(context, l10n, theme),
            VoicePhase.checkingPermission =>
              _buildBusyDeck(l10n.voicePhaseCheckingPermission, null),
            VoicePhase.transcribing => _buildBusyDeck(
                l10n.voicePhaseTranscribing,
                onCancelListening,
              ),
            VoicePhase.thinking => _buildBusyDeck(
                l10n.voicePhaseThinking,
                onCancelThinking,
              ),
            VoicePhase.speaking || VoicePhase.idle => keyboardMode
                ? _buildKeyboardDeck(context, l10n)
                : _buildIdleVoiceDeck(context, l10n, theme),
          },
        ),
      ),
    );
  }

  Widget _buildListeningDeck(
    BuildContext context,
    dynamic l10n,
    ThemeData theme,
  ) {
    final snap = state.silenceSnapshot;
    final isCountingDown = snap != null &&
        snap.stage == SilenceStage.silenceAfterSpeech &&
        settings.silenceTimeout != SilenceTimeoutOption.manual;

    final String statusText;
    if (isCountingDown) {
      statusText = l10n.voicePhasePausedCountdown(
        snap.remainingSeconds.clamp(1, 5),
      );
    } else if (settings.silenceTimeout == SilenceTimeoutOption.manual) {
      statusText = l10n.voicePhaseManualHint;
    } else {
      statusText = l10n.voicePhaseListening;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          statusText,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: AppTokens.spaceSm),
        if (isCountingDown) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.pillRadius),
            child: LinearProgressIndicator(
              key: const ValueKey('voice_silence_countdown_bar'),
              value: snap.countdownProgress.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AppColors.primarySoft,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],
        VoiceWaveformBars(levels: state.waveformLevels),
        const SizedBox(height: AppTokens.spaceMd),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  key: const ValueKey('voice_cancel_recording_btn'),
                  onPressed: onCancelListening,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  label: Text(
                    l10n.voiceCancelRecording,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            _PrimaryMicCircle(
              key: const ValueKey('voice_stop_recording_btn'),
              icon: Icons.stop_rounded,
              semanticLabel: l10n.voiceStopAndSend,
              isActive: true,
              onPressed: onMicTap,
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onMicTap,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    l10n.voiceStopAndSend,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBusyDeck(String label, VoidCallback? onCancel) {
    return Row(
      children: [
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: AppTokens.spaceMd),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (onCancel != null)
          TextButton(
            onPressed: onCancel,
            child: Builder(
              builder: (context) => Text(context.l10n.voiceCancelRecording),
            ),
          ),
      ],
    );
  }

  Widget _buildKeyboardDeck(BuildContext context, dynamic l10n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        IconButton(
          key: const ValueKey('voice_switch_to_mic_btn'),
          onPressed: onToggleKeyboardMode,
          tooltip: l10n.voiceMicButtonLabel,
          icon: const Icon(Icons.mic_rounded, color: AppColors.primary),
        ),
        Expanded(
          child: TextField(
            key: const ValueKey('voice_typed_input'),
            controller: textController,
            textInputAction: TextInputAction.send,
            minLines: 1,
            maxLines: 3,
            onSubmitted: (val) => onSubmitTyped(val),
            decoration: InputDecoration(
              hintText: l10n.voiceTypeInputHint,
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        FilledButton(
          key: const ValueKey('voice_typed_send_btn'),
          onPressed: () => onSubmitTyped(textController.text),
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.all(12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.buttonRadius),
            ),
          ),
          child: const Icon(Icons.send_rounded, size: 20),
        ),
      ],
    );
  }

  Widget _buildIdleVoiceDeck(
    BuildContext context,
    dynamic l10n,
    ThemeData theme,
  ) {
    final isSpeaking = state.phase == VoicePhase.speaking;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isSpeaking) ...[
          Container(
            margin: const EdgeInsets.only(bottom: AppTokens.spaceSm),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceMd,
              vertical: AppTokens.spaceXs + 2,
            ),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppTokens.pillRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.volume_up_rounded,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Flexible(
                  child: Text(
                    l10n.voicePhaseSpeaking,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                TextButton(
                  key: const ValueKey('voice_stop_speaking_btn'),
                  onPressed: onStopSpeaking,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.warningText,
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.voiceStopPlayback),
                ),
              ],
            ),
          ),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              key: const ValueKey('voice_keyboard_toggle_btn'),
              onPressed: onToggleKeyboardMode,
              tooltip: l10n.voiceTypeToggleLabel,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.surfaceTint,
                minimumSize: const Size(
                  AppTokens.touchTargetMin,
                  AppTokens.touchTargetMin,
                ),
              ),
              icon: const Icon(
                Icons.keyboard_alt_outlined,
                color: AppColors.textPrimary,
              ),
            ),
            _PrimaryMicCircle(
              key: const ValueKey('voice_mic_btn'),
              icon: Icons.mic_rounded,
              semanticLabel: l10n.voiceMicButtonLabel,
              isActive: false,
              onPressed: onMicTap,
            ),
            const SizedBox(width: AppTokens.touchTargetMin),
          ],
        ),
      ],
    );
  }
}

class _PrimaryMicCircle extends StatelessWidget {
  const _PrimaryMicCircle({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.isActive,
    required this.onPressed,
  });

  final IconData icon;
  final String semanticLabel;
  final bool isActive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: (isActive ? AppColors.warningRed : AppColors.primary)
              .withValues(alpha: 0.14),
        ),
        padding: const EdgeInsets.all(6),
        child: Material(
          color: isActive ? AppColors.warningRed : AppColors.primary,
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Icon(
              icon,
              size: 32,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
