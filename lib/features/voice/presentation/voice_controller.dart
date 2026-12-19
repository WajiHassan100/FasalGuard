import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_provider.dart';
import '../../agent/domain/agent_model.dart';
import '../../agent/domain/agent_runner.dart';
import '../../agent/presentation/agent_session_provider.dart';
import '../domain/silence_detector.dart';
import '../domain/speech_output.dart';
import '../domain/speech_transcriber.dart';
import '../domain/voice_confirmation_gate.dart';
import '../domain/voice_recorder.dart';
import '../domain/voice_rules.dart';
import 'voice_providers.dart';

/// Live state machine phase for the Voice Assistant flow.
enum VoicePhase {
  idle,
  checkingPermission,
  listening,
  transcribing,
  thinking,
  speaking,
}

/// Typed, localized UI error categories for voice capture, transcription, and actions.
enum VoiceUiError {
  micPermissionDenied,
  micPermissionPermanentlyDenied,
  recorderFailed,
  tooShort,
  noSpeech,
  unclearAudio,
  interrupted,
  offline,
  timeout,
  rateLimited,
  blocked,
  modelUnavailable,
  transcriptionFailed,
  toolExecutionFailed,
}

/// Associates a captured confirmation card with the assistant message that triggered it.
@immutable
class VoiceConfirmationAttachment {
  const VoiceConfirmationAttachment({
    required this.request,
    required this.assistantEntryId,
  });

  final VoiceConfirmationRequest request;
  final String? assistantEntryId;

  VoiceConfirmationAttachment copyWith({
    VoiceConfirmationRequest? request,
    String? assistantEntryId,
  }) {
    return VoiceConfirmationAttachment(
      request: request ?? this.request,
      assistantEntryId: assistantEntryId ?? this.assistantEntryId,
    );
  }
}

/// Non-PII timing measurements for the latest voice turn (milliseconds).
@immutable
class VoiceTurnLatency {
  const VoiceTurnLatency({
    this.transcribeMs,
    this.agentMs,
    this.ttsStartMs,
  });

  final int? transcribeMs;
  final int? agentMs;
  final int? ttsStartMs;
}

/// Complete reactive UI state for Screen 9 (Voice Assistant).
@immutable
class VoiceControllerState {
  const VoiceControllerState({
    this.phase = VoicePhase.idle,
    this.silenceSnapshot,
    this.waveformLevels = const <double>[],
    this.consentPromptPending = false,
    this.confirmations = const <VoiceConfirmationAttachment>[],
    this.confirmingRequestIds = const <String>{},
    this.speakingEntryId,
    this.urduTtsAvailability = TtsLanguageAvailability.unknown,
    this.missingUrduNoticeVisible = false,
    this.uiError,
    this.lastLatency,
  });

  final VoicePhase phase;
  final SilenceSnapshot? silenceSnapshot;
  final List<double> waveformLevels;
  final bool consentPromptPending;
  final List<VoiceConfirmationAttachment> confirmations;
  final Set<String> confirmingRequestIds;
  final String? speakingEntryId;
  final TtsLanguageAvailability urduTtsAvailability;
  final bool missingUrduNoticeVisible;
  final VoiceUiError? uiError;
  final VoiceTurnLatency? lastLatency;

  bool get isBusy =>
      phase == VoicePhase.checkingPermission ||
      phase == VoicePhase.listening ||
      phase == VoicePhase.transcribing ||
      phase == VoicePhase.thinking;

  VoiceControllerState copyWith({
    VoicePhase? phase,
    SilenceSnapshot? silenceSnapshot,
    bool clearSilenceSnapshot = false,
    List<double>? waveformLevels,
    bool? consentPromptPending,
    List<VoiceConfirmationAttachment>? confirmations,
    Set<String>? confirmingRequestIds,
    String? speakingEntryId,
    bool clearSpeakingEntry = false,
    TtsLanguageAvailability? urduTtsAvailability,
    bool? missingUrduNoticeVisible,
    VoiceUiError? uiError,
    bool clearUiError = false,
    VoiceTurnLatency? lastLatency,
  }) {
    return VoiceControllerState(
      phase: phase ?? this.phase,
      silenceSnapshot: clearSilenceSnapshot
          ? null
          : (silenceSnapshot ?? this.silenceSnapshot),
      waveformLevels: waveformLevels ?? this.waveformLevels,
      consentPromptPending: consentPromptPending ?? this.consentPromptPending,
      confirmations: confirmations ?? this.confirmations,
      confirmingRequestIds: confirmingRequestIds ?? this.confirmingRequestIds,
      speakingEntryId:
          clearSpeakingEntry ? null : (speakingEntryId ?? this.speakingEntryId),
      urduTtsAvailability: urduTtsAvailability ?? this.urduTtsAvailability,
      missingUrduNoticeVisible:
          missingUrduNoticeVisible ?? this.missingUrduNoticeVisible,
      uiError: clearUiError ? null : (uiError ?? this.uiError),
      lastLatency: lastLatency ?? this.lastLatency,
    );
  }
}

/// Orchestrates pause-tolerant voice capture, transcription, gated agent turns,
/// confirmation actions, transcript editing, and verified speech output.
class VoiceController extends Notifier<VoiceControllerState> {
  static const int _maxWaveformBars = 28;

  StreamSubscription<double>? _amplitudeSub;
  StreamSubscription<void>? _interruptionSub;
  StreamSubscription<SpeechOutputState>? _ttsStateSub;
  StreamSubscription<TtsLanguageAvailability>? _urduAvailSub;

  SilenceDetector? _detector;
  VoiceRecorder? _recorder;
  SpeechOutput? _speechOutput;
  String? _activeTempFilePath;
  bool _finishingCapture = false;
  int _generation = 0;
  int _speechToken = 0;

  @override
  VoiceControllerState build() {
    final recorder = ref.watch(voiceRecorderProvider);
    final speechOutput = ref.watch(speechOutputProvider);
    _recorder = recorder;
    _speechOutput = speechOutput;

    _ttsStateSub = speechOutput.stateStream.listen((ttsState) {
      if (!ref.mounted) return;
      if (ttsState == SpeechOutputState.idle &&
          state.phase == VoicePhase.speaking) {
        state = state.copyWith(
          phase: VoicePhase.idle,
          clearSpeakingEntry: true,
        );
      }
    });
    _urduAvailSub = speechOutput.urduAvailabilityStream.listen((avail) {
      if (!ref.mounted) return;
      state = state.copyWith(
        urduTtsAvailability: avail,
        missingUrduNoticeVisible: avail == TtsLanguageAvailability.missing,
      );
    });

    ref.onDispose(() {
      _generation += 1;
      unawaited(_cleanupEverythingOnDispose(recorder, speechOutput));
    });

    return VoiceControllerState(
      urduTtsAvailability: speechOutput.currentUrduAvailability,
    );
  }

  Future<void> _cleanupEverythingOnDispose(
    VoiceRecorder recorder,
    SpeechOutput speechOutput,
  ) async {
    await _cancelCaptureSubscriptions();
    await _ttsStateSub?.cancel();
    _ttsStateSub = null;
    await _urduAvailSub?.cancel();
    _urduAvailSub = null;
    final pendingPath = _activeTempFilePath;
    _activeTempFilePath = null;
    await speechOutput.stop();
    await recorder.cancelAndDiscard();
    await recorder.deleteTempFile(pendingPath);
  }

  Future<void> _cancelCaptureSubscriptions() async {
    final ampSub = _amplitudeSub;
    final intSub = _interruptionSub;
    _amplitudeSub = null;
    _interruptionSub = null;
    if (ampSub != null) {
      unawaited(ampSub.cancel());
    }
    if (intSub != null) {
      unawaited(intSub.cancel());
    }
  }

  /// Checks whether the device has a usable Urdu TTS voice installed.
  Future<TtsLanguageAvailability> checkUrduVoiceAvailability() async {
    if (!ref.mounted) return TtsLanguageAvailability.unknown;
    final defaultOutput = ref.read(speechOutputProvider);
    final speechOutput = _speechOutput ?? defaultOutput;
    final result = await speechOutput.checkUrduAvailability();
    if (!ref.mounted) return result;
    state = state.copyWith(
      urduTtsAvailability: result,
      missingUrduNoticeVisible: result == TtsLanguageAvailability.missing,
    );
    return result;
  }

  /// Primary microphone tap action.
  Future<void> onMicPressed() async {
    if (state.phase == VoicePhase.transcribing ||
        state.phase == VoicePhase.thinking ||
        state.phase == VoicePhase.checkingPermission) {
      return;
    }

    if (state.phase == VoicePhase.listening) {
      await stopListeningManually();
      return;
    }

    if (state.phase == VoicePhase.speaking) {
      await stopSpeaking();
    }

    state = state.copyWith(clearUiError: true);

    final settings = ref.read(voiceSettingsProvider);
    if (!settings.voiceConsentAccepted) {
      state = state.copyWith(consentPromptPending: true);
      return;
    }

    await startListening();
  }

  /// Persists the privacy disclosure approval and opens listening immediately.
  Future<void> acceptPrivacyConsentAndStart() async {
    await ref.read(voiceSettingsProvider.notifier).acceptPrivacyConsent();
    if (!ref.mounted) return;
    state = state.copyWith(consentPromptPending: false);
    await startListening();
  }

  /// Dismisses the privacy sheet without recording anything.
  void declinePrivacyConsent() {
    state = state.copyWith(consentPromptPending: false);
  }

  /// Requests microphone permission, starts 16 kHz mono WAV capture, and monitors silence.
  Future<void> startListening() async {
    if (state.phase == VoicePhase.listening ||
        state.phase == VoicePhase.transcribing ||
        state.phase == VoicePhase.thinking) {
      return;
    }

    if (state.phase == VoicePhase.speaking) {
      await stopSpeaking();
    }

    final gen = _generation;
    state = state.copyWith(
      phase: VoicePhase.checkingPermission,
      clearUiError: true,
      clearSilenceSnapshot: true,
      waveformLevels: const <double>[],
    );

    final recorder = ref.read(voiceRecorderProvider);
    final MicPermissionStatus perm;
    try {
      perm = await recorder.checkOrRequestPermission();
    } catch (_) {
      if (!ref.mounted || gen != _generation) return;
      state = state.copyWith(
        phase: VoicePhase.idle,
        uiError: VoiceUiError.recorderFailed,
      );
      return;
    }

    if (!ref.mounted || gen != _generation) return;
    if (perm == MicPermissionStatus.denied) {
      state = state.copyWith(
        phase: VoicePhase.idle,
        uiError: VoiceUiError.micPermissionDenied,
      );
      return;
    }
    if (perm == MicPermissionStatus.permanentlyDenied) {
      state = state.copyWith(
        phase: VoicePhase.idle,
        uiError: VoiceUiError.micPermissionPermanentlyDenied,
      );
      return;
    }

    final settings = ref.read(voiceSettingsProvider);
    final detector = SilenceDetector(
      silenceTimeout: settings.silenceTimeout.duration,
    );
    _detector = detector;
    _finishingCapture = false;

    String? startedPath;
    try {
      startedPath = await recorder.startRecording();
      if (!ref.mounted || gen != _generation) {
        await recorder.cancelAndDiscard();
        await recorder.deleteTempFile(startedPath);
        return;
      }
      _activeTempFilePath = startedPath;
      state = state.copyWith(
        phase: VoicePhase.listening,
        silenceSnapshot: detector.currentSnapshot,
        waveformLevels: const <double>[],
        clearUiError: true,
      );

      await _cancelCaptureSubscriptions();
      _amplitudeSub = recorder.amplitudeDbStream.listen(
        (dbfs) {
          if (!ref.mounted || gen != _generation || _finishingCapture) return;
          final now = ref.read(voiceNowProvider)();
          final snapshot = detector.addSample(dbfs, now);
          final bars = List<double>.of(state.waveformLevels)
            ..add(snapshot.normalizedLevel);
          if (bars.length > _maxWaveformBars) {
            bars.removeRange(0, bars.length - _maxWaveformBars);
          }
          state = state.copyWith(
            silenceSnapshot: snapshot,
            waveformLevels: List<double>.unmodifiable(bars),
          );
          if (snapshot.isEnded) {
            unawaited(
              _finishCapture(
                snapshot.endReason ?? SilenceEndReason.silenceTimeout,
                expectedGen: gen,
                captureElapsed: snapshot.elapsed,
              ),
            );
          }
        },
        onError: (_) {
          if (!ref.mounted || gen != _generation || _finishingCapture) return;
          unawaited(_abortListeningWithError(VoiceUiError.recorderFailed));
        },
      );

      _interruptionSub = recorder.interruptionStream.listen((_) {
        if (!ref.mounted || gen != _generation || _finishingCapture) return;
        unawaited(_abortListeningWithError(VoiceUiError.interrupted));
      });
    } catch (_) {
      await _cancelCaptureSubscriptions();
      await recorder.cancelAndDiscard();
      await recorder.deleteTempFile(startedPath);
      _activeTempFilePath = null;
      _detector = null;
      if (!ref.mounted || gen != _generation) return;
      state = state.copyWith(
        phase: VoicePhase.idle,
        clearSilenceSnapshot: true,
        waveformLevels: const <double>[],
        uiError: VoiceUiError.recorderFailed,
      );
    }
  }

  /// Manually ends active listening and submits captured speech if long enough.
  Future<void> stopListeningManually() async {
    if (state.phase != VoicePhase.listening || _finishingCapture) {
      return;
    }
    final detector = _detector;
    final snapshot = detector?.stopManually();
    await _finishCapture(
      snapshot?.endReason ?? SilenceEndReason.manualStop,
      expectedGen: _generation,
      manualStop: true,
      captureElapsed: snapshot?.elapsed ?? Duration.zero,
    );
  }

  /// Cancels active listening, stops any agent/TTS activity, and deletes temp audio.
  Future<void> cancelListening() async {
    _generation += 1;
    _finishingCapture = false;
    _detector = null;
    await _cancelCaptureSubscriptions();
    final recorder = _recorder;
    final pendingPath = _activeTempFilePath;
    _activeTempFilePath = null;
    if (recorder != null) {
      await recorder.cancelAndDiscard();
      await recorder.deleteTempFile(pendingPath);
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      phase: VoicePhase.idle,
      clearSilenceSnapshot: true,
      waveformLevels: const <double>[],
    );
  }

  Future<void> _abortListeningWithError(VoiceUiError error) async {
    _generation += 1;
    _finishingCapture = false;
    _detector = null;
    await _cancelCaptureSubscriptions();
    final recorder = _recorder;
    final pendingPath = _activeTempFilePath;
    _activeTempFilePath = null;
    if (recorder != null) {
      await recorder.cancelAndDiscard();
      await recorder.deleteTempFile(pendingPath);
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      phase: VoicePhase.idle,
      clearSilenceSnapshot: true,
      waveformLevels: const <double>[],
      uiError: error,
    );
  }

  Future<void> _finishCapture(
    SilenceEndReason endReason, {
    required int expectedGen,
    bool manualStop = false,
    Duration captureElapsed = Duration.zero,
  }) async {
    if (_finishingCapture || expectedGen != _generation || !ref.mounted) return;
    _finishingCapture = true;
    final snapshot = _detector?.currentSnapshot;
    _detector = null;

    if (kDebugMode) {
      debugPrint(
        '[VoiceController] capture end reason=${endReason.name} manual=$manualStop elapsedMs=${captureElapsed.inMilliseconds} speechMs=${snapshot?.speechDuration.inMilliseconds ?? 0} floorDb=${snapshot?.noiseFloorDb.toStringAsFixed(1)} threshDb=${snapshot?.startThresholdDb.toStringAsFixed(1)}',
      );
    }

    final defaultRecorder = ref.read(voiceRecorderProvider);
    final recorder = _recorder ?? defaultRecorder;
    final isEmptyOrShort = endReason == SilenceEndReason.noSpeech ||
        (endReason == SilenceEndReason.tooShort &&
            (!manualStop ||
                captureElapsed < VoiceRules.minManualRecordingDuration));
    if (!isEmptyOrShort) {
      state = state.copyWith(
        phase: VoicePhase.transcribing,
        clearSilenceSnapshot: true,
        waveformLevels: const <double>[],
        clearUiError: true,
      );
    }

    await _cancelCaptureSubscriptions();
    if (!ref.mounted || expectedGen != _generation) {
      _finishingCapture = false;
      return;
    }

    if (isEmptyOrShort) {
      final path = _activeTempFilePath;
      _activeTempFilePath = null;
      await recorder.cancelAndDiscard();
      await recorder.deleteTempFile(path);
      _finishingCapture = false;
      if (!ref.mounted || expectedGen != _generation) return;
      state = state.copyWith(
        phase: VoicePhase.idle,
        clearSilenceSnapshot: true,
        waveformLevels: const <double>[],
        uiError: endReason == SilenceEndReason.noSpeech
            ? VoiceUiError.noSpeech
            : VoiceUiError.tooShort,
      );
      return;
    }

    RecordedAudioClip? clip;
    String? tempPath = _activeTempFilePath;
    try {
      clip = await recorder.stopRecording();
      tempPath = clip?.filePath ?? tempPath;

      if (!ref.mounted || expectedGen != _generation) {
        return;
      }

      if (clip == null || clip.bytes.lengthInBytes < 1600) {
        state = state.copyWith(
          phase: VoicePhase.idle,
          uiError: VoiceUiError.tooShort,
        );
        return;
      }

      final uiLanguage = ref.read(localeControllerProvider);
      final transcribeStart = ref.read(voiceNowProvider)();

      if (kDebugMode) {
        debugPrint(
          '[VoiceController] Transcribing audio clip (bytes=${clip.bytes.lengthInBytes}, mime=${clip.mimeType})',
        );
      }

      final transcription = await ref.read(speechTranscriberProvider).transcribe(
            audioBytes: clip.bytes,
            mimeType: clip.mimeType,
            uiLanguage: uiLanguage,
          );
      final transcribeMs =
          ref.read(voiceNowProvider)().difference(transcribeStart).inMilliseconds;

      if (kDebugMode) {
        debugPrint(
          '[VoiceController] Transcription done (ms=$transcribeMs, usable=${transcription.isUsable}, lang=${transcription.language.id})',
        );
      }

      if (!ref.mounted || expectedGen != _generation) {
        return;
      }

      if (!transcription.isUsable) {
        state = state.copyWith(
          phase: VoicePhase.idle,
          uiError: VoiceUiError.unclearAudio,
          lastLatency: VoiceTurnLatency(transcribeMs: transcribeMs),
        );
        return;
      }

      await _runAgentTurn(
        text: transcription.transcript,
        isVoiceOrigin: true,
        spokenLanguage: transcription.language,
        transcribeMs: transcribeMs,
        expectedGen: expectedGen,
      );
    } on AgentError catch (e) {
      if (!ref.mounted || expectedGen != _generation) return;
      state = state.copyWith(
        phase: VoicePhase.idle,
        uiError: _mapAgentErrorToVoiceError(e.type),
      );
    } catch (_) {
      if (!ref.mounted || expectedGen != _generation) return;
      state = state.copyWith(
        phase: VoicePhase.idle,
        uiError: VoiceUiError.transcriptionFailed,
      );
    } finally {
      _activeTempFilePath = null;
      _finishingCapture = false;
      await recorder.deleteTempFile(tempPath);
    }
  }

  /// Sends a plain typed message without forcing voice gate / auto-speak behavior.
  Future<void> sendTypedQuery(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isBusy) return;
    if (state.phase == VoicePhase.speaking) {
      await stopSpeaking();
    }
    state = state.copyWith(clearUiError: true);
    await _runAgentTurn(
      text: trimmed,
      isVoiceOrigin: false,
      expectedGen: _generation,
    );
  }

  /// Replaces the most recent user transcript bubble in memory and re-runs the agent.
  Future<bool> editAndResendLastTranscript(String editedText) async {
    final trimmed = editedText.trim();
    if (trimmed.isEmpty || state.isBusy) return false;
    if (state.phase == VoicePhase.speaking) {
      await stopSpeaking();
    }

    final sessionState = ref.read(agentSessionProvider);
    AgentChatEntry? lastUser;
    for (final msg in sessionState.messages.reversed) {
      if (msg.isUser) {
        lastUser = msg;
        break;
      }
    }
    final preserveVoiceOrigin = lastUser?.isVoiceOrigin ?? true;

    final sessionNotifier = ref.read(agentSessionProvider.notifier);
    if (!sessionNotifier.rewindLastUserTurn()) {
      return false;
    }

    final remainingIds = ref
        .read(agentSessionProvider)
        .messages
        .map((m) => m.id)
        .toSet();
    final filteredConfirmations = state.confirmations
        .where(
          (item) =>
              item.assistantEntryId == null ||
              remainingIds.contains(item.assistantEntryId),
        )
        .toList(growable: false);

    state = state.copyWith(
      confirmations: List<VoiceConfirmationAttachment>.unmodifiable(
        filteredConfirmations,
      ),
      clearUiError: true,
    );

    await _runAgentTurn(
      text: trimmed,
      isVoiceOrigin: preserveVoiceOrigin,
      spokenLanguage: preserveVoiceOrigin &&
              SpeechTextSanitizer.containsUrduScript(trimmed)
          ? DetectedSpeechLanguage.ur
          : null,
      expectedGen: _generation,
    );
    return true;
  }

  Future<void> _runAgentTurn({
    required String text,
    required bool isVoiceOrigin,
    DetectedSpeechLanguage? spokenLanguage,
    int? transcribeMs,
    required int expectedGen,
  }) async {
    state = state.copyWith(
      phase: VoicePhase.thinking,
      clearUiError: true,
    );

    final uiLanguage = ref.read(localeControllerProvider);
    final replyLocaleCode = isVoiceOrigin
        ? resolveVoiceReplyLocaleCode(
            uiLanguage,
            spokenLanguage: spokenLanguage,
          )
        : uiLanguage.storageCode;

    final priorEntryIds =
        ref.read(agentSessionProvider).messages.map((m) => m.id).toSet();

    final pendingFromTurn = <VoiceConfirmationRequest>[];
    AgentRunner? voiceRunner;
    if (isVoiceOrigin) {
      final gate = ref.read(voiceConfirmationGateProvider);
      final gatedRegistry = gate.wrapRegistry(
        onPendingRequest: pendingFromTurn.add,
      );
      voiceRunner = ref.read(voiceRunnerFactoryProvider)(gatedRegistry);
    }

    final agentStart = ref.read(voiceNowProvider)();
    final String? systemHints = isVoiceOrigin &&
            (uiLanguage == AppLanguage.romanUrdu ||
                (uiLanguage == AppLanguage.english &&
                    spokenLanguage == DetectedSpeechLanguage.ur))
        ? 'For spoken voice clarity, write this voice reply in clear simple Urdu (Arabic script).'
        : null;

    await ref.read(agentSessionProvider.notifier).send(
          text,
          inputMode: isVoiceOrigin ? AgentInputMode.voice : AgentInputMode.text,
          localeOverride: replyLocaleCode,
          runnerOverride: voiceRunner,
          systemContextHints: systemHints,
          isVoiceOrigin: isVoiceOrigin,
        );

    final agentMs =
        ref.read(voiceNowProvider)().difference(agentStart).inMilliseconds;

    if (!ref.mounted || expectedGen != _generation) return;

    final sessionAfter = ref.read(agentSessionProvider);
    if (kDebugMode) {
      debugPrint(
        '[VoiceController] Agent turn finished (ms=$agentMs, error=${sessionAfter.error?.type.name ?? 'none'}, confirmations=${pendingFromTurn.length})',
      );
    }

    if (sessionAfter.error != null) {
      state = state.copyWith(
        phase: VoicePhase.idle,
        lastLatency: VoiceTurnLatency(
          transcribeMs: transcribeMs,
          agentMs: agentMs,
        ),
      );
      return;
    }

    AgentChatEntry? newAssistantEntry;
    for (final entry in sessionAfter.messages.reversed) {
      if (!entry.isUser && !priorEntryIds.contains(entry.id)) {
        newAssistantEntry = entry;
        break;
      }
    }

    var updatedConfirmations = state.confirmations;
    if (newAssistantEntry != null && pendingFromTurn.isNotEmpty) {
      updatedConfirmations = List<VoiceConfirmationAttachment>.unmodifiable(
        <VoiceConfirmationAttachment>[
          ...state.confirmations,
          for (final req in pendingFromTurn)
            VoiceConfirmationAttachment(
              request: req,
              assistantEntryId: newAssistantEntry.id,
            ),
        ],
      );
    }

    state = state.copyWith(
      confirmations: updatedConfirmations,
      lastLatency: VoiceTurnLatency(
        transcribeMs: transcribeMs,
        agentMs: agentMs,
      ),
    );

    final settings = ref.read(voiceSettingsProvider);
    final shouldAutoSpeak = isVoiceOrigin &&
        settings.autoSpeakVoiceReplies &&
        newAssistantEntry != null &&
        !newAssistantEntry.unverifiedFigures &&
        newAssistantEntry.text.trim().isNotEmpty;

    if (shouldAutoSpeak) {
      await playEntryAudio(
        newAssistantEntry,
        ignoreUnverifiedGuard: false,
        transcribeMs: transcribeMs,
        agentMs: agentMs,
      );
    } else {
      state = state.copyWith(phase: VoicePhase.idle);
    }
  }

  /// Plays an assistant reply aloud (`ignoreUnverifiedGuard` allows manual `"Listen anyway"`).
  Future<void> playEntryAudio(
    AgentChatEntry entry, {
    bool ignoreUnverifiedGuard = true,
    int? transcribeMs,
    int? agentMs,
  }) async {
    if (entry.unverifiedFigures && !ignoreUnverifiedGuard) {
      state = state.copyWith(phase: VoicePhase.idle);
      return;
    }
    if (entry.text.trim().isEmpty) {
      state = state.copyWith(phase: VoicePhase.idle);
      return;
    }

    final gen = _generation;
    final speechToken = ++_speechToken;
    final speechOutput = ref.read(speechOutputProvider);
    final settings = ref.read(voiceSettingsProvider);
    final containsUrdu = SpeechTextSanitizer.containsUrduScript(entry.text);
    final replyLangCode = entry.isVoiceOrigin
        ? resolveVoiceReplyLocaleCode(
            ref.read(localeControllerProvider),
            spokenLanguage: containsUrdu ? DetectedSpeechLanguage.ur : null,
          )
        : (containsUrdu
            ? 'ur'
            : ref.read(localeControllerProvider).storageCode);

    final ttsCallStart = ref.read(voiceNowProvider)();
    state = state.copyWith(
      phase: VoicePhase.speaking,
      speakingEntryId: entry.id,
    );

    final res = await speechOutput.speak(
      entry.text,
      languageCode: replyLangCode,
      speed: settings.speechSpeed,
    );

    if (!ref.mounted || gen != _generation || speechToken != _speechToken) {
      return;
    }

    if (res.missingUrduVoice) {
      state = state.copyWith(
        phase: VoicePhase.idle,
        clearSpeakingEntry: true,
        urduTtsAvailability: TtsLanguageAvailability.missing,
        missingUrduNoticeVisible: true,
      );
      return;
    }

    if (!res.started) {
      state = state.copyWith(
        phase: VoicePhase.idle,
        clearSpeakingEntry: true,
      );
      return;
    }

    final ttsStartMs =
        ref.read(voiceNowProvider)().difference(ttsCallStart).inMilliseconds;
    state = state.copyWith(
      lastLatency: VoiceTurnLatency(
        transcribeMs: transcribeMs ?? state.lastLatency?.transcribeMs,
        agentMs: agentMs ?? state.lastLatency?.agentMs,
        ttsStartMs: ttsStartMs,
      ),
    );
  }

  /// Stops TTS playback immediately without discarding conversation state.
  Future<void> stopSpeaking() async {
    _speechToken += 1;
    final speechOutput = _speechOutput;
    if (speechOutput != null) {
      await speechOutput.stop();
    }
    if (!ref.mounted) return;
    if (state.phase == VoicePhase.speaking) {
      state = state.copyWith(
        phase: VoicePhase.idle,
        clearSpeakingEntry: true,
      );
    } else {
      state = state.copyWith(clearSpeakingEntry: true);
    }
  }

  /// Confirms a gated tool request, executing it through `baseRegistry` and appending a real step.
  Future<VoiceConfirmationExecution?> confirmToolRequest(
    String requestId, {
    String? doneMessage,
    String? modelConfirmedNote,
  }) async {
    if (state.confirmingRequestIds.contains(requestId)) {
      return null;
    }
    final index = state.confirmations.indexWhere(
      (a) => a.request.id == requestId,
    );
    if (index == -1) return null;
    final attachment = state.confirmations[index];
    if (attachment.request.status != VoiceConfirmationStatus.pending) {
      return null;
    }

    final nextBusy = <String>{...state.confirmingRequestIds, requestId};
    state = state.copyWith(
      confirmingRequestIds: Set<String>.unmodifiable(nextBusy),
      clearUiError: true,
    );

    try {
      final gate = ref.read(voiceConfirmationGateProvider);
      final replyLocaleCode = resolveVoiceReplyLocaleCode(
        ref.read(localeControllerProvider),
      );
      final execution = await gate.confirm(
        attachment.request,
        localeCode: replyLocaleCode,
      );
      if (!ref.mounted) return execution;

      final updatedList = List<VoiceConfirmationAttachment>.of(state.confirmations);
      updatedList[index] = attachment.copyWith(request: execution.request);

      final reducedBusy = Set<String>.of(state.confirmingRequestIds)
        ..remove(requestId);

      if (execution.toolResult.ok) {
        final fallbackDone = execution.request.kind ==
                VoiceConfirmationKind.createPriceAlert
            ? 'Done! Price alert saved.'
            : 'Done! Spray scheduled.';
        final note = modelConfirmedNote ??
            '[Farmer explicitly confirmed and executed ${execution.request.toolName}: ${execution.toolResult.errorMessageForModel ?? execution.step.params}]';
        ref.read(agentSessionProvider.notifier).appendConfirmationResult(
              step: execution.step,
              displayText: doneMessage ?? fallbackDone,
              modelNoteText: note,
            );
      }

      state = state.copyWith(
        confirmations: List<VoiceConfirmationAttachment>.unmodifiable(updatedList),
        confirmingRequestIds: Set<String>.unmodifiable(reducedBusy),
        uiError: execution.toolResult.ok ? null : VoiceUiError.toolExecutionFailed,
      );
      return execution;
    } catch (_) {
      if (!ref.mounted) return null;
      final reducedBusy = Set<String>.of(state.confirmingRequestIds)
        ..remove(requestId);
      state = state.copyWith(
        confirmingRequestIds: Set<String>.unmodifiable(reducedBusy),
        uiError: VoiceUiError.toolExecutionFailed,
      );
      return null;
    }
  }

  /// Cancels a pending confirmation card cleanly without running side-effect tools.
  void cancelToolRequest(
    String requestId, {
    String? modelCancelledNote,
    String? ackText,
  }) {
    final index = state.confirmations.indexWhere(
      (a) => a.request.id == requestId,
    );
    if (index == -1) return;
    final attachment = state.confirmations[index];
    if (attachment.request.status != VoiceConfirmationStatus.pending) {
      return;
    }

    final gate = ref.read(voiceConfirmationGateProvider);
    final updatedReq = gate.cancel(attachment.request);
    final updatedList = List<VoiceConfirmationAttachment>.of(state.confirmations);
    updatedList[index] = attachment.copyWith(request: updatedReq);

    ref.read(agentSessionProvider.notifier).appendCancellationNote(
          modelNoteText: modelCancelledNote ??
              '[Farmer tapped Cancel on the pending ${attachment.request.toolName} confirmation card. Nothing was saved or scheduled.]',
          ackText: ackText ?? 'Cancelled.',
        );

    state = state.copyWith(
      confirmations: List<VoiceConfirmationAttachment>.unmodifiable(updatedList),
    );
  }

  /// Opens the app permissions settings screen so blocked mic access can be re-enabled.
  Future<bool> openMicAppSettings() {
    return ref.read(voiceRecorderProvider).openAppSettings();
  }

  /// Opens the device Text-to-Speech settings screen to install Urdu voices.
  Future<bool> openSystemTtsSettings() {
    return ref.read(speechOutputProvider).openTtsSettings();
  }

  void dismissError() {
    state = state.copyWith(clearUiError: true);
  }

  void dismissMissingUrduNotice() {
    state = state.copyWith(missingUrduNoticeVisible: false);
  }

  /// Clears conversation memory, pending confirmations, and resets transient audio state.
  Future<void> clearConversation() async {
    await cancelListening();
    await stopSpeaking();
    await ref.read(agentSessionProvider.notifier).clear();
    if (!ref.mounted) return;
    state = state.copyWith(
      confirmations: const <VoiceConfirmationAttachment>[],
      confirmingRequestIds: const <String>{},
      clearUiError: true,
      clearSpeakingEntry: true,
      clearSilenceSnapshot: true,
      waveformLevels: const <double>[],
    );
  }

  /// Must be called on lifecycle pause/background or leaving the screen so mic/TTS always stop.
  Future<void> onAppBackgrounded() async {
    await cancelListening();
    await stopSpeaking();
  }

  VoiceUiError _mapAgentErrorToVoiceError(AgentErrorType type) {
    return switch (type) {
      AgentErrorType.offline => VoiceUiError.offline,
      AgentErrorType.timeout => VoiceUiError.timeout,
      AgentErrorType.quotaOrRateLimited => VoiceUiError.rateLimited,
      AgentErrorType.blockedBySafety => VoiceUiError.blocked,
      AgentErrorType.modelUnavailable => VoiceUiError.modelUnavailable,
      AgentErrorType.cancelled => VoiceUiError.interrupted,
      AgentErrorType.invalidResponse => VoiceUiError.transcriptionFailed,
    };
  }
}

final voiceControllerProvider =
    NotifierProvider<VoiceController, VoiceControllerState>(
  VoiceController.new,
);
