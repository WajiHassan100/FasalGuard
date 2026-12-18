import 'package:flutter/foundation.dart';

import '../../mandi/domain/mandi_rate.dart';
import '../../weather/domain/karachi_time.dart';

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

/// Counts returned after backfilling 30 days of deterministic demo history.
@immutable
class BackfillDemoResult {
  const BackfillDemoResult({
    required this.written,
    required this.skipped,
  });

  final int written;
  final int skipped;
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

  /// Writes deterministic demo history for missing dates only over [days]
  /// ending yesterday in Asia/Karachi.
  Future<BackfillDemoResult> backfillDemoHistory({
    required String cityId,
    String? cropId,
    int days = 30,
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
}
