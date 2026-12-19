import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../agent/domain/agent_model.dart';
import '../../agent/presentation/agent_session_provider.dart';
import '../../notifications/presentation/notification_permission_prompt.dart';
import '../domain/speech_output.dart';
import '../domain/voice_confirmation_gate.dart';
import 'voice_controller.dart';
import 'voice_providers.dart';
import 'widgets/voice_controls_dock.dart';
import 'widgets/voice_message_widgets.dart';
import 'widgets/voice_sheets.dart';

/// Screen 9: Pause-tolerant Urdu/English Voice Assistant backed by verified tool execution.
class VoiceAssistantScreen extends ConsumerStatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  ConsumerState<VoiceAssistantScreen> createState() =>
      _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends ConsumerState<VoiceAssistantScreen>
    with WidgetsBindingObserver {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final VoiceController _voiceController;
  bool _keyboardMode = false;
  bool _consentSheetOpen = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _voiceController = ref.read(voiceControllerProvider.notifier);
    _lastMessageCount = ref.read(agentSessionProvider).messages.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_voiceController.checkUrduVoiceAvailability());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(_voiceController.onAppBackgrounded());
    } else if (state == AppLifecycleState.resumed) {
      final voiceState = ref.read(voiceControllerProvider);
      if (voiceState.urduTtsAvailability == TtsLanguageAvailability.missing) {
        unawaited(_voiceController.checkUrduVoiceAvailability());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _textController.dispose();
    _scrollController.dispose();
    unawaited(_voiceController.onAppBackgrounded());
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: AppTokens.transitionMedium,
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _openConsentSheetIfNeeded() async {
    if (!mounted || _consentSheetOpen) return;
    _consentSheetOpen = true;
    try {
      final accepted = await showVoicePrivacyConsentSheet(context);
      if (!mounted) return;
      if (accepted == true) {
        await _voiceController.acceptPrivacyConsentAndStart();
      } else {
        _voiceController.declinePrivacyConsent();
      }
    } finally {
      _consentSheetOpen = false;
    }
  }

  Future<void> _handleEditTranscript(AgentChatEntry entry) async {
    final edited = await showVoiceEditTranscriptDialog(
      context,
      initialText: entry.text,
    );
    if (!mounted || edited == null) return;
    await _voiceController.editAndResendLastTranscript(edited);
  }

  String? _lastUserEntryId(List<AgentChatEntry> messages) {
    for (final entry in messages.reversed) {
      if (entry.isUser) return entry.id;
    }
    return null;
  }

  String _localizeVoiceError(AppLocalizations l10n, VoiceUiError error) {
    return switch (error) {
      VoiceUiError.micPermissionDenied => l10n.voiceErrMicDenied,
      VoiceUiError.micPermissionPermanentlyDenied =>
        l10n.voiceErrMicPermanentlyDenied,
      VoiceUiError.recorderFailed => l10n.voiceErrRecorderFailed,
      VoiceUiError.tooShort => l10n.voiceErrTooShort,
      VoiceUiError.noSpeech => l10n.voiceErrNoSpeech,
      VoiceUiError.unclearAudio => l10n.voiceErrUnclearAudio,
      VoiceUiError.interrupted => l10n.voiceErrInterrupted,
      VoiceUiError.offline => l10n.voiceErrOffline,
      VoiceUiError.timeout => l10n.voiceErrTimeout,
      VoiceUiError.rateLimited => l10n.voiceErrRateLimited,
      VoiceUiError.blocked => l10n.voiceErrBlocked,
      VoiceUiError.modelUnavailable => l10n.voiceErrModelUnavailable,
      VoiceUiError.transcriptionFailed => l10n.voiceErrTranscriptionFailed,
      VoiceUiError.toolExecutionFailed => l10n.voiceErrToolFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeLanguage = ref.watch(localeControllerProvider);
    final sessionState = ref.watch(agentSessionProvider);
    final voiceState = ref.watch(voiceControllerProvider);
    final settings = ref.watch(voiceSettingsProvider);

    ref.listen<bool>(
      voiceControllerProvider.select((s) => s.consentPromptPending),
      (prev, next) {
        if (next && prev != true) {
          unawaited(_openConsentSheetIfNeeded());
        }
      },
    );

    if (sessionState.messages.length != _lastMessageCount) {
      _lastMessageCount = sessionState.messages.length;
      _scrollToBottom();
    }

    final isUrduLikeUi = activeLanguage == AppLanguage.urdu ||
        activeLanguage == AppLanguage.romanUrdu;
    final showMissingUrduCard = isUrduLikeUi &&
        voiceState.urduTtsAvailability == TtsLanguageAvailability.missing &&
        voiceState.missingUrduNoticeVisible;

    final lastUserId = _lastUserEntryId(sessionState.messages);
    final voiceError = voiceState.uiError;
    final agentError = sessionState.error;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(
        title: l10n.voiceAssistantLabel,
        actions: [
          IconButton(
            key: const ValueKey('voice_settings_btn'),
            tooltip: l10n.voiceSettingsTitle,
            onPressed: () => showVoiceSettingsSheet(context),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.all(AppTokens.spaceMd),
              children: [
                if (showMissingUrduCard) ...[
                  VoiceMissingUrduCard(
                    onOpenTtsSettings: _voiceController.openSystemTtsSettings,
                    onRecheck: _voiceController.checkUrduVoiceAvailability,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                if (sessionState.messages.isEmpty) ...[
                  _EmptyVoiceOverview(
                    activeLanguage: activeLanguage,
                    onSuggestionTap: (query) =>
                        _voiceController.sendTypedQuery(query),
                  ),
                ] else ...[
                  for (final entry in sessionState.messages) ...[
                    if (entry.isUser)
                      VoiceUserBubble(
                        entry: entry,
                        showEditAction: entry.id == lastUserId,
                        canEdit: !voiceState.isBusy && !sessionState.isRunning,
                        onEditAndResend: () => _handleEditTranscript(entry),
                      )
                    else
                      VoiceAssistantCard(
                        entry: entry,
                        activeLanguage: activeLanguage,
                        confirmations: voiceState.confirmations
                            .where((c) => c.assistantEntryId == entry.id)
                            .toList(growable: false),
                        confirmingRequestIds: voiceState.confirmingRequestIds,
                        isPlayingThisEntry:
                            voiceState.phase == VoicePhase.speaking &&
                            voiceState.speakingEntryId == entry.id,
                        onPlay: () => _voiceController.playEntryAudio(
                          entry,
                          ignoreUnverifiedGuard: true,
                        ),
                        onStop: _voiceController.stopSpeaking,
                        onConfirmRequest: (req) async {
                          final execution = await _voiceController
                              .confirmToolRequest(
                                req.id,
                                doneMessage:
                                    req.kind ==
                                        VoiceConfirmationKind.createPriceAlert
                                    ? l10n.voiceConfirmationDoneAlert
                                    : l10n.voiceConfirmationDoneSpray,
                              );
                          if (execution != null &&
                              execution.toolResult.ok &&
                              context.mounted) {
                            await maybePromptNotificationPermission(
                              context,
                              ref,
                            );
                          }
                        },
                        onCancelRequest: (req) =>
                            _voiceController.cancelToolRequest(req.id),
                        onNavigateRoute: (route) => context.push(route),
                      ),
                    const SizedBox(height: AppTokens.spaceMd),
                  ],
                ],
                if (voiceState.phase == VoicePhase.thinking ||
                    sessionState.isRunning) ...[
                  AppCard.tinted(
                    backgroundColor: AppColors.primaryTint,
                    borderColor: AppColors.primary.withValues(alpha: 0.28),
                    elevation: AppElevationLevel.low,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppTokens.spaceSm),
                            Expanded(
                              child: Text(
                                l10n.voicePhaseThinking,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (sessionState.activeSteps.isNotEmpty) ...[
                          const SizedBox(height: AppTokens.spaceSm),
                          AgentActivityTimeline(
                            steps: sessionState.activeSteps,
                            showHeader: false,
                          ),
                        ] else ...[
                          const SizedBox(height: AppTokens.spaceSm),
                          const ShimmerSkeletonBox(
                            width: double.infinity,
                            height: 12,
                            radius: 6,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                if (voiceError != null) ...[
                  StatusBanner(
                    key: ValueKey('voice_error_banner_${voiceError.name}'),
                    tone: voiceError == VoiceUiError.tooShort ||
                            voiceError == VoiceUiError.noSpeech ||
                            voiceError == VoiceUiError.unclearAudio ||
                            voiceError == VoiceUiError.interrupted
                        ? StatusBannerTone.caution
                        : StatusBannerTone.warning,
                    message: _localizeVoiceError(l10n, voiceError),
                    trailing: voiceError ==
                            VoiceUiError.micPermissionPermanentlyDenied
                        ? TextButton(
                            key: const ValueKey('voice_open_app_settings_btn'),
                            onPressed: _voiceController.openMicAppSettings,
                            child: Text(l10n.voiceOpenAppSettings),
                          )
                        : IconButton(
                            onPressed: _voiceController.dismissError,
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                ],
                if (agentError != null) ...[
                  StatusBanner(
                    key: ValueKey('voice_agent_error_${agentError.type.name}'),
                    tone: agentError.type == AgentErrorType.cancelled
                        ? StatusBannerTone.info
                        : StatusBannerTone.warning,
                    message: AgentActivityTimeline.localizeError(
                      l10n,
                      agentError,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                ],
              ],
            ),
          ),
          VoiceControlsDock(
            state: voiceState,
            settings: settings,
            keyboardMode: _keyboardMode,
            textController: _textController,
            onToggleKeyboardMode: () {
              setState(() => _keyboardMode = !_keyboardMode);
            },
            onMicTap: _voiceController.onMicPressed,
            onCancelListening: _voiceController.cancelListening,
            onStopSpeaking: _voiceController.stopSpeaking,
            onCancelThinking: () => ref.read(agentSessionProvider.notifier).cancel(),
            onSubmitTyped: (rawText) {
              final trimmed = rawText.trim();
              if (trimmed.isEmpty) return;
              _textController.clear();
              unawaited(_voiceController.sendTypedQuery(trimmed));
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyVoiceOverview extends StatelessWidget {
  const _EmptyVoiceOverview({
    required this.activeLanguage,
    required this.onSuggestionTap,
  });

  final AppLanguage activeLanguage;
  final ValueChanged<String> onSuggestionTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final suggestions = <String>[
      l10n.voiceSuggestionSpray,
      l10n.voiceSuggestionWheatRate,
      l10n.voiceSuggestionSprayMildew,
      l10n.voiceSuggestionMedicinePrice,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmptyStateCard(
          icon: Icons.mic_none_rounded,
          illustration: EmptyIllustrationKind.alerts,
          title: l10n.voiceEmptyTitle,
          subtitle: l10n.voiceEmptySubtitle,
        ),
        if (activeLanguage == AppLanguage.romanUrdu) ...[
          const SizedBox(height: AppTokens.spaceMd),
          StatusBanner(
            tone: StatusBannerTone.info,
            message: l10n.voiceUrduScriptHint,
          ),
        ],
        const SizedBox(height: AppTokens.spaceMd),
        SectionHeader(title: l10n.voiceSuggestionsLabel),
        const SizedBox(height: AppTokens.spaceSm),
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceSm,
          children: [
            for (var i = 0; i < suggestions.length; i++)
              ActionChip(
                key: ValueKey('voice_suggestion_chip_$i'),
                avatar: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(suggestions[i]),
                backgroundColor: AppColors.card,
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
                onPressed: () => onSuggestionTap(suggestions[i]),
              ),
          ],
        ),
      ],
    );
  }
}
