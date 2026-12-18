import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../domain/voice_settings.dart';
import '../voice_controller.dart';
import '../voice_providers.dart';

/// Shows the one-time privacy notice before sending any microphone audio to Google's AI.
Future<bool?> showVoicePrivacyConsentSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.cardRadius),
      ),
    ),
    builder: (ctx) {
      final l10n = ctx.l10n;
      final theme = Theme.of(ctx);
      return Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.privacy_tip_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Text(
                    l10n.voicePrivacyTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              l10n.voicePrivacyBody,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppTokens.spaceLg),
            PrimaryButton(
              key: const ValueKey('voice_privacy_accept_btn'),
              label: l10n.voicePrivacyAccept,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            SecondaryButton(
              key: const ValueKey('voice_privacy_cancel_btn'),
              label: l10n.voicePrivacyCancel,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
          ],
        ),
      );
    },
  );
}

/// Opens the Voice Assistant settings modal sheet (silence pause, auto-speak, speed, clear, privacy).
Future<void> showVoiceSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.cardRadius),
      ),
    ),
    builder: (_) => const _VoiceSettingsSheetContent(),
  );
}

class _VoiceSettingsSheetContent extends ConsumerWidget {
  const _VoiceSettingsSheetContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(voiceSettingsProvider);
    final settingsNotifier = ref.read(voiceSettingsProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTokens.spaceLg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.voiceSettingsTitle,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Text(
            l10n.voiceSettingsSilenceLabel,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              for (final option in SilenceTimeoutOption.values)
                ChoiceChip(
                  key: ValueKey('voice_silence_opt_${option.id}'),
                  label: Text(switch (option) {
                    SilenceTimeoutOption.sec15 => l10n.voiceSilenceShort,
                    SilenceTimeoutOption.sec20 => l10n.voiceSilenceDefault,
                    SilenceTimeoutOption.sec30 => l10n.voiceSilenceLong,
                    SilenceTimeoutOption.manual => l10n.voiceSilenceManual,
                  }),
                  selected: settings.silenceTimeout == option,
                  onSelected: (_) => settingsNotifier.setSilenceTimeout(option),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          SwitchListTile(
            key: const ValueKey('voice_autospeak_switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.voiceSettingsAutoSpeak,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            value: settings.autoSpeakVoiceReplies,
            activeTrackColor: AppColors.primary,
            onChanged: settingsNotifier.setAutoSpeak,
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            l10n.voiceSettingsSpeedLabel,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            children: [
              for (final speed in TtsSpeedOption.values)
                ChoiceChip(
                  key: ValueKey('voice_speed_opt_${speed.id}'),
                  label: Text(
                    speed == TtsSpeedOption.slow
                        ? l10n.voiceSpeedSlow
                        : l10n.voiceSpeedNormal,
                  ),
                  selected: settings.speechSpeed == speed,
                  onSelected: (_) => settingsNotifier.setSpeechSpeed(speed),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          Text(
            l10n.voiceSettingsQualityLabel,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            children: [
              for (final quality in VoiceQualityOption.values)
                ChoiceChip(
                  key: ValueKey('voice_quality_opt_${quality.id}'),
                  label: Text(
                    quality == VoiceQualityOption.betterOnline
                        ? l10n.voiceQualityBetterOnline
                        : l10n.voiceQualityPhoneVoice,
                  ),
                  selected: settings.voiceQuality == quality,
                  onSelected: (_) async {
                    await settingsNotifier.setVoiceQuality(quality);
                    if (!context.mounted) return;
                    unawaited(
                      ref
                          .read(voiceControllerProvider.notifier)
                          .checkUrduVoiceAvailability(),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          const Divider(color: AppColors.border),
          ListTile(
            key: const ValueKey('voice_view_privacy_tile'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.privacy_tip_outlined,
              color: AppColors.soilBrown,
            ),
            title: Text(l10n.voiceViewPrivacyNotice),
            onTap: () => _showPrivacyDialog(context),
          ),
          ListTile(
            key: const ValueKey('voice_clear_conversation_tile'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.warningText,
            ),
            title: Text(
              l10n.voiceClearConversation,
              style: const TextStyle(
                color: AppColors.warningText,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () => _confirmAndClear(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _showPrivacyDialog(BuildContext context) {
    final l10n = context.l10n;
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.voicePrivacyTitle),
        content: Text(l10n.voicePrivacyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.voiceConfirmButton),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndClear(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.voiceClearConfirmTitle),
        content: Text(l10n.voiceClearConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.voiceCancelButton),
          ),
          TextButton(
            key: const ValueKey('voice_confirm_clear_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.warningText,
            ),
            child: Text(l10n.voiceClearConversation),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(voiceControllerProvider.notifier).clearConversation();
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }
}

/// Dialog letting the farmer edit an inaccurate voice transcript and resend immediately.
Future<String?> showVoiceEditTranscriptDialog(
  BuildContext context, {
  required String initialText,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _EditTranscriptDialog(initialText: initialText),
  );
}

class _EditTranscriptDialog extends StatefulWidget {
  const _EditTranscriptDialog({required this.initialText});

  final String initialText;

  @override
  State<_EditTranscriptDialog> createState() => _EditTranscriptDialogState();
}

class _EditTranscriptDialogState extends State<_EditTranscriptDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.voiceEditDialogTitle),
      content: TextField(
        key: const ValueKey('voice_edit_transcript_field'),
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(
          hintText: l10n.voiceEditDialogHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.voiceCancelButton),
        ),
        FilledButton(
          key: const ValueKey('voice_edit_submit_btn'),
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) return;
            Navigator.of(context).pop(text);
          },
          child: Text(l10n.voiceEditSendButton),
        ),
      ],
    );
  }
}
