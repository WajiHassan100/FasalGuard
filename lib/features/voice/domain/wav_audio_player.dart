import 'dart:async';
import 'dart:typed_data';

/// Playback completion or failure events emitted by [WavAudioPlayer].
enum WavPlaybackEvent {
  completed,
  failed,
}

/// Outcome of starting WAV playback.
class WavPlayResult {
  const WavPlayResult.started({required this.method})
      : ok = true,
        errorDetail = null;

  const WavPlayResult.failed({this.errorDetail})
      : ok = false,
        method = null;

  final bool ok;
  final String? method;
  final String? errorDetail;
}

/// Abstraction over in-memory / temp-cache WAV playback so unit tests avoid plugins.
abstract interface class WavAudioPlayer {
  Stream<WavPlaybackEvent> get events;

  Future<WavPlayResult> playWavBytes(
    Uint8List wavBytes, {
    double playbackRate = 1.0,
  });

  Future<void> stop();

  Future<void> dispose();
}
