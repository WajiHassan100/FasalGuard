import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/wav_audio_player.dart';

/// Shared WAV player trying in-memory `BytesSource` first and falling back to an
/// auto-deleted cache `.wav` file when a device rejects in-memory byte sources.
class AudioplayersWavPlayer implements WavAudioPlayer {
  AudioplayersWavPlayer({AudioPlayer? audioPlayer})
      : _player = audioPlayer;

  AudioPlayer? _player;
  final StreamController<WavPlaybackEvent> _eventsController =
      StreamController<WavPlaybackEvent>.broadcast();

  StreamSubscription<void>? _completeSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  String? _activeTempWavPath;
  bool _disposed = false;
  bool _active = false;

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null && _completeSub != null) {
      return existing;
    }
    final player = existing ?? AudioPlayer();
    _player = player;
    _completeSub ??= player.onPlayerComplete.listen((_) {
      unawaited(_handlePlaybackEnded(WavPlaybackEvent.completed));
    });
    _playerStateSub ??= player.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        unawaited(_handlePlaybackEnded(WavPlaybackEvent.completed));
      }
    });
    return player;
  }

  /// Exposed for debug diagnostics that inspect raw `audioplayers` state transitions.
  Stream<PlayerState> get playerStateStream =>
      _ensurePlayer().onPlayerStateChanged;

  @override
  Stream<WavPlaybackEvent> get events => _eventsController.stream;

  Future<void> _handlePlaybackEnded(WavPlaybackEvent event) async {
    await _deleteActiveTempFile();
    if (!_disposed && _active) {
      _active = false;
      _eventsController.add(event);
    }
  }

  @override
  Future<WavPlayResult> playWavBytes(
    Uint8List wavBytes, {
    double playbackRate = 1.0,
  }) async {
    if (_disposed) {
      return const WavPlayResult.failed(errorDetail: 'Disposed');
    }

    await stop();
    if (_disposed) {
      return const WavPlayResult.failed(errorDetail: 'Disposed');
    }

    // Try in-memory BytesSource first so no temporary file is ever written.
    final player = _ensurePlayer();
    try {
      await player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
      await _applyPlaybackRateBestEffort(player, playbackRate);
      _active = true;
      return const WavPlayResult.started(method: 'BytesSource (in-memory)');
    } catch (_) {
      // Fall back cleanly to cache temp .wav if the device MediaPlayer rejects BytesSource.
    }

    try {
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}${Platform.pathSeparator}fg_tts_${DateTime.now().microsecondsSinceEpoch}.wav';
      final file = File(filePath);
      await file.writeAsBytes(wavBytes, flush: true);
      _activeTempWavPath = filePath;
      await player.play(DeviceFileSource(filePath, mimeType: 'audio/wav'));
      await _applyPlaybackRateBestEffort(player, playbackRate);
      _active = true;
      return const WavPlayResult.started(
        method: 'Temp cache .wav (auto-deleted)',
      );
    } catch (e) {
      _active = false;
      await _deleteActiveTempFile();
      return WavPlayResult.failed(
        errorDetail: 'Audio playback failed (${e.runtimeType}).',
      );
    }
  }

  Future<void> _applyPlaybackRateBestEffort(
    AudioPlayer player,
    double rate,
  ) async {
    if ((rate - 1.0).abs() < 0.01) return;
    try {
      await player.setPlaybackRate(rate);
    } catch (_) {
      // Best-effort speed adjustment if the device codec rejects non-1.0 playback rates.
    }
  }

  Future<void> _deleteActiveTempFile() async {
    final path = _activeTempWavPath;
    _activeTempWavPath = null;
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    _active = false;
    final player = _player;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
    }
    await _deleteActiveTempFile();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _completeSub?.cancel();
    _completeSub = null;
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    final player = _player;
    _player = null;
    if (player != null) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    if (!_eventsController.isClosed) {
      await _eventsController.close();
    }
  }
}
