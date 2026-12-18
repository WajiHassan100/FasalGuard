import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/crops/data/local_crop_repository.dart';
import '../../features/crops/domain/crop_repository.dart';
import '../../features/diseases/data/firestore_disease_repository.dart';
import '../../features/diseases/data/firestore_treatment_repository.dart';
import '../../features/diseases/data/local_disease_repository.dart';
import '../../features/diseases/data/local_treatment_repository.dart';
import '../../features/diseases/domain/disease_repository.dart';
import '../../features/diseases/domain/treatment_repository.dart';
import '../../features/mandi/data/firestore_mandi_repository.dart';
import '../../features/mandi/data/local_mandi_repository.dart';
import '../../features/mandi/domain/demo_event_controller.dart';
import '../../features/mandi/domain/mandi_repository.dart';
import '../../features/store/data/firestore_product_repository.dart';
import '../../features/store/data/local_product_repository.dart';
import '../../features/store/domain/product_repository.dart';
import '../l10n/locale_provider.dart';
import 'asset_json_loader.dart';
import 'catalog_origin_provider.dart';
import 'firestore_providers.dart';
import 'seed_validator.dart';

/// Provides the JSON asset loader (overridable in tests).
final assetJsonLoaderProvider = Provider<AssetJsonLoader>(
  (ref) => const RootBundleJsonLoader(),
);

/// Optional repository latency override used by tests.
final dataLatencyOverrideProvider = Provider<Duration?>((ref) => null);

/// Loads and cross-validates all bundled seed datasets once.
final seedBundleProvider = FutureProvider<SeedBundle>((ref) {
  final loader = ref.watch(assetJsonLoaderProvider);
  return SeedValidator.loadAndValidate(loader: loader);
});

final cropRepositoryProvider = Provider<CropRepository>((ref) {
  return LocalCropRepository(
    loader: ref.watch(assetJsonLoaderProvider),
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final diseaseRepositoryProvider = Provider<DiseaseRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final loader = ref.watch(assetJsonLoaderProvider);
  if (firestore != null) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final originNotifier = ref.read(catalogOriginProvider.notifier);
    return FirestoreDiseaseRepository(
      firestore: firestore,
      assetLoader: loader,
      preferences: prefs,
      onOriginResolved: originNotifier.setDiseasesOrigin,
    );
  }
  return LocalDiseaseRepository(
    loader: loader,
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final treatmentRepositoryProvider = Provider<TreatmentRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final loader = ref.watch(assetJsonLoaderProvider);
  if (firestore != null) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final originNotifier = ref.read(catalogOriginProvider.notifier);
    return FirestoreTreatmentRepository(
      firestore: firestore,
      bundledFallback: LocalTreatmentRepository(
        loader: loader,
        latencyOverride: Duration.zero,
      ),
      preferences: prefs,
      onOriginResolved: originNotifier.setTreatmentsOrigin,
    );
  }
  return LocalTreatmentRepository(
    loader: loader,
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final loader = ref.watch(assetJsonLoaderProvider);
  if (firestore != null) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final originNotifier = ref.read(catalogOriginProvider.notifier);
    return FirestoreProductRepository(
      firestore: firestore,
      bundledFallback: LocalProductRepository(
        loader: loader,
        latencyOverride: Duration.zero,
      ),
      preferences: prefs,
      onOriginResolved: originNotifier.setProductsOrigin,
    );
  }
  return LocalProductRepository(
    loader: loader,
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final mandiRepositoryProvider = Provider<MandiRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final loader = ref.watch(assetJsonLoaderProvider);
  if (firestore != null) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final originNotifier = ref.read(mandiOriginProvider.notifier);
    return FirestoreMandiRepository(
      firestore: firestore,
      loader: loader,
      preferences: prefs,
      readDemoEvents: () => ref.read(demoEventControllerProvider),
      onOriginResolved: originNotifier.setOrigin,
    );
  }
  return LocalMandiRepository(
    loader: loader,
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
    readDemoEvents: () => ref.read(demoEventControllerProvider),
  );
});
