import 'dart:typed_data';

/// Microphone permission outcome distinguishing temporary and permanent denial.
enum MicPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
}

/// Typed exception surfaced when audio capture fails or is aborted.
class VoiceCaptureException implements Exception {
  const VoiceCaptureException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() =>
      code != null ? 'VoiceCaptureException($code): $message' : message;
}

/// Captured audio clip ready for transcription alongside its temporary file path.
class RecordedAudioClip {
  const RecordedAudioClip({
    required this.filePath,
    required this.bytes,
    required this.mimeType,
  });

  final String filePath;
  final Uint8List bytes;
  final String mimeType;
}

/// Abstract microphone capture contract over platform recording plugins.
abstract interface class VoiceRecorder {
  /// Checks or prompts for `RECORD_AUDIO` permission.
  Future<MicPermissionStatus> checkOrRequestPermission();

  /// Opens the OS application settings screen so the user can enable mic access.
  Future<bool> openAppSettings();

  /// Starts capturing mono 16 kHz audio to a temporary file and returns its path.
  Future<String> startRecording();

  /// Live dBFS amplitude samples updated roughly every 100 ms while recording.
  Stream<double> get amplitudeDbStream;

  /// Emits when recording is interrupted externally (phone call, audio focus loss, route loss).
  Stream<void> get interruptionStream;

  /// Finalizes capture and returns audio bytes (may return null if nothing recorded).
  Future<RecordedAudioClip?> stopRecording();

  /// Aborts active capture and deletes any temporary audio file.
  Future<void> cancelAndDiscard();

  /// Deletes [filePath] safely if it still exists on disk.
  Future<void> deleteTempFile(String? filePath);

  /// Releases underlying platform resources.
  Future<void> dispose();
}
