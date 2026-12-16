import 'data_unavailable.dart';

/// Central data-honesty policy governing all bundled and simulated FasalGuard data.
///
/// Every non-live record carries `isDemo: true` so UI layers always display
/// an honest demo indicator rather than presenting placeholders as live data.
abstract final class DemoDataPolicy {
  static const int expectedSchemaVersion = 1;
  static const String demoLabelText = 'Demo data';
  static const String defaultDosageSourceNote =
      'Demo dosage. Must be verified with an agricultural expert before real use.';
  static const int repositoryLatencyMinMs = 200;
  static const int repositoryLatencyMaxMs = 500;

  /// Validates the shared seed envelope and returns its `items` list.
  static List<Map<String, dynamic>> extractItems(
    Map<String, dynamic> root, {
    required String assetName,
  }) {
    final schemaVersion = root['schemaVersion'];
    if (schemaVersion != expectedSchemaVersion) {
      throw DataUnavailable(
        'Unsupported schemaVersion ($schemaVersion) in $assetName',
        entity: assetName,
      );
    }

    final isDemo = root['isDemo'];
    if (isDemo != true) {
      throw DataUnavailable(
        'Seed asset $assetName must declare isDemo: true',
        entity: assetName,
      );
    }

    final generatedNote = root['generatedNote'];
    if (generatedNote is! String || generatedNote.trim().isEmpty) {
      throw DataUnavailable(
        'Missing generatedNote in $assetName',
        entity: assetName,
      );
    }

    final rawItems = root['items'];
    if (rawItems is! List) {
      throw DataUnavailable(
        'Expected items list in $assetName',
        entity: assetName,
      );
    }

    final items = <Map<String, dynamic>>[];
    for (var i = 0; i < rawItems.length; i++) {
      final entry = rawItems[i];
      if (entry is! Map<String, dynamic>) {
        throw DataUnavailable(
          'Item at index $i in $assetName must be a JSON object',
          entity: assetName,
        );
      }
      items.add(entry);
    }
    return items;
  }
}
