import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';

/// Curated crop disease or pest record with closed-set AI classification label.
@immutable
class Disease {
  const Disease({
    required this.id,
    required this.cropId,
    required this.aiLabel,
    required this.names,
    required this.symptoms,
    required this.severityLevels,
    required this.hasChemicalControl,
    required this.isDemo,
  });

  factory Disease.fromJson(
    Map<String, dynamic> json, {
    bool requireDemoSeed = true,
  }) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const DataUnavailable('Missing disease id', entity: 'disease');
    }

    final cropId = json['cropId'];
    if (cropId is! String || cropId.trim().isEmpty) {
      throw DataUnavailable('Missing cropId', entity: 'disease', id: id);
    }

    final aiLabel = json['aiLabel'];
    if (aiLabel is! String ||
        aiLabel.trim().isEmpty ||
        !RegExp(r'^[a-z0-9_]+$').hasMatch(aiLabel.trim())) {
      throw DataUnavailable(
        'Invalid aiLabel (expected lowercase snake_case)',
        entity: 'disease',
        id: id,
      );
    }

    final names = LocalizedText.fromJson(
      json['names'],
      entity: 'disease',
      id: id,
      fieldName: 'names',
    );

    final rawSymptoms = json['symptoms'];
    if (rawSymptoms is! List || rawSymptoms.isEmpty) {
      throw DataUnavailable('Missing symptoms list', entity: 'disease', id: id);
    }
    final symptoms = <LocalizedText>[];
    for (var i = 0; i < rawSymptoms.length; i++) {
      symptoms.add(
        LocalizedText.fromJson(
          rawSymptoms[i],
          entity: 'disease',
          id: id,
          fieldName: 'symptoms[$i]',
        ),
      );
    }

    final rawSeverity = json['severityLevels'];
    if (rawSeverity is! List || rawSeverity.isEmpty) {
      throw DataUnavailable(
        'Missing severityLevels',
        entity: 'disease',
        id: id,
      );
    }
    final severityLevels = rawSeverity
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    if (severityLevels.length != rawSeverity.length) {
      throw DataUnavailable(
        'Invalid severityLevels entries',
        entity: 'disease',
        id: id,
      );
    }

    final hasChemicalControl = json['hasChemicalControl'];
    if (hasChemicalControl is! bool) {
      throw DataUnavailable(
        'Missing hasChemicalControl bool',
        entity: 'disease',
        id: id,
      );
    }

    final rawIsDemo = json['isDemo'];
    if (rawIsDemo is! bool || (requireDemoSeed && rawIsDemo != true)) {
      throw DataUnavailable(
        'Invalid or missing disease isDemo flag',
        entity: 'disease',
        id: id,
      );
    }

    return Disease(
      id: id.trim(),
      cropId: cropId.trim(),
      aiLabel: aiLabel.trim(),
      names: names,
      symptoms: List<LocalizedText>.unmodifiable(symptoms),
      severityLevels: List<String>.unmodifiable(severityLevels),
      hasChemicalControl: hasChemicalControl,
      isDemo: rawIsDemo,
    );
  }

  final String id;
  final String cropId;
  final String aiLabel;
  final LocalizedText names;
  final List<LocalizedText> symptoms;
  final List<String> severityLevels;
  final bool hasChemicalControl;
  final bool isDemo;
}
