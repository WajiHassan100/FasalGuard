import 'voice_settings.dart';

/// Live playback status of [SpeechOutput].
enum SpeechOutputState {
  idle,
  speaking,
}

/// Availability status for a spoken TTS language pack on the device.
enum TtsLanguageAvailability {
  unknown,
  available,
  missing,
}

/// Result of inspecting whether speech output can play a reply cleanly.
class SpeechPlayResult {
  const SpeechPlayResult._({
    required this.started,
    this.missingUrduVoice = false,
  });

  const SpeechPlayResult.started() : this._(started: true);

  const SpeechPlayResult.failed() : this._(started: false);

  const SpeechPlayResult.missingUrduVoice()
      : this._(started: false, missingUrduVoice: true);

  final bool started;
  final bool missingUrduVoice;
}

/// Pure helper that prepares assistant replies for spoken playback without markdown or URLs.
abstract final class SpeechTextSanitizer {
  static final RegExp _urlPattern = RegExp(r'https?://\S+');
  static final RegExp _markdownLinkPattern = RegExp(r'\[([^\]]+)\]\([^)]+\)');
  static final RegExp _headingOrBulletPattern = RegExp(
    r'^\s*(?:#{1,6}\s+|[-*•+]\s+)',
    multiLine: true,
  );
  static final RegExp _formattingCharsPattern = RegExp(r'[*_`~>#|]');
  static final RegExp _emojiPattern = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true,
  );
  static final RegExp _whitespacePattern = RegExp(r'\s+');
  static final RegExp _urduScriptPattern = RegExp(r'[\u0600-\u06FF]');

  /// Returns true when [input] contains Arabic/Urdu script characters.
  static bool containsUrduScript(String input) =>
      _urduScriptPattern.hasMatch(input);

  /// Strips markdown, emojis, and URLs so TTS matches spoken wording cleanly.
  static String sanitize(String input) {
    var clean = input
        .replaceAllMapped(
          _markdownLinkPattern,
          (match) => match.group(1) ?? '',
        )
        .replaceAll(_urlPattern, ' ')
        .replaceAll(_headingOrBulletPattern, '')
        .replaceAll(_formattingCharsPattern, ' ')
        .replaceAll(_emojiPattern, ' ')
        .replaceAll(_whitespacePattern, ' ')
        .trim();

    return clean;
  }
}

/// Abstraction over device Text-to-Speech so tests never call native TTS plugins.
abstract interface class SpeechOutput {
  Stream<SpeechOutputState> get stateStream;

  SpeechOutputState get currentState;

  Stream<TtsLanguageAvailability> get urduAvailabilityStream;

  TtsLanguageAvailability get currentUrduAvailability;

  /// Probes whether an Urdu voice (`ur-PK`, `ur-IN`, or `ur`) is usable on the device.
  Future<TtsLanguageAvailability> checkUrduAvailability();

  /// Speaks [text] in [languageCode] (`ur` or `en`).
  ///
  /// For Urdu (`ur` or `ur_Latn` callers normalized to `ur`), must NEVER silently
  /// fall back to a non-Urdu voice if no Urdu TTS voice is available.
  Future<SpeechPlayResult> speak(
    String text, {
    required String languageCode,
    required TtsSpeedOption speed,
  });

  /// Stops any active speech playback immediately.
  Future<void> stop();

  /// Opens the Android system Text-to-Speech settings screen so users can install Urdu voice data.
  Future<bool> openTtsSettings();

  Future<void> dispose();
}
