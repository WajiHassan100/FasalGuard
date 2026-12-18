import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_providers.dart';
import '../../../core/data/firestore_providers.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../diseases/data/firestore_disease_repository.dart';
import '../../diseases/data/firestore_treatment_repository.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../mandi/presentation/mandi_providers.dart';
import '../../store/data/firestore_product_repository.dart';
import '../../store/presentation/store_providers.dart';
import '../data/firestore_admin_service.dart';
import '../domain/admin_repository.dart';

/// Exposes [AdminRepository] when Cloud Firestore is configured (null otherwise).
final adminRepositoryProvider = Provider<AdminRepository?>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  if (firestore == null) return null;
  return FirestoreAdminService(firestore: firestore);
});

/// Checks whether the current user owns `admins/{uid}` without ever listing
/// or exposing `admins`.
final isAdminProvider = FutureProvider<bool>(
  (ref) async {
    final repo = ref.watch(adminRepositoryProvider);
    final uid = ref.watch(currentUidProvider);
    if (repo == null || uid == null || uid.trim().isEmpty) {
      return false;
    }
    return repo.checkIsAdmin(uid);
  },
  retry: (_, _) => null,
);

/// Refreshes downstream mandi and/or catalog providers after a successful
/// admin mutation.
Future<void> refreshAfterAdminWrite(
  WidgetRef ref, {
  bool mandi = false,
  bool catalog = false,
}) async {
  if (mandi) {
    ref.invalidate(mandiRatesDataProvider);
    ref.invalidate(mandiAdvisorDataProvider);
    await ref.read(priceAlertEvaluatorProvider).evaluateAll();
  }
  if (catalog) {
    final productRepo = ref.read(productRepositoryProvider);
    if (productRepo is FirestoreProductRepository) {
      productRepo.invalidateCache();
    }
    final diseaseRepo = ref.read(diseaseRepositoryProvider);
    if (diseaseRepo is FirestoreDiseaseRepository) {
      diseaseRepo.invalidateCache();
    }
    final treatmentRepo = ref.read(treatmentRepositoryProvider);
    if (treatmentRepo is FirestoreTreatmentRepository) {
      treatmentRepo.invalidateCache();
    }

    ref.invalidate(catalogProductsProvider);
    ref.invalidate(catalogDiseasesProvider);
    ref.invalidate(catalogTreatmentsProvider);
    ref.invalidate(productDetailProvider);
    ref.invalidate(storeCatalogViewProvider);
  }
}
