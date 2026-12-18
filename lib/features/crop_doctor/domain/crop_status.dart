import 'package:flutter/foundation.dart';

import 'diagnosis_model.dart';
import 'scan_record.dart';

/// Derived crop health indicator rendered on Home dashboard crop cards.
enum CropHealthState { none, healthy, needsAttention, unsure }

/// Per-crop status summary derived from the farmer's latest scan record.
@immutable
class CropStatus {
  const CropStatus({
    required this.cropId,
    required this.state,
    this.latestScan,
  });

  final String cropId;
  final CropHealthState state;
  final ScanRecord? latestScan;
}

/// Derives per-crop status using the most recent scan for each crop in [cropIds].
Map<String, CropStatus> deriveCropStatuses({
  required Iterable<String> cropIds,
  required List<ScanRecord> scans,
}) {
  final latestByCrop = <String, ScanRecord>{};
  final sorted = scans.toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  for (final scan in sorted) {
    latestByCrop.putIfAbsent(scan.cropId, () => scan);
  }

  return Map<String, CropStatus>.unmodifiable(<String, CropStatus>{
    for (final cropId in cropIds)
      cropId: _statusForScan(cropId, latestByCrop[cropId]),
  });
}

CropStatus _statusForScan(String cropId, ScanRecord? scan) {
  if (scan == null) {
    return CropStatus(cropId: cropId, state: CropHealthState.none);
  }
  final state = switch (scan.outcome) {
    DiagnosisOutcome.healthy => CropHealthState.healthy,
    DiagnosisOutcome.diseased => CropHealthState.needsAttention,
    DiagnosisOutcome.notSure => CropHealthState.unsure,
  };
  return CropStatus(cropId: cropId, state: state, latestScan: scan);
}
