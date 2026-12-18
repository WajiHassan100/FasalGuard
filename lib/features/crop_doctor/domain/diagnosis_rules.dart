/// Central rule constants for Crop Doctor diagnosis, storage, and quota limits.
abstract final class DiagnosisRules {
  /// Minimum AI confidence required before accepting a disease or healthy result.
  static const double minConfidence = 0.6;

  /// Number of free AI leaf scans allowed per calendar month in Asia/Karachi.
  static const int freeMonthlyScanLimit = 5;

  /// Maximum scan history entries and cached photo files kept locally.
  static const int maxStoredScans = 30;

  /// Maximum width/height (px) applied by ImagePicker before reading bytes.
  static const double pickMaxDimension = 1280;

  /// JPEG compression quality (0..100) applied by ImagePicker at pick time.
  static const int pickImageQuality = 85;

  /// Maximum wait time for the vision classification call.
  static const Duration visionTimeout = Duration(seconds: 25);

  /// Closed-set special labels allowed alongside crop disease labels.
  static const String healthyLabel = 'healthy';
  static const String unknownLabel = 'unknown';

  /// Builds the deduplicated closed label list `[...diseaseLabels, healthy, unknown]`.
  static List<String> closedAllowedLabels(Iterable<String> diseaseLabels) {
    final ordered = <String>{
      for (final label in diseaseLabels)
        if (label.trim().isNotEmpty) label.trim().toLowerCase(),
      healthyLabel,
      unknownLabel,
    };
    return List<String>.unmodifiable(ordered);
  }
}
