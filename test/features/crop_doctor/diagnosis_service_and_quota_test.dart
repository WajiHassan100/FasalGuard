import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/features/crop_doctor/data/local_scan_repository.dart';
import 'package:fasalguard/features/crop_doctor/domain/crop_status.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_rules.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_service.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_quota.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/diseases/data/local_disease_repository.dart';

import 'fakes/fake_crop_doctor_fakes.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);
  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

void main() {
  late LocalDiseaseRepository diseaseRepo;

  setUpAll(() {
    final diseasesJson =
        jsonDecode(File('assets/data/diseases.json').readAsStringSync())
            as Map<String, dynamic>;
    diseaseRepo = LocalDiseaseRepository(
      loader: _DiskAssetJsonLoader(<String, Map<String, dynamic>>{
        'assets/data/diseases.json': diseasesJson,
      }),
      latencyOverride: Duration.zero,
    );
  });

  group('RawDiagnosisOutput & DiagnosisService safety rules', () {
    test('parseModelJson falls back safely to unknown on malformed JSON or fields', () {
      final broken = RawDiagnosisOutput.parseModelJson('not-json');
      expect(broken.wasMalformed, isTrue);
      expect(broken.label, DiagnosisRules.unknownLabel);

      final missingLeaf = RawDiagnosisOutput.parseModelJson(
        '{"label":"wheat_leaf_rust","confidence":0.9}',
      );
      expect(missingLeaf.wasMalformed, isTrue);
      expect(missingLeaf.label, DiagnosisRules.unknownLabel);

      final fenced = RawDiagnosisOutput.parseModelJson('''
```json
{"label":"wheat_leaf_rust","confidence":0.84,"severity":"medium","photoQuality":"good","isPlantLeaf":true}
```''');
      expect(fenced.wasMalformed, isFalse);
      expect(fenced.label, 'wheat_leaf_rust');
      expect(fenced.confidence, 0.84);
    });

    test('enforces closed-label set, low-confidence threshold, leaf check and photo quality', () async {
      final fakeModel = FakeDiagnosisModel(
        scripted: const <Object>[
          // Out-of-set hallucinated label -> must coerce to notSure
          RawDiagnosisOutput(
            label: 'invented_blight',
            confidence: 0.95,
            severity: DiagnosisSeverity.high,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
          // Below minConfidence (0.6) -> notSure
          RawDiagnosisOutput(
            label: 'wheat_leaf_rust',
            confidence: 0.55,
            severity: DiagnosisSeverity.medium,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
          // Non-leaf image -> notSure
          RawDiagnosisOutput(
            label: 'healthy',
            confidence: 0.92,
            severity: DiagnosisSeverity.low,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: false,
          ),
          // Poor quality photo -> notSure
          RawDiagnosisOutput(
            label: 'wheat_leaf_rust',
            confidence: 0.85,
            severity: DiagnosisSeverity.medium,
            photoQuality: DiagnosisPhotoQuality.poor,
            isPlantLeaf: true,
          ),
          // Healthy above threshold
          RawDiagnosisOutput(
            label: 'healthy',
            confidence: 0.89,
            severity: DiagnosisSeverity.low,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
          // Diseased catalog match above threshold
          RawDiagnosisOutput(
            label: 'wheat_leaf_rust',
            confidence: 0.88,
            severity: DiagnosisSeverity.high,
            photoQuality: DiagnosisPhotoQuality.good,
            isPlantLeaf: true,
          ),
        ],
      );

      final service = DiagnosisService(
        model: fakeModel,
        diseaseRepository: diseaseRepo,
      );

      final r1 = await service.diagnose(
        imageBytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        cropId: 'wheat',
      );
      expect(r1.outcome, DiagnosisOutcome.notSure);
      expect(r1.disease, isNull);
      expect(r1.reasonCodes, contains(DiagnosisUncertainReason.unknownLabel));

      final r2 = await service.diagnose(
        imageBytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        cropId: 'wheat',
      );
      expect(r2.outcome, DiagnosisOutcome.notSure);
      expect(r2.reasonCodes, contains(DiagnosisUncertainReason.lowConfidence));

      final r3 = await service.diagnose(
        imageBytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        cropId: 'wheat',
      );
      expect(r3.outcome, DiagnosisOutcome.notSure);
      expect(r3.reasonCodes, contains(DiagnosisUncertainReason.notPlantLeaf));

      final r4 = await service.diagnose(
        imageBytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        cropId: 'wheat',
      );
      expect(r4.outcome, DiagnosisOutcome.notSure);
      expect(r4.reasonCodes, contains(DiagnosisUncertainReason.poorPhotoQuality));

      final r5 = await service.diagnose(
        imageBytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        cropId: 'wheat',
      );
      expect(r5.outcome, DiagnosisOutcome.healthy);
      expect(r5.disease, isNull);

      final r6 = await service.diagnose(
        imageBytes: kTestLeafPngBytes,
        mimeType: 'image/png',
        cropId: 'wheat',
      );
      expect(r6.outcome, DiagnosisOutcome.diseased);
      expect(r6.disease?.id, 'wheat_leaf_rust');
      expect(r6.label, 'wheat_leaf_rust');
    });
  });

  group('LocalScanRepository, ScanQuotaStore and CropStatus', () {
    test('persists scans newest-first, enforces cap deleting old photos, and deletes cleanly', () async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final tempDir = await Directory.systemTemp.createTemp('fasalguard_scans_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final repo = LocalScanRepository(
        preferences: prefs,
        documentsDirectoryProvider: () async => tempDir,
        maxStoredScans: 2,
      );

      final p1 = await repo.savePhotoBytes('s1', kTestLeafPngBytes, extension: 'png');
      final p2 = await repo.savePhotoBytes('s2', kTestLeafPngBytes, extension: 'png');
      final p3 = await repo.savePhotoBytes('s3', kTestLeafPngBytes, extension: 'png');

      await repo.upsert(
        ScanRecord(
          id: 's1',
          cropId: 'wheat',
          outcome: DiagnosisOutcome.healthy,
          label: 'healthy',
          confidence: 0.9,
          severity: DiagnosisSeverity.low,
          createdAt: DateTime.utc(2026, 12, 10),
          photoPath: p1,
          planStatus: PlanStatus.notNeeded,
        ),
      );
      await repo.upsert(
        ScanRecord(
          id: 's2',
          cropId: 'wheat',
          outcome: DiagnosisOutcome.diseased,
          diseaseId: 'wheat_leaf_rust',
          label: 'wheat_leaf_rust',
          confidence: 0.88,
          severity: DiagnosisSeverity.medium,
          createdAt: DateTime.utc(2026, 12, 12),
          photoPath: p2,
          planStatus: PlanStatus.complete,
        ),
      );
      await repo.upsert(
        ScanRecord(
          id: 's3',
          cropId: 'cotton',
          outcome: DiagnosisOutcome.notSure,
          label: 'unknown',
          confidence: 0.4,
          severity: DiagnosisSeverity.low,
          createdAt: DateTime.utc(2026, 12, 14),
          photoPath: p3,
          planStatus: PlanStatus.notNeeded,
        ),
      );

      final stored = await repo.getAll();
      expect(stored.map((s) => s.id).toList(), <String>['s3', 's2']);
      expect(File(p1).existsSync(), isFalse);
      expect(File(p2).existsSync(), isTrue);
      expect(File(p3).existsSync(), isTrue);

      await repo.delete('s2');
      expect((await repo.getAll()).map((s) => s.id).toList(), <String>['s3']);
      expect(File(p2).existsSync(), isFalse);
    });

    test('enforces monthly free quota in Asia/Karachi and resets cleanly on month rollover', () async {
      SharedPreferences.setMockInitialValues(const <String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final quotaStore = ScanQuotaStore(preferences: prefs);

      final decKarachi = DateTime.utc(2026, 12, 31, 18, 59); // 23:59 PKT Dec 31
      final janKarachi = DateTime.utc(2026, 12, 31, 19, 1); // 00:01 PKT Jan 01

      var status = quotaStore.readStatus(
        plan: SubscriptionPlan.free,
        now: decKarachi,
      );
      expect(status.monthKey, '2026-12');
      expect(status.remaining, 5);
      expect(status.canScan, isTrue);

      for (var i = 0; i < 5; i++) {
        status = await quotaStore.incrementUsed(
          plan: SubscriptionPlan.free,
          now: decKarachi,
        );
      }
      expect(status.remaining, 0);
      expect(status.canScan, isFalse);

      // Month rollover in PKT resets immediately.
      final janStatus = quotaStore.readStatus(
        plan: SubscriptionPlan.free,
        now: janKarachi,
      );
      expect(janStatus.monthKey, '2027-01');
      expect(janStatus.remaining, 5);
      expect(janStatus.canScan, isTrue);

      // Pro subscription is always scan-capable even if counter hit 5.
      final proStatus = quotaStore.readStatus(
        plan: SubscriptionPlan.pro,
        now: decKarachi,
      );
      expect(proStatus.isUnlimited, isTrue);
      expect(proStatus.canScan, isTrue);
    });

    test('deriveCropStatuses resolves latest state per crop accurately', () {
      final statuses = deriveCropStatuses(
        cropIds: const <String>['wheat', 'cotton', 'rice', 'maize'],
        scans: <ScanRecord>[
          ScanRecord(
            id: 'old_wheat',
            cropId: 'wheat',
            outcome: DiagnosisOutcome.diseased,
            diseaseId: 'wheat_leaf_rust',
            label: 'wheat_leaf_rust',
            confidence: 0.9,
            severity: DiagnosisSeverity.high,
            createdAt: DateTime.utc(2026, 12, 1),
            photoPath: '',
            planStatus: PlanStatus.complete,
          ),
          ScanRecord(
            id: 'new_wheat',
            cropId: 'wheat',
            outcome: DiagnosisOutcome.healthy,
            label: 'healthy',
            confidence: 0.91,
            severity: DiagnosisSeverity.low,
            createdAt: DateTime.utc(2026, 12, 5),
            photoPath: '',
            planStatus: PlanStatus.notNeeded,
          ),
          ScanRecord(
            id: 'cotton_scan',
            cropId: 'cotton',
            outcome: DiagnosisOutcome.diseased,
            diseaseId: 'cotton_leaf_curl_virus',
            label: 'cotton_leaf_curl_virus',
            confidence: 0.85,
            severity: DiagnosisSeverity.medium,
            createdAt: DateTime.utc(2026, 12, 4),
            photoPath: '',
            planStatus: PlanStatus.complete,
          ),
          ScanRecord(
            id: 'rice_unsure',
            cropId: 'rice',
            outcome: DiagnosisOutcome.notSure,
            label: 'unknown',
            confidence: 0.4,
            severity: DiagnosisSeverity.low,
            createdAt: DateTime.utc(2026, 12, 3),
            photoPath: '',
            planStatus: PlanStatus.notNeeded,
          ),
        ],
      );

      expect(statuses['wheat']?.state, CropHealthState.healthy);
      expect(statuses['wheat']?.latestScan?.id, 'new_wheat');
      expect(statuses['cotton']?.state, CropHealthState.needsAttention);
      expect(statuses['rice']?.state, CropHealthState.unsure);
      expect(statuses['maize']?.state, CropHealthState.none);
      expect(statuses['maize']?.latestScan, isNull);
    });
  });
}
