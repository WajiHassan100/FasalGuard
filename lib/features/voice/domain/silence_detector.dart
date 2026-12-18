import 'dart:math' as math;

import 'voice_rules.dart';

/// Lifecycle stage of a pause-tolerant voice capture session.
enum SilenceStage {
  waitingForSpeech,
  speaking,
  silenceAfterSpeech,
  ended,
}

/// Terminal reason explaining why recording stopped.
enum SilenceEndReason {
  silenceTimeout,
  noSpeech,
  tooShort,
  maxDuration,
  manualStop,
}

/// Immutable UI and state snapshot produced on each amplitude sample.
class SilenceSnapshot {
  const SilenceSnapshot({
    required this.stage,
    required this.normalizedLevel,
    required this.countdownProgress,
    required this.remainingSeconds,
    required this.noiseFloorDb,
    required this.startThresholdDb,
    required this.elapsed,
    required this.speechDuration,
    this.endReason,
  });

  final SilenceStage stage;
  final SilenceEndReason? endReason;

  /// Instantaneous audio level normalized to `0.0..1.0` for waveform bars.
  final double normalizedLevel;

  /// `0.0..1.0` progress toward [silenceTimeout] while in [SilenceStage.silenceAfterSpeech].
  final double countdownProgress;

  /// Whole seconds remaining during [SilenceStage.silenceAfterSpeech], rounded up.
  final int remainingSeconds;

  final double noiseFloorDb;
  final double startThresholdDb;
  final Duration elapsed;
  final Duration speechDuration;

  bool get isEnded => stage == SilenceStage.ended;
  bool get hasValidSpeech => speechDuration >= VoiceRules.minSpeechDuration;
}

/// Pure amplitude-driven pause-tolerant end-of-speech detector.
///
/// Calibrates the ambient noise floor over the opening [calibrationDuration],
/// applies dual-threshold hysteresis ([startThreshold] vs [sustainThreshold]) so
/// short syllable dips do not interrupt speech, and only auto-stops after
/// continuous post-speech silence reaches [silenceTimeout].
class SilenceDetector {
  SilenceDetector({
    this.silenceTimeout = VoiceRules.defaultSilenceTimeout,
    this.calibrationDuration = VoiceRules.calibrationDuration,
    this.minSpeechDuration = VoiceRules.minSpeechDuration,
    this.noSpeechTimeout = VoiceRules.noSpeechTimeout,
    this.maxRecordingDuration = VoiceRules.maxRecordingDuration,
  });

  /// Continuous silence required to auto-stop; `null` enables manual-only mode.
  final Duration? silenceTimeout;
  final Duration calibrationDuration;
  final Duration minSpeechDuration;
  final Duration noSpeechTimeout;
  final Duration maxRecordingDuration;

  final List<double> _calibrationSamples = <double>[];
  bool _calibrated = false;
  double _noiseFloorDb = VoiceRules.fallbackNoiseFloorDb;

  DateTime? _startedAt;
  DateTime? _lastTimestamp;
  DateTime? _silenceStartedAt;

  SilenceStage _stage = SilenceStage.waitingForSpeech;
  SilenceEndReason? _endReason;
  Duration _speechDuration = Duration.zero;
  double _lastNormalized = 0.0;

  double get _startThresholdDb => (_noiseFloorDb + VoiceRules.speechStartMarginDb)
      .clamp(VoiceRules.minStartThresholdDb, VoiceRules.maxStartThresholdDb);

  double get _sustainThresholdDb =>
      (_startThresholdDb - (VoiceRules.speechStartMarginDb - VoiceRules.speechSustainMarginDb))
          .clamp(VoiceRules.minNoiseFloorDb, VoiceRules.maxSustainThresholdDb);

  SilenceSnapshot get currentSnapshot => _buildSnapshot(_lastTimestamp);

  /// Consumes one amplitude reading in dBFS at [timestamp] and returns the updated state.
  SilenceSnapshot addSample(double dbfs, DateTime timestamp) {
    final normalized = _normalizeLevel(dbfs);
    _lastNormalized = normalized;

    if (_stage == SilenceStage.ended) {
      return _buildSnapshot(timestamp);
    }

    _startedAt ??= timestamp;
    final previousTs = _lastTimestamp ?? timestamp;
    final delta = timestamp.isAfter(previousTs)
        ? timestamp.difference(previousTs)
        : Duration.zero;
    _lastTimestamp = timestamp;

    final elapsed = timestamp.difference(_startedAt!);
    final clampedDb = _sanitizeDb(dbfs);
    final rawDb = clampedDb ?? VoiceRules.minNoiseFloorDb;

    if (!_calibrated) {
      if (_calibrationSamples.isNotEmpty &&
          elapsed >= const Duration(milliseconds: 100)) {
        final quietFloor = _calibrationSamples.reduce(math.min);
        if (rawDb >= quietFloor + VoiceRules.speechStartMarginDb &&
            rawDb >= VoiceRules.minEarlySpeechDb) {
          // Farmer began speaking before 400 ms elapsed: lock the quiet baseline
          // so opening speech does not inflate the ambient noise floor.
          _noiseFloorDb = quietFloor.clamp(
            VoiceRules.minNoiseFloorDb,
            VoiceRules.maxNoiseFloorDb,
          );
          _calibrated = true;
        }
      }
      if (!_calibrated) {
        if (elapsed <= calibrationDuration) {
          if (clampedDb != null) {
            _calibrationSamples.add(clampedDb);
            _noiseFloorDb = _computeNoiseFloor(_calibrationSamples);
          }
        } else {
          if (_calibrationSamples.isNotEmpty) {
            _noiseFloorDb = _computeNoiseFloor(_calibrationSamples);
          }
          _calibrated = true;
        }
      }
    } else if (_stage == SilenceStage.waitingForSpeech &&
        clampedDb != null &&
        clampedDb < _noiseFloorDb) {
      // Smoothly track downward if an opening hardware pop raised the floor.
      _noiseFloorDb = ((_noiseFloorDb * 0.7) + (clampedDb * 0.3)).clamp(
        VoiceRules.minNoiseFloorDb,
        VoiceRules.maxNoiseFloorDb,
      );
    }

    if (elapsed >= maxRecordingDuration) {
      _stage = SilenceStage.ended;
      _endReason = _speechDuration >= minSpeechDuration
          ? SilenceEndReason.maxDuration
          : SilenceEndReason.noSpeech;
      return _buildSnapshot(timestamp);
    }

    final db = rawDb;

    switch (_stage) {
      case SilenceStage.waitingForSpeech:
        if (_calibrated && db >= _startThresholdDb) {
          _stage = SilenceStage.speaking;
          _silenceStartedAt = null;
          _speechDuration += delta > Duration.zero
              ? delta
              : VoiceRules.amplitudeSampleInterval;
        } else if (elapsed >= noSpeechTimeout) {
          _stage = SilenceStage.ended;
          _endReason = SilenceEndReason.noSpeech;
        }
      case SilenceStage.speaking:
        if (db >= _sustainThresholdDb) {
          _speechDuration += delta;
        } else {
          _stage = SilenceStage.silenceAfterSpeech;
          _silenceStartedAt = timestamp;
        }
      case SilenceStage.silenceAfterSpeech:
        if (db >= _startThresholdDb) {
          // Speech resumed during countdown: cancel countdown cleanly.
          _stage = SilenceStage.speaking;
          _silenceStartedAt = null;
          _speechDuration += delta;
        } else if (silenceTimeout != null && _silenceStartedAt != null) {
          final silenceElapsed = timestamp.difference(_silenceStartedAt!);
          if (silenceElapsed >= silenceTimeout!) {
            _stage = SilenceStage.ended;
            _endReason = _speechDuration >= minSpeechDuration
                ? SilenceEndReason.silenceTimeout
                : SilenceEndReason.tooShort;
          }
        }
      case SilenceStage.ended:
        break;
    }

    return _buildSnapshot(timestamp);
  }

  /// Finalizes detection when the farmer taps the mic to stop early.
  SilenceSnapshot stopManually() {
    if (_stage != SilenceStage.ended) {
      _stage = SilenceStage.ended;
      _endReason = _speechDuration >= minSpeechDuration
          ? SilenceEndReason.manualStop
          : SilenceEndReason.tooShort;
    }
    return _buildSnapshot(_lastTimestamp);
  }

  SilenceSnapshot _buildSnapshot(DateTime? ts) {
    final elapsed = (_startedAt != null && ts != null && ts.isAfter(_startedAt!))
        ? ts.difference(_startedAt!)
        : Duration.zero;

    var progress = 0.0;
    var remainingSec = 0;
    if (_stage == SilenceStage.silenceAfterSpeech &&
        silenceTimeout != null &&
        _silenceStartedAt != null &&
        ts != null &&
        silenceTimeout!.inMilliseconds > 0) {
      final silentMs =
          ts.difference(_silenceStartedAt!).inMilliseconds.clamp(0, silenceTimeout!.inMilliseconds);
      progress = silentMs / silenceTimeout!.inMilliseconds;
      final leftMs = (silenceTimeout!.inMilliseconds - silentMs).clamp(0, silenceTimeout!.inMilliseconds);
      remainingSec = (leftMs / 1000.0).ceil();
    }

    return SilenceSnapshot(
      stage: _stage,
      endReason: _endReason,
      normalizedLevel: _lastNormalized,
      countdownProgress: progress,
      remainingSeconds: remainingSec,
      noiseFloorDb: _noiseFloorDb,
      startThresholdDb: _startThresholdDb,
      elapsed: elapsed,
      speechDuration: _speechDuration,
    );
  }

  static double? _sanitizeDb(double dbfs) {
    if (!dbfs.isFinite || dbfs <= -120.0) return null;
    return dbfs.clamp(-85.0, 0.0);
  }

  static double _computeNoiseFloor(List<double> samples) {
    if (samples.isEmpty) return VoiceRules.fallbackNoiseFloorDb;
    final sorted = List<double>.of(samples)..sort();
    // 20th percentile resists opening speech bursts while keeping steady noise accurate.
    final idx = (sorted.length * 0.2).floor().clamp(0, sorted.length - 1);
    final percentile20 = sorted[idx];
    return percentile20.clamp(
      VoiceRules.minNoiseFloorDb,
      VoiceRules.maxNoiseFloorDb,
    );
  }

  static double _normalizeLevel(double dbfs) {
    if (!dbfs.isFinite) return 0.0;
    final span = VoiceRules.visualMaxDb - VoiceRules.visualMinDb;
    if (span <= 0) return 0.0;
    return ((dbfs - VoiceRules.visualMinDb) / span).clamp(0.0, 1.0);
  }

  static double linearAmplitudeToDb(double normalizedZeroToOne) {
    if (normalizedZeroToOne <= 0) return -80.0;
    return 20.0 * (math.log(normalizedZeroToOne) / math.ln10);
  }
}
