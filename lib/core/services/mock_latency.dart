import 'dart:math';

/// Simulates realistic network delay for demo/mock operations.
abstract final class MockLatency {
  static final Random _random = Random();

  /// Waits between [minMs] and [maxMs] milliseconds (default 600–900 ms).
  static Future<void> simulate({
    int minMs = 600,
    int maxMs = 900,
    Duration? overrideDuration,
  }) async {
    if (overrideDuration != null) {
      if (overrideDuration > Duration.zero) {
        await Future<void>.delayed(overrideDuration);
      }
      return;
    }

    final span = max(0, maxMs - minMs);
    final delayMs = minMs + (span == 0 ? 0 : _random.nextInt(span + 1));
    await Future<void>.delayed(Duration(milliseconds: delayMs));
  }
}
