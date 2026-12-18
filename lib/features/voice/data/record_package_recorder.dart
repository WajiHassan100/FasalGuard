import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../domain/voice_recorder.dart';
import '../domain/voice_rules.dart';
import '../domain/voice_settings.dart';

/// Production [VoiceRecorder] backed by `record` (`AudioEncoder.wav`, 16 kHz mono).
class RecordPackageRecorder implements VoiceRecorder {
  RecordPackageRecorder({
    required this.settingsStore,
    AudioRecorder? recorder,
    MethodChannel? systemChannel,
  }) : _recorder = recorder ?? AudioRecorder(),
       _systemChannel =
           systemChannel ?? const MethodChannel('com.fasalguard.app/system');

  final VoiceSettingsStore settingsStore;
  final AudioRecorder _recorder;
  final MethodChannel _systemChannel;

  final StreamController<double> _amplitudeController =
      StreamController<double>.broadcast();
  final StreamController<void> _interruptionController =
      StreamController<void>.broadcast();

  StreamSubscription<Amplitude>? _amplitudeSub;
  StreamSubscription<RecordState>? _stateSub;
  StreamSubscription<RecordStop>? _stopSub;
  String? _activeFilePath;
  bool _stoppingIntentionally = false;
  bool _disposed = false;

  @override
  Stream<double> get amplitudeDbStream => _amplitudeController.stream;

  @override
  Stream<void> get interruptionStream => _interruptionController.stream;

  @override
  Future<MicPermissionStatus> checkOrRequestPermission() async {
    if (_disposed) return MicPermissionStatus.denied;
    final alreadyGranted = await _recorder.hasPermission(request: false);
    if (alreadyGranted) {
      return MicPermissionStatus.granted;
    }

    final askedBefore = settingsStore.wasMicPermissionAsked();
    final grantedAfterPrompt = await _recorder.hasPermission(request: true);
    await settingsStore.markMicPermissionAsked();

    if (grantedAfterPrompt) {
      return MicPermissionStatus.granted;
    }

    final showRationale = await _shouldShowRationale();
    if (askedBefore && !showRationale) {
      return MicPermissionStatus.permanentlyDenied;
    }
    return MicPermissionStatus.denied;
  }

  Future<bool> _shouldShowRationale() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final result = await _systemChannel.invokeMethod<bool>(
        'shouldShowMicRationale',
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final opened = await _systemChannel.invokeMethod<bool>('openAppSettings');
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> startRecording() async {
    if (_disposed) {
      throw const VoiceCaptureException('Recorder already disposed.');
    }

    await cancelAndDiscard();

    final tempDir = await getTemporaryDirectory();
    final filePath =
        '${tempDir.path}${Platform.pathSeparator}fg_voice_${DateTime.now().microsecondsSinceEpoch}.${VoiceRules.audioFileExtension}';
    _activeFilePath = filePath;
    _stoppingIntentionally = false;

    _attachListeners();

    const config = RecordConfig(
      encoder: AudioEncoder.wav,
      bitRate: VoiceRules.sampleRateHz * 16 * VoiceRules.numChannels,
      sampleRate: VoiceRules.sampleRateHz,
      numChannels: VoiceRules.numChannels,
      autoGain: true,
      echoCancel: true,
      noiseSuppress: true,
      audioInterruption: AudioInterruptionMode.pause,
      androidConfig: AndroidRecordConfig(
        audioSource: AndroidAudioSource.voiceRecognition,
      ),
    );

    try {
      await _recorder.start(config, path: filePath);
      if (kDebugMode) {
        debugPrint('[VoiceRecorder] started 16kHz mono wav capture');
      }
      return filePath;
    } catch (e) {
      await _detachListeners();
      await deleteTempFile(filePath);
      _activeFilePath = null;
      throw VoiceCaptureException(
        'Could not start microphone capture: $e',
        code: 'startFailed',
      );
    }
  }

  void _attachListeners() {
    unawaited(_amplitudeSub?.cancel());
    unawaited(_stateSub?.cancel());
    unawaited(_stopSub?.cancel());

    _amplitudeSub = _recorder
        .onAmplitudeChanged(VoiceRules.amplitudeSampleInterval)
        .listen(
          (amp) {
            if (!_amplitudeController.isClosed) {
              _amplitudeController.add(amp.current);
            }
          },
          onError: (_) {},
        );

    _stateSub = _recorder.onStateChanged().listen(
      (recordState) {
        if (_stoppingIntentionally || _disposed) return;
        if (recordState == RecordState.pause) {
          if (!_interruptionController.isClosed) {
            _interruptionController.add(null);
          }
        }
      },
      onError: (_) {},
    );

    _stopSub = _recorder.onStopped().listen(
      (_) {
        if (_stoppingIntentionally || _disposed) return;
        if (!_interruptionController.isClosed) {
          _interruptionController.add(null);
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _detachListeners() async {
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    await _stateSub?.cancel();
    _stateSub = null;
    await _stopSub?.cancel();
    _stopSub = null;
  }

  @override
  Future<RecordedAudioClip?> stopRecording() async {
    _stoppingIntentionally = true;
    await _detachListeners();

    final targetPath = _activeFilePath;
    _activeFilePath = null;

    String? stoppedPath;
    try {
      if (await _recorder.isRecording() || await _recorder.isPaused()) {
        stoppedPath = await _recorder.stop();
      }
    } catch (e) {
      await deleteTempFile(targetPath);
      throw VoiceCaptureException(
        'Could not finalize microphone recording: $e',
        code: 'stopFailed',
      );
    }

    final finalPath = stoppedPath ?? targetPath;
    if (finalPath == null || finalPath.isEmpty) {
      return null;
    }

    final file = File(finalPath);
    if (!await file.exists()) {
      return null;
    }

    final bytes = await file.readAsBytes();
    if (kDebugMode) {
      debugPrint('[VoiceRecorder] stopped bytes=${bytes.length}');
    }
    return RecordedAudioClip(
      filePath: finalPath,
      bytes: bytes,
      mimeType: VoiceRules.audioMimeType,
    );
  }

  @override
  Future<void> cancelAndDiscard() async {
    _stoppingIntentionally = true;
    await _detachListeners();

    final pathToRemove = _activeFilePath;
    _activeFilePath = null;

    try {
      if (await _recorder.isRecording() || await _recorder.isPaused()) {
        await _recorder.cancel();
      }
    } catch (_) {
      // Fall through to ensure file cleanup runs.
    }

    await deleteTempFile(pathToRemove);
  }

  @override
  Future<void> deleteTempFile(String? filePath) async {
    if (filePath == null || filePath.trim().isEmpty) return;
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        if (kDebugMode) {
          debugPrint('[VoiceRecorder] deleted temporary recording');
        }
      }
    } catch (_) {
      // Best-effort cleanup of OS temp storage.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await cancelAndDiscard();
    await _recorder.dispose();
    await _amplitudeController.close();
    await _interruptionController.close();
  }
}
