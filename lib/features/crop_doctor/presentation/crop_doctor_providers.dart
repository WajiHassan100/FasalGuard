import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/data_providers.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../agent/presentation/agent_providers.dart';
import '../../cart/domain/cart_item.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../diseases/data/local_disease_repository.dart';
import '../../diseases/data/local_treatment_repository.dart';
import '../../diseases/domain/disease.dart';
import '../../diseases/domain/treatment.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../profile/presentation/plan_providers.dart';
import '../../scheduler/domain/spray_scheduler_service.dart';
import '../../scheduler/presentation/scheduler_providers.dart';
import '../../store/domain/product.dart';
import '../data/firebase_diagnosis_model.dart';
import '../data/firestore_scan_quota_store.dart';
import '../data/firestore_scan_repository.dart';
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

/// Effective subscription tier combining immutable `users/{uid}.plan` and local Demo Pro.
final subscriptionPlanProvider = Provider<SubscriptionPlan>(
  (ref) => ref.watch(effectiveUserPlanProvider).effectivePlan,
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

/// Repository storing scan metadata in Firestore and leaf photos locally.
final scanRepositoryProvider = Provider<ScanRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  if (firestore != null) {
    return FirestoreScanRepository(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
      documentsDirectoryProvider: ref.watch(cropDoctorDocumentsDirProvider),
    );
  }
  return LocalScanRepository(
    preferences: ref.watch(sharedPreferencesProvider),
    documentsDirectoryProvider: ref.watch(cropDoctorDocumentsDirProvider),
  );
});

/// Reactive scan list (newest first) backed by [scanRepositoryProvider].
class ScanRecordsNotifier extends AsyncNotifier<List<ScanRecord>> {
  @override
  Future<List<ScanRecord>> build() async {
    final repo = ref.watch(scanRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo is FirestoreScanRepository && (uid == null || uid.isEmpty)) {
      return const <ScanRecord>[];
    }
    return repo.getAll();
  }

  Future<void> reload() async {
    final repo = ref.read(scanRepositoryProvider);
    final uid = ref.read(currentUidProvider);
    if (repo is FirestoreScanRepository && (uid == null || uid.isEmpty)) {
      state = const AsyncData(<ScanRecord>[]);
      return;
    }
    state = AsyncData(await repo.getAll());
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

/// Quota store backed by `users/{uid}/meta/scanQuota` (Firestore) or SharedPreferences.
final scanQuotaStoreProvider = Provider<ScanQuotaStore>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  if (firestore != null) {
    return FirestoreScanQuotaStore(
      firestore: firestore,
      readUid: () => ref.read(currentUidProvider),
      preferences: prefs,
    );
  }
  return ScanQuotaStore(preferences: prefs);
});

/// Reactive monthly scan quota state for the active user plan.
class ScanQuotaNotifier extends Notifier<ScanQuotaStatus> {
  int _mutationEpoch = 0;

  SubscriptionPlan _resolveCloudPlan(SubscriptionPlan effectivePlan) {
    final effective = ref.read(effectiveUserPlanProvider);
    return (effectivePlan == effective.effectivePlan)
        ? effective.cloudPlan
        : effectivePlan;
  }

  @override
  ScanQuotaStatus build() {
    final store = ref.watch(scanQuotaStoreProvider);
    final plan = ref.watch(subscriptionPlanProvider);
    final effective = ref.watch(effectiveUserPlanProvider);
    final cloudPlan = (plan == effective.effectivePlan)
        ? effective.cloudPlan
        : plan;
    final now = ref.watch(cropDoctorNowProvider);
    final uid = ref.watch(currentUidProvider);

    if (store is FirestoreScanQuotaStore && uid != null && uid.isNotEmpty) {
      Future.microtask(hydrate);
    }
    return store.readStatus(
      plan: plan,
      cloudPlan: cloudPlan,
      now: now(),
    );
  }

  Future<void> hydrate() async {
    final store = ref.read(scanQuotaStoreProvider);
    final plan = ref.read(subscriptionPlanProvider);
    final cloudPlan = _resolveCloudPlan(plan);
    final now = ref.read(cropDoctorNowProvider);
    final startEpoch = _mutationEpoch;

    if (store is FirestoreScanQuotaStore) {
      final hydrated = await store.hydrate(
        plan: plan,
        cloudPlan: cloudPlan,
        now: now(),
      );
      if (!ref.mounted || startEpoch != _mutationEpoch) return;
      state = hydrated;
      return;
    }
    state = store.readStatus(plan: plan, cloudPlan: cloudPlan, now: now());
  }

  Future<void> recordSuccessfulScan() async {
    _mutationEpoch += 1;
    final store = ref.read(scanQuotaStoreProvider);
    final plan = ref.read(subscriptionPlanProvider);
    final cloudPlan = _resolveCloudPlan(plan);
    final now = ref.read(cropDoctorNowProvider);
    state = await store.incrementUsed(
      plan: plan,
      cloudPlan: cloudPlan,
      now: now(),
    );
  }

  void refresh() {
    final store = ref.read(scanQuotaStoreProvider);
    final plan = ref.read(subscriptionPlanProvider);
    final cloudPlan = _resolveCloudPlan(plan);
    final now = ref.read(cropDoctorNowProvider);
    state = store.readStatus(
      plan: plan,
      cloudPlan: cloudPlan,
      now: now(),
    );
    if (store is FirestoreScanQuotaStore) {
      unawaited(hydrate());
    }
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

/// Live-capable catalog loaders backed by [diseaseRepositoryProvider] and
/// [treatmentRepositoryProvider] (Firestore with cached/bundled fallback).
final catalogDiseasesProvider = FutureProvider<List<Disease>>(
  (ref) async {
    final diseaseRepo = ref.watch(diseaseRepositoryProvider);
    if (diseaseRepo is LocalDiseaseRepository) {
      final bundle = await ref.watch(seedBundleProvider.future);
      return bundle.diseases;
    }
    final seen = <String>{};
    final result = <Disease>[];
    for (final crop in CropType.values) {
      final list = await diseaseRepo.getByCrop(crop.id);
      for (final disease in list) {
        if (seen.add(disease.id)) result.add(disease);
      }
    }
    return result;
  },
  retry: (_, _) => null,
);

final catalogTreatmentsProvider = FutureProvider<List<Treatment>>(
  (ref) async {
    final treatmentRepo = ref.watch(treatmentRepositoryProvider);
    if (treatmentRepo is LocalTreatmentRepository) {
      final bundle = await ref.watch(seedBundleProvider.future);
      return bundle.treatments;
    }
    return treatmentRepo.getAll();
  },
  retry: (_, _) => null,
);

/// Lookup maps combining active repository data with immediate seed readiness.
final cropDoctorDiseaseMapProvider = Provider<Map<String, Disease>>((ref) {
  final diseases =
      ref.watch(catalogDiseasesProvider).asData?.value ??
      ref.watch(seedBundleProvider).asData?.value.diseases;
  if (diseases == null) return const <String, Disease>{};
  return Map<String, Disease>.unmodifiable(<String, Disease>{
    for (final disease in diseases) disease.id: disease,
  });
});

final cropDoctorTreatmentByDiseaseMapProvider =
    Provider<Map<String, Treatment>>((ref) {
  final treatments =
      ref.watch(catalogTreatmentsProvider).asData?.value ??
      ref.watch(seedBundleProvider).asData?.value.treatments;
  if (treatments == null) return const <String, Treatment>{};
  return Map<String, Treatment>.unmodifiable(<String, Treatment>{
    for (final treatment in treatments) treatment.diseaseId: treatment,
  });
});

final cropDoctorProductMapProvider = Provider<Map<String, Product>>((ref) {
  final products =
      ref.watch(catalogProductsProvider).asData?.value ??
      ref.watch(seedBundleProvider).asData?.value.products;
  if (products == null) return const <String, Product>{};
  return Map<String, Product>.unmodifiable(<String, Product>{
    for (final product in products) product.id: product,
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
