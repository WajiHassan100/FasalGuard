import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../agent/presentation/agent_providers.dart';
import '../../cart/domain/cart_item.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../diseases/domain/disease.dart';
import '../../diseases/domain/treatment.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../scheduler/domain/spray_scheduler_service.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../../store/domain/product.dart';
import '../data/firebase_diagnosis_model.dart';
import '../data/local_scan_repository.dart';
import '../domain/crop_status.dart';
import '../domain/diagnosis_model.dart';
import '../domain/diagnosis_service.dart';
import '../domain/image_picker_service.dart';
import '../domain/plan_verifier.dart';
import '../domain/scan_quota.dart';
import '../domain/scan_record.dart';
import '../domain/scan_repository.dart';
import '../domain/treatment_plan_orchestrator.dart';

/// Injectable clock for Crop Doctor scans and monthly quota rollover.
final cropDoctorNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Injectable directory provider so tests can override file storage cleanly.
final cropDoctorDocumentsDirProvider = Provider<Future<Directory> Function()>(
  (ref) => getApplicationDocumentsDirectory,
);

/// Current subscription tier (defaults to free; M11 adds tier management).
final subscriptionPlanProvider = Provider<SubscriptionPlan>(
  (ref) => SubscriptionPlan.free,
);

/// Closed-label vision classifier (overridable with `FakeDiagnosisModel` in tests).
final diagnosisModelProvider = Provider<DiagnosisModel>((ref) {
  return FirebaseDiagnosisModel(
    httpClient: ref.watch(agentHttpClientProvider),
  );
});

/// Rule-guarded Crop Doctor diagnosis service.
final diagnosisServiceProvider = Provider<DiagnosisService>((ref) {
  return DiagnosisService(
    model: ref.watch(diagnosisModelProvider),
    diseaseRepository: ref.watch(diseaseRepositoryProvider),
  );
});

/// Repository storing scan metadata and local leaf photos.
final scanRepositoryProvider = Provider<ScanRepository>((ref) {
  return LocalScanRepository(
    preferences: ref.watch(sharedPreferencesProvider),
    documentsDirectoryProvider: ref.watch(cropDoctorDocumentsDirProvider),
  );
});

/// Reactive scan list (newest first) backed by [scanRepositoryProvider].
class ScanRecordsNotifier extends AsyncNotifier<List<ScanRecord>> {
  @override
  Future<List<ScanRecord>> build() {
    return ref.watch(scanRepositoryProvider).getAll();
  }

  Future<void> saveRecord(ScanRecord record) async {
    final repo = ref.read(scanRepositoryProvider);
    await repo.upsert(record);
    state = AsyncData(await repo.getAll());
  }

  Future<void> deleteRecord(String id) async {
    final repo = ref.read(scanRepositoryProvider);
    await repo.delete(id);
    state = AsyncData(await repo.getAll());
  }
}

final scanRecordsProvider =
    AsyncNotifierProvider<ScanRecordsNotifier, List<ScanRecord>>(
      ScanRecordsNotifier.new,
    );

/// Reactive monthly scan quota state for the active user plan.
class ScanQuotaNotifier extends Notifier<ScanQuotaStatus> {
  @override
  ScanQuotaStatus build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final plan = ref.watch(subscriptionPlanProvider);
    final now = ref.watch(cropDoctorNowProvider);
    return ScanQuotaStore(preferences: prefs).readStatus(
      plan: plan,
      now: now(),
    );
  }

  Future<void> recordSuccessfulScan() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final plan = ref.read(subscriptionPlanProvider);
    final now = ref.read(cropDoctorNowProvider);
    state = await ScanQuotaStore(preferences: prefs).incrementUsed(
      plan: plan,
      now: now(),
    );
  }

  void refresh() {
    final prefs = ref.read(sharedPreferencesProvider);
    final plan = ref.read(subscriptionPlanProvider);
    final now = ref.read(cropDoctorNowProvider);
    state = ScanQuotaStore(preferences: prefs).readStatus(
      plan: plan,
      now: now(),
    );
  }
}

final scanQuotaProvider = NotifierProvider<ScanQuotaNotifier, ScanQuotaStatus>(
  ScanQuotaNotifier.new,
);

/// Tracks whether the farmer accepted the one-time leaf photo AI disclosure.
class AiPhotoConsentNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getBool(AppStorageKeys.aiPhotoConsentAccepted) ?? false;
  }

  Future<void> accept() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setBool(AppStorageKeys.aiPhotoConsentAccepted, true);
    state = true;
  }
}

final aiPhotoConsentProvider = NotifierProvider<AiPhotoConsentNotifier, bool>(
  AiPhotoConsentNotifier.new,
);

/// Injectable media acquisition service (overridable in widget tests).
final imagePickerServiceProvider = Provider<ImagePickerService>(
  (ref) => DeviceImagePickerService(),
);

/// Fast synchronous lookup maps backed by validated [seedBundleProvider].
final cropDoctorDiseaseMapProvider = Provider<Map<String, Disease>>((ref) {
  final bundle = ref.watch(seedBundleProvider).asData?.value;
  if (bundle == null) return const <String, Disease>{};
  return Map<String, Disease>.unmodifiable(<String, Disease>{
    for (final disease in bundle.diseases) disease.id: disease,
  });
});

final cropDoctorTreatmentByDiseaseMapProvider =
    Provider<Map<String, Treatment>>((ref) {
  final bundle = ref.watch(seedBundleProvider).asData?.value;
  if (bundle == null) return const <String, Treatment>{};
  return Map<String, Treatment>.unmodifiable(<String, Treatment>{
    for (final treatment in bundle.treatments) treatment.diseaseId: treatment,
  });
});

final cropDoctorProductMapProvider = Provider<Map<String, Product>>((ref) {
  final bundle = ref.watch(seedBundleProvider).asData?.value;
  if (bundle == null) return const <String, Product>{};
  return Map<String, Product>.unmodifiable(<String, Product>{
    for (final product in bundle.products) product.id: product,
  });
});

/// Per-crop health status map derived from the farmer's latest scan per crop.
final cropStatusMapProvider = Provider<Map<String, CropStatus>>((ref) {
  final profile = ref.watch(farmProfileProvider);
  final scans = ref.watch(scanRecordsProvider).asData?.value ?? const <ScanRecord>[];
  final cropIds = profile?.crops ?? const <String>[];
  return deriveCropStatuses(cropIds: cropIds, scans: scans);
});

/// Verifies agent-created spray tasks & cart additions against real app state.
final planVerifierProvider = Provider<PlanVerifier>(
  (ref) => const PlanVerifier(),
);

/// Autonomous post-diagnosis planner orchestrating agent rounds, verification, and fallbacks.
final treatmentPlanOrchestratorProvider = Provider<TreatmentPlanOrchestrator>((ref) {
  return TreatmentPlanOrchestrator(
    model: ref.watch(agentModelProvider),
    baseRegistry: ref.watch(agentToolRegistryProvider),
    diseaseRepository: ref.watch(diseaseRepositoryProvider),
    treatmentRepository: ref.watch(treatmentRepositoryProvider),
    productRepository: ref.watch(productRepositoryProvider),
    spraySchedulerService: ref.watch(spraySchedulerServiceProvider),
    addProductManuallyToCart: (productId, quantity, diseaseId) =>
        ref.read(cartProvider.notifier).add(
              productId,
              quantity: quantity,
              source: CartItemSource.user,
              diseaseId: diseaseId,
            ),
    readSprayTasks: () => ref.read(sprayTasksProvider),
    readCartItems: () => ref.read(cartProvider),
    readFarmProfile: () => ref.read(farmProfileProvider),
    scanRepositorySave: (scan) =>
        ref.read(scanRecordsProvider.notifier).saveRecord(scan),
    verifier: ref.watch(planVerifierProvider),
    now: () => ref.read(cropDoctorNowProvider)(),
  );
});
