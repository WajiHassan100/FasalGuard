import 'package:flutter/foundation.dart';

import '../../mandi/domain/mandi_rate.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/payment_verification.dart';
import '../../weather/domain/karachi_time.dart';
import 'mandi_bulk_paste_parser.dart';

/// Progress callback invoked after each server-acknowledged WriteBatch commit.
typedef BackfillBatchProgressCallback = void Function(
  int completedBatches,
  int totalBatches,
  int writtenSoFar,
);

/// Input row for saving a verified daily mandi rate for one crop.
@immutable
class AdminMandiEntryInput {
  const AdminMandiEntryInput({
    required this.cropId,
    required this.pricePerMaund,
  });

  final String cropId;
  final int pricePerMaund;
}

/// Counts returned after backfilling 30 days of deterministic history.
@immutable
class BackfillDemoResult {
  const BackfillDemoResult({
    required this.written,
    required this.skipped,
  });

  final int written;
  final int skipped;
}

/// Precomputed dry-run plan for backfilling all bundled crops across all cities.
@immutable
class BackfillAllPlan {
  const BackfillAllPlan({
    required this.pendingEntries,
    required this.skippedExisting,
    required this.totalPairs,
    required this.realAnchoredPairs,
    required this.days,
    required this.batchCount,
  });

  final List<MandiPriceEntry> pendingEntries;
  final int skippedExisting;
  final int totalPairs;
  final int realAnchoredPairs;
  final int days;
  final int batchCount;

  int get toCreate => pendingEntries.length;
}

/// Result summary after executing a batched backfill across all crops and cities.
@immutable
class BackfillAllResult {
  const BackfillAllResult({
    required this.written,
    required this.skipped,
    required this.remaining,
    required this.totalBatches,
    required this.completedBatches,
    this.failedBatchIndex,
    this.errorMessage,
  });

  final int written;
  final int skipped;
  final int remaining;
  final int totalBatches;
  final int completedBatches;
  final int? failedBatchIndex;
  final String? errorMessage;

  bool get hasFailure => errorMessage != null || remaining > 0;
}

/// Existing `mandi_prices` document snapshot used for bulk paste validation and preview.
@immutable
class MandiExistingSnapshot {
  const MandiExistingSnapshot({
    required this.existingDocIds,
    required this.entriesByPair,
  });

  final Set<String> existingDocIds;
  final Map<String, List<MandiPriceEntry>> entriesByPair;
}

/// Counts returned after importing bulk-pasted real mandi prices.
@immutable
class BulkPasteImportResult {
  const BulkPasteImportResult({
    required this.created,
    required this.overwritten,
    required this.skipped,
    required this.failed,
    this.errorMessage,
  });

  final int created;
  final int overwritten;
  final int skipped;
  final int failed;
  final String? errorMessage;

  bool get hasFailure => errorMessage != null || failed > 0;
}

/// Counts returned after seeding bundled products, diseases, and treatments.
@immutable
class SeedCatalogResult {
  const SeedCatalogResult({
    required this.created,
    required this.overwritten,
    required this.skipped,
    required this.failed,
  });

  final int created;
  final int overwritten;
  final int skipped;
  final int failed;
}

/// Typed exception raised when an admin operation fails validation, network,
/// or Firestore security-rule authorization.
class AdminOperationException implements Exception {
  const AdminOperationException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() =>
      code != null ? 'AdminOperationException($code): $message' : message;
}

/// Formats an instant as an Asia/Karachi `yyyy-MM-dd` calendar date string.
String formatKarachiIsoDate(DateTime instant) {
  final day = KarachiTime.karachiDay(instant);
  final y = day.year.toString().padLeft(4, '0');
  final m = day.month.toString().padLeft(2, '0');
  final d = day.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Contract for admin-only Cloud Firestore operations.
abstract interface class AdminRepository {
  /// Returns true only if `admins/{uid}` exists on Firestore.
  Future<bool> checkIsAdmin(String uid);

  /// Loads the latest recorded price per crop (if any) for [cityId].
  Future<Map<String, MandiRate?>> fetchLatestPricesForCity(String cityId);

  /// Saves manual daily mandi prices in a single server-acknowledged batch.
  Future<int> saveDailyMandiPrices({
    required DateTime date,
    required String cityId,
    required List<AdminMandiEntryInput> entries,
    String? sourceNote,
  });

  /// Writes deterministic history for missing dates only over [days]
  /// ending yesterday in Asia/Karachi.
  Future<BackfillDemoResult> backfillDemoHistory({
    required String cityId,
    String? cropId,
    int days = 30,
  });

  /// Scans all bundled crops across all cities for missing dates in the last [days]
  /// Asia/Karachi days and computes the exact batched write plan.
  Future<BackfillAllPlan> prepareBackfillAllPlan({
    int days = 30,
  });

  /// Executes [plan] in server-acknowledged batches of at most 500 writes.
  Future<BackfillAllResult> executeBackfillAllPlan(
    BackfillAllPlan plan, {
    BackfillBatchProgressCallback? onProgress,
  });

  /// Loads existing `mandi_prices` IDs and parsed entries per `(cropId, cityId)`
  /// for bulk paste preview validation.
  Future<MandiExistingSnapshot> fetchMandiExistingSnapshot();

  /// Writes validated bulk-pasted real mandi prices in server-acknowledged batches.
  Future<BulkPasteImportResult> importPastedMandiPrices({
    required List<MandiBulkPasteRow> rows,
    required MandiPriceSource source,
    required String sourceNote,
    required bool overwriteExisting,
    required Set<String> existingDocIds,
    BackfillBatchProgressCallback? onProgress,
  });

  /// Seeds products, diseases, and treatments from the validated bundle.
  Future<SeedCatalogResult> seedCatalogFromBundle({
    bool overwriteExisting = false,
  });

  /// Marks a treatment expert-verified with server timestamp attribution.
  Future<void> verifyTreatment({
    required String diseaseId,
    required String verifiedBy,
  });

  /// Reverts a treatment back to unverified demo status.
  Future<void> unverifyTreatment({
    required String diseaseId,
  });

  /// Loads JazzCash and EasyPaisa payment verification requests sorted with
  /// pending items first, then newest orders first.
  Future<List<PaymentVerificationRecord>> fetchPaymentVerifications();

  /// Approves or rejects a manual payment verification and syncs both the
  /// admin queue record and the customer's order document atomically.
  Future<void> reviewPaymentVerification({
    required PaymentVerificationRecord record,
    required PaymentVerificationStatus status,
    String? adminNote,
    required int nextOrderSteps,
  });
}
