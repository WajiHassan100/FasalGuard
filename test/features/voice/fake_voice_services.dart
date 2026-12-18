import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/voice/domain/speech_output.dart';
import 'package:fasalguard/features/voice/domain/speech_transcriber.dart';
import 'package:fasalguard/features/voice/domain/voice_recorder.dart';
import 'package:fasalguard/features/voice/domain/voice_settings.dart';

/// Deterministic [VoiceRecorder] creating real temporary WAV files to assert cleanup.
class FakeVoiceRecorder implements VoiceRecorder {
  FakeVoiceRecorder({
    this.permissionStatus = MicPermissionStatus.granted,
    this.throwOnStart = false,
    Uint8List? audioBytes,
  }) : audioBytes = audioBytes ?? Uint8List.fromList(List<int>.filled(3200, 1));

  MicPermissionStatus permissionStatus;
  bool throwOnStart;
  final Uint8List audioBytes;

  final StreamController<double> _amplitudeController =
      StreamController<double>.broadcast();
  final StreamController<void> _interruptionController =
      StreamController<void>.broadcast();

  Directory? _tempDir;
  final List<String> createdFilePaths = <String>[];
  String? _activeFilePath;
  bool openAppSettingsCalled = false;
  bool startRecordingCalled = false;
  bool cancelCalled = false;
  bool disposed = false;

  void emitAmplitude(double dbfs) {
    if (!_amplitudeController.isClosed) {
      _amplitudeController.add(dbfs);
    }
  }

  void emitInterruption() {
    if (!_interruptionController.isClosed) {
      _interruptionController.add(null);
    }
  }

  bool get anyCreatedFileStillExists {
    for (final p in createdFilePaths) {
      if (File(p).existsSync()) return true;
    }
    return false;
  }

  @override
  Future<MicPermissionStatus> checkOrRequestPermission() async {
    return permissionStatus;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalled = true;
    return true;
  }

  @override
  Future<String> startRecording() async {
    startRecordingCalled = true;
    if (throwOnStart) {
      throw const VoiceCaptureException('Simulated recorder failure', code: 'start_fail');
    }
    _tempDir ??= Directory.systemTemp.createTempSync('fg_voice_test_');
    final file = File(
      '${_tempDir!.path}${Platform.pathSeparator}rec_${createdFilePaths.length + 1}.wav',
    );
    file.writeAsBytesSync(audioBytes, flush: true);
    _activeFilePath = file.path;
    createdFilePaths.add(file.path);
    return file.path;
  }

  @override
  Stream<double> get amplitudeDbStream => _amplitudeController.stream;

  @override
  Stream<void> get interruptionStream => _interruptionController.stream;

  @override
  Future<RecordedAudioClip?> stopRecording() async {
    final path = _activeFilePath;
    if (path == null) return null;
    _activeFilePath = null;
    return RecordedAudioClip(
      filePath: path,
      bytes: audioBytes,
      mimeType: 'audio/wav',
    );
  }

  @override
  Future<void> cancelAndDiscard() async {
    cancelCalled = true;
    final path = _activeFilePath;
    _activeFilePath = null;
    await deleteTempFile(path);
  }

  @override
  Future<void> deleteTempFile(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    final file = File(filePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await cancelAndDiscard();
    if (!_amplitudeController.isClosed) {
      await _amplitudeController.close();
    }
    if (!_interruptionController.isClosed) {
      await _interruptionController.close();
    }
    if (_tempDir != null && _tempDir!.existsSync()) {
      try {
        _tempDir!.deleteSync(recursive: true);
      } catch (_) {}
    }
  }
}

/// Deterministic [SpeechTranscriber] avoiding network/Gemini calls.
class FakeSpeechTranscriber implements SpeechTranscriber {
  FakeSpeechTranscriber({
    this.nextResult = const TranscriptionResult(
      transcript: 'What is wheat rate in Multan?',
      isSpeech: true,
      language: DetectedSpeechLanguage.en,
      unclear: false,
    ),
    this.errorToThrow,
  });

  TranscriptionResult nextResult;
  Object? errorToThrow;
  int callCount = 0;
  final List<AppLanguage> seenUiLanguages = <AppLanguage>[];

  @override
  Future<TranscriptionResult> transcribe({
    required Uint8List audioBytes,
    required String mimeType,
    required AppLanguage uiLanguage,
  }) async {
    callCount += 1;
    seenUiLanguages.add(uiLanguage);
    final err = errorToThrow;
    if (err != null) {
      throw err;
    }
    return nextResult;
  }
}

/// Recorded single playback call to [FakeSpeechOutput].
class SpokenCall {
  const SpokenCall({
    required this.text,
    required this.languageCode,
    required this.speed,
  });

  final String text;
  final String languageCode;
  final TtsSpeedOption speed;
}

/// Deterministic [SpeechOutput] verifying verified-only speech and Urdu availability handling.
class FakeSpeechOutput implements SpeechOutput {
  FakeSpeechOutput({
    TtsLanguageAvailability initialUrduAvailability =
        TtsLanguageAvailability.available,
  }) : _urduAvailability = initialUrduAvailability;

  final StreamController<SpeechOutputState> _stateController =
      StreamController<SpeechOutputState>.broadcast();
  final StreamController<TtsLanguageAvailability> _urduController =
      StreamController<TtsLanguageAvailability>.broadcast();

  SpeechOutputState _state = SpeechOutputState.idle;
  TtsLanguageAvailability _urduAvailability;
  final List<SpokenCall> spokenCalls = <SpokenCall>[];
  int stopCalls = 0;
  bool openTtsSettingsCalled = false;

  void setUrduAvailability(TtsLanguageAvailability next) {
    _urduAvailability = next;
    if (!_urduController.isClosed) {
      _urduController.add(next);
    }
  }

  void completePlayback() {
    _state = SpeechOutputState.idle;
    if (!_stateController.isClosed) {
      _stateController.add(SpeechOutputState.idle);
    }
  }

  @override
  Stream<SpeechOutputState> get stateStream => _stateController.stream;

  @override
  SpeechOutputState get currentState => _state;

  @override
  Stream<TtsLanguageAvailability> get urduAvailabilityStream =>
      _urduController.stream;

  @override
  TtsLanguageAvailability get currentUrduAvailability => _urduAvailability;

  @override
  Future<TtsLanguageAvailability> checkUrduAvailability() async {
    _urduController.add(_urduAvailability);
    return _urduAvailability;
  }

  @override
  Future<SpeechPlayResult> speak(
    String text, {
    required String languageCode,
    required TtsSpeedOption speed,
  }) async {
    final isUrdu = languageCode.trim().toLowerCase().startsWith('ur');
    if (isUrdu && _urduAvailability == TtsLanguageAvailability.missing) {
      return const SpeechPlayResult.missingUrduVoice();
    }
    spokenCalls.add(
      SpokenCall(text: text, languageCode: languageCode, speed: speed),
    );
    _state = SpeechOutputState.speaking;
    _stateController.add(SpeechOutputState.speaking);
    return const SpeechPlayResult.started();
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
    _state = SpeechOutputState.idle;
    if (!_stateController.isClosed) {
      _stateController.add(SpeechOutputState.idle);
    }
  }

  @override
  Future<bool> openTtsSettings() async {
    openTtsSettingsCalled = true;
    return true;
  }

  @override
  Future<void> dispose() async {
    await stop();
    if (!_stateController.isClosed) await _stateController.close();
    if (!_urduController.isClosed) await _urduController.close();
  }
}
