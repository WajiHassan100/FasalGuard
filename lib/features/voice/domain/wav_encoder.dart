import 'dart:typed_data';

/// Pure RIFF/WAVE header builder and MIME helper for 16-bit mono PCM audio.
abstract final class WavEncoder {
  static const int defaultGeminiSampleRate = 24000;
  static const int _bitsPerSample = 16;
  static const int _channels = 1;

  static final RegExp _rateParamPattern = RegExp(
    r'rate\s*=\s*(\d+)',
    caseSensitive: false,
  );

  /// Parses `rate=NNNN` from an audio MIME string like `audio/l16; rate=24000`.
  static int parseSampleRateFromMimeType(
    String mimeType, {
    int fallback = defaultGeminiSampleRate,
  }) {
    final match = _rateParamPattern.firstMatch(mimeType);
    if (match == null) return fallback;
    final parsed = int.tryParse(match.group(1)!);
    if (parsed == null || parsed < 8000 || parsed > 96000) {
      return fallback;
    }
    return parsed;
  }

  /// Returns `true` when [bytes] already begins with a RIFF/WAVE header.
  static bool looksLikeWav(Uint8List bytes) {
    if (bytes.lengthInBytes < 12) return false;
    return bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x41 && // A
        bytes[10] == 0x56 && // V
        bytes[11] == 0x45; // E
  }

  /// Returns `true` if the MIME type indicates headerless linear PCM audio.
  static bool isRawPcmMimeType(String mimeType) {
    final lower = mimeType.toLowerCase();
    return lower.startsWith('audio/l16') || lower.startsWith('audio/pcm');
  }

  /// Wraps [pcmBytes] (mono 16-bit signed little-endian) with a 44-byte WAV header.
  static Uint8List wrapPcm16Mono(
    Uint8List pcmBytes, {
    int sampleRate = defaultGeminiSampleRate,
  }) {
    if (looksLikeWav(pcmBytes)) {
      return pcmBytes;
    }
    final dataSize = pcmBytes.lengthInBytes;
    final byteRate = sampleRate * _channels * (_bitsPerSample ~/ 8);
    const blockAlign = _channels * (_bitsPerSample ~/ 8);
    final header = ByteData(44);

    // "RIFF" chunk descriptor
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, 36 + dataSize, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt " sub-chunk
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // PCM sub-chunk size
    header.setUint16(20, 1, Endian.little); // Linear PCM format
    header.setUint16(22, _channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, _bitsPerSample, Endian.little);
    // "data" sub-chunk
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, dataSize, Endian.little);

    final out = Uint8List(44 + dataSize);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataSize, pcmBytes);
    return out;
  }

  /// Computes playback duration in milliseconds for PCM16 mono bytes at [sampleRate].
  static int computePcm16MonoDurationMs(
    int byteLength, {
    int sampleRate = defaultGeminiSampleRate,
  }) {
    if (byteLength <= 0 || sampleRate <= 0) return 0;
    final bytesPerSecond = sampleRate * _channels * (_bitsPerSample ~/ 8);
    return ((byteLength / bytesPerSecond) * 1000).round();
  }
}
