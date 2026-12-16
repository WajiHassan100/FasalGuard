import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/crops/data/local_crop_repository.dart';
import '../../features/crops/domain/crop_repository.dart';
import '../../features/diseases/data/local_disease_repository.dart';
import '../../features/diseases/data/local_treatment_repository.dart';
import '../../features/diseases/domain/disease_repository.dart';
import '../../features/diseases/domain/treatment_repository.dart';
import '../../features/mandi/data/local_mandi_repository.dart';
import '../../features/mandi/domain/demo_event_controller.dart';
import '../../features/mandi/domain/mandi_repository.dart';
import '../../features/store/data/local_product_repository.dart';
import '../../features/store/domain/product_repository.dart';
import 'asset_json_loader.dart';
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
  return LocalDiseaseRepository(
    loader: ref.watch(assetJsonLoaderProvider),
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final treatmentRepositoryProvider = Provider<TreatmentRepository>((ref) {
  return LocalTreatmentRepository(
    loader: ref.watch(assetJsonLoaderProvider),
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return LocalProductRepository(
    loader: ref.watch(assetJsonLoaderProvider),
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
  );
});

final mandiRepositoryProvider = Provider<MandiRepository>((ref) {
  return LocalMandiRepository(
    loader: ref.watch(assetJsonLoaderProvider),
    latencyOverride: ref.watch(dataLatencyOverrideProvider),
    readDemoEvents: () => ref.read(demoEventControllerProvider),
  );
});
