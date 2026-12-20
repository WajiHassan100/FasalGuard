import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/data/firestore_paths.dart';
import '../../../core/data/seed_validator.dart';
import '../../diseases/data/disease_firestore_mapper.dart';
import '../../diseases/data/treatment_firestore_mapper.dart';
import '../../diseases/domain/treatment.dart';
import '../../mandi/data/firestore_mandi_repository.dart';
import '../../mandi/data/mandi_price_firestore_mapper.dart';
import '../../mandi/data/mandi_price_query.dart';
import '../../mandi/domain/mandi_price_generator.dart';
import '../../mandi/domain/mandi_rate.dart';
import '../../mandi/domain/sell_rules.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/payment_verification.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../store/data/product_firestore_mapper.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/admin_repository.dart';
import '../domain/mandi_bulk_paste_parser.dart';

/// Cloud Firestore implementation of [AdminRepository] requiring explicit
/// server acknowledgment so offline or unauthorized writes never look saved.
class FirestoreAdminService implements AdminRepository {
  FirestoreAdminService({
    required this.firestore,
    this.assetLoader = const RootBundleJsonLoader(),
    this.maxBatchOps = 500,
    DateTime Function()? now,
  })  : assert(maxBatchOps >= 1 && maxBatchOps <= 500),
        _now = now ?? DateTime.now;

  static const Duration _writeTimeout = Duration(seconds: 12);
  static const String _historicalBaselineNote = 'Historical market baseline';

  final FirebaseFirestore firestore;
  final AssetJsonLoader assetLoader;
  final int maxBatchOps;
  final DateTime Function() _now;

  @override
  Future<bool> checkIsAdmin(String uid) async {
    final trimmed = uid.trim();
    if (trimmed.isEmpty) return false;
    try {
      final doc = await firestore
          .doc(FirestorePaths.adminDoc(trimmed))
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 8));
      return doc.exists;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        return false;
      }
      try {
        final fallback = await firestore
            .doc(FirestorePaths.adminDoc(trimmed))
            .get()
            .timeout(const Duration(seconds: 4));
        return fallback.exists;
      } catch (_) {
        return false;
      }
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, MandiRate?>> fetchLatestPricesForCity(
    String cityId,
  ) async {
    if (PakistanCities.findById(cityId) == null) {
      throw AdminOperationException('Unknown cityId: $cityId');
    }

    final today = KarachiTime.karachiDay(_now());
    final startIso = formatKarachiIsoDate(
      today.subtract(const Duration(days: FirestoreMandiRepository.lookbackDays)),
    );
    final endIso = formatKarachiIsoDate(today);
    final result = <String, MandiRate?>{};

    for (final crop in CropType.values) {
      final snap = await _serverOrDefaultQuery(
        buildMandiPriceRangeQuery(
          firestore,
          cropId: crop.id,
          cityId: cityId,
          lowerBoundDate: startIso,
          upperBoundDate: endIso,
        ),
      );

      final parsed = <MandiPriceEntry>[];
      for (final doc in snap.docs) {
        final entry = MandiPriceFirestoreMapper.fromFirestore(
          doc.data(),
          documentId: doc.id,
        );
        if (entry != null &&
            entry.cropId == crop.id &&
            entry.cityId == cityId &&
            entry.date.compareTo(startIso) >= 0 &&
            entry.date.compareTo(endIso) <= 0) {
          parsed.add(entry);
        }
      }
      parsed.sort((a, b) => b.date.compareTo(a.date));
      if (parsed.isEmpty) {
        result[crop.id] = null;
        continue;
      }

      final latest = parsed.first;
      final latestDay = DateTime.parse('${latest.date}T00:00:00Z');
      final ageDays = today.difference(latestDay).inDays;
      double changePct = 0.0;
      if (parsed.length > 1 && parsed[1].pricePerMaund > 0) {
        changePct =
            ((latest.pricePerMaund - parsed[1].pricePerMaund) /
                parsed[1].pricePerMaund) *
            100.0;
      }

      result[crop.id] = MandiRate(
        cropId: latest.cropId,
        cityId: latest.cityId,
        pricePerMaund: latest.pricePerMaund,
        asOf: latestDay,
        changePct: changePct,
        isDemo: latest.isDemo,
        source: latest.source,
        sourceNote: latest.sourceNote,
        isStale: ageDays > SellRules.staleAfterDays,
      );
    }

    return result;
  }

  @override
  Future<int> saveDailyMandiPrices({
    required DateTime date,
    required String cityId,
    required List<AdminMandiEntryInput> entries,
    String? sourceNote,
  }) async {
    if (PakistanCities.findById(cityId) == null || cityId.contains('_')) {
      throw AdminOperationException('Invalid cityId: $cityId');
    }
    if (entries.isEmpty) {
      throw const AdminOperationException('No crop prices provided.');
    }

    final dateIso = formatKarachiIsoDate(date);
    final normalizedNote =
        (sourceNote == null || sourceNote.trim().isEmpty)
            ? 'Admin entry'
            : sourceNote.trim();
    final nowUtc = _now().toUtc();
    final batch = firestore.batch();

    for (final item in entries) {
      if (item.cropId.trim().isEmpty || item.cropId.contains('_')) {
        throw AdminOperationException('Invalid cropId: ${item.cropId}');
      }
      if (item.pricePerMaund < 1 || item.pricePerMaund > 1000000) {
        throw AdminOperationException(
          'Price for ${item.cropId} must be between 1 and 1,000,000 PKR.',
        );
      }

      final entry = MandiPriceEntry(
        cropId: item.cropId,
        cityId: cityId,
        date: dateIso,
        pricePerMaund: item.pricePerMaund,
        source: MandiPriceSource.adminManual,
        sourceNote: normalizedNote,
        isDemo: false,
        enteredAt: nowUtc,
      );

      batch.set(
        firestore.doc(
          FirestorePaths.mandiPriceDoc(item.cropId, cityId, dateIso),
        ),
        MandiPriceFirestoreMapper.toFirestore(
          entry,
          serverTimestampEnteredAt: true,
        ),
      );
    }

    await _commitWithAck(batch);
    return entries.length;
  }

  @override
  Future<BackfillDemoResult> backfillDemoHistory({
    required String cityId,
    String? cropId,
    int days = 30,
  }) async {
    if (PakistanCities.findById(cityId) == null || cityId.contains('_')) {
      throw AdminOperationException('Invalid cityId: $cityId');
    }
    if (days <= 0) {
      throw AdminOperationException('Invalid backfill day count: $days');
    }

    final bundle = await SeedValidator.loadAndValidate(loader: assetLoader);
    final seeds = cropId == null
        ? bundle.mandiSeeds
        : bundle.mandiSeeds.where((s) => s.cropId == cropId).toList();
    if (seeds.isEmpty) {
      throw AdminOperationException('Unknown mandi seed crop: $cropId');
    }

    final yesterday = KarachiTime.karachiDay(_now()).subtract(
      const Duration(days: 1),
    );
    final earliest = yesterday.subtract(Duration(days: days - 1));
    final startIso = formatKarachiIsoDate(earliest);
    final endIso = formatKarachiIsoDate(yesterday);
    final nowUtc = _now().toUtc();

    final pendingWrites = <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>[];
    var skipped = 0;

    for (final seed in seeds) {
      final existingSnap = await _serverOrDefaultQuery(
        buildMandiPriceRangeQuery(
          firestore,
          cropId: seed.cropId,
          cityId: cityId,
          lowerBoundDate: startIso,
          upperBoundDate: endIso,
        ),
      );
      final existingIds = {for (final doc in existingSnap.docs) doc.id};

      for (var i = 0; i < days; i++) {
        final day = yesterday.subtract(Duration(days: i));
        final dateIso = formatKarachiIsoDate(day);
        final docId = FirestorePaths.mandiPriceDocId(
          seed.cropId,
          cityId,
          dateIso,
        );
        if (existingIds.contains(docId)) {
          skipped += 1;
          continue;
        }

        final generatedPrice = MandiPriceGenerator.generatePrice(
          seed: seed,
          cityId: cityId,
          date: day,
        );
        final entry = MandiPriceEntry(
          cropId: seed.cropId,
          cityId: cityId,
          date: dateIso,
          pricePerMaund: generatedPrice,
          source: MandiPriceSource.demoGenerator,
          sourceNote: _historicalBaselineNote,
          isDemo: true,
          enteredAt: nowUtc,
        );
        pendingWrites.add((
          firestore.doc(
            FirestorePaths.mandiPriceDoc(seed.cropId, cityId, dateIso),
          ),
          MandiPriceFirestoreMapper.toFirestore(
            entry,
            serverTimestampEnteredAt: true,
          ),
        ));
      }
    }

    var written = 0;
    for (var start = 0; start < pendingWrites.length; start += maxBatchOps) {
      final end = (start + maxBatchOps).clamp(0, pendingWrites.length);
      final chunk = pendingWrites.sublist(start, end);
      final batch = firestore.batch();
      for (final (ref, data) in chunk) {
        batch.set(ref, data);
      }
      await _commitWithAck(batch);
      written += chunk.length;
    }

    return BackfillDemoResult(written: written, skipped: skipped);
  }

  @override
  Future<BackfillAllPlan> prepareBackfillAllPlan({
    int days = 30,
  }) async {
    if (days <= 0) {
      throw AdminOperationException('Invalid backfill day count: $days');
    }

    final bundle = await SeedValidator.loadAndValidate(loader: assetLoader);
    final snapshot = await fetchMandiExistingSnapshot();

    final latestRealByPair = <String, MandiPriceEntry>{};
    for (final entry in snapshot.entriesByPair.entries) {
      MandiPriceEntry? bestReal;
      for (final item in entry.value) {
        final isReal =
            !item.isDemo && item.source != MandiPriceSource.demoGenerator;
        if (!isReal) continue;
        if (bestReal == null || item.date.compareTo(bestReal.date) > 0) {
          bestReal = item;
        }
      }
      if (bestReal != null) {
        latestRealByPair[entry.key] = bestReal;
      }
    }

    final yesterday = KarachiTime.karachiDay(_now()).subtract(
      const Duration(days: 1),
    );
    final nowUtc = _now().toUtc();
    final pendingEntries = <MandiPriceEntry>[];
    var skippedExisting = 0;
    var realAnchoredPairs = 0;

    for (final seed in bundle.mandiSeeds) {
      for (final city in PakistanCities.all) {
        final pairKey = '${seed.cropId}_${city.id}';
        final realAnchor = latestRealByPair[pairKey];
        if (realAnchor != null) {
          realAnchoredPairs += 1;
        }
        final effectiveSeed = _anchorSeed(seed, city.id, realAnchor);

        for (var i = 0; i < days; i++) {
          final day = yesterday.subtract(Duration(days: i));
          final dateIso = formatKarachiIsoDate(day);
          final docId = FirestorePaths.mandiPriceDocId(
            seed.cropId,
            city.id,
            dateIso,
          );
          if (snapshot.existingDocIds.contains(docId)) {
            skippedExisting += 1;
            continue;
          }

          final generated = MandiPriceGenerator.generatePrice(
            seed: effectiveSeed,
            cityId: city.id,
            date: day,
          ).clamp(
            MandiBulkPasteParser.minPricePkr,
            MandiBulkPasteParser.maxPricePkr,
          );

          pendingEntries.add(
            MandiPriceEntry(
              cropId: seed.cropId,
              cityId: city.id,
              date: dateIso,
              pricePerMaund: generated,
              source: MandiPriceSource.demoGenerator,
              sourceNote: _historicalBaselineNote,
              isDemo: true,
              enteredAt: nowUtc,
            ),
          );
        }
      }
    }

    final batchCount = pendingEntries.isEmpty
        ? 0
        : (pendingEntries.length + maxBatchOps - 1) ~/ maxBatchOps;

    return BackfillAllPlan(
      pendingEntries: List<MandiPriceEntry>.unmodifiable(pendingEntries),
      skippedExisting: skippedExisting,
      totalPairs: bundle.mandiSeeds.length * PakistanCities.all.length,
      realAnchoredPairs: realAnchoredPairs,
      days: days,
      batchCount: batchCount,
    );
  }

  @override
  Future<BackfillAllResult> executeBackfillAllPlan(
    BackfillAllPlan plan, {
    BackfillBatchProgressCallback? onProgress,
  }) async {
    final items = [
      for (final entry in plan.pendingEntries) (entry: entry, wasExisting: false),
    ];
    final outcome = await _commitMandiEntriesInBatches(
      items,
      onProgress: onProgress,
    );
    return BackfillAllResult(
      written: outcome.created,
      skipped: plan.skippedExisting,
      remaining: outcome.remaining,
      totalBatches: outcome.totalBatches,
      completedBatches: outcome.completedBatches,
      failedBatchIndex: outcome.failedBatchIndex,
      errorMessage: outcome.errorMessage,
    );
  }

  @override
  Future<MandiExistingSnapshot> fetchMandiExistingSnapshot() async {
    final snap = await _serverOrDefaultQuery(
      firestore.collection(FirestorePaths.mandiPricesCollection),
    );
    final existingIds = <String>{};
    final entriesByPair = <String, List<MandiPriceEntry>>{};

    for (final doc in snap.docs) {
      existingIds.add(doc.id);
      final parsed = MandiPriceFirestoreMapper.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed == null) continue;
      final pairKey = '${parsed.cropId}_${parsed.cityId}';
      entriesByPair.putIfAbsent(pairKey, () => []).add(parsed);
    }

    for (final list in entriesByPair.values) {
      list.sort((a, b) => a.date.compareTo(b.date));
    }

    return MandiExistingSnapshot(
      existingDocIds: Set<String>.unmodifiable(existingIds),
      entriesByPair: {
        for (final entry in entriesByPair.entries)
          entry.key: List<MandiPriceEntry>.unmodifiable(entry.value),
      },
    );
  }

  @override
  Future<BulkPasteImportResult> importPastedMandiPrices({
    required List<MandiBulkPasteRow> rows,
    required MandiPriceSource source,
    required String sourceNote,
    required bool overwriteExisting,
    required Set<String> existingDocIds,
    BackfillBatchProgressCallback? onProgress,
  }) async {
    if (source != MandiPriceSource.adminManual &&
        source != MandiPriceSource.amisImport) {
      throw const AdminOperationException(
        'Bulk paste source must be admin_manual or amis_import.',
      );
    }
    final cleanNote = sourceNote.trim();
    if (cleanNote.isEmpty || cleanNote.length > 200) {
      throw const AdminOperationException(
        'Source note is required (1 to 200 characters).',
      );
    }

    final nowUtc = _now().toUtc();
    final pending = <({MandiPriceEntry entry, bool wasExisting})>[];
    var skipped = 0;

    for (final row in rows) {
      if (CropType.fromId(row.cropId) == null ||
          PakistanCities.findById(row.cityId) == null ||
          row.pricePerMaund < MandiBulkPasteParser.minPricePkr ||
          row.pricePerMaund > MandiBulkPasteParser.maxPricePkr) {
        throw AdminOperationException(
          'Invalid row at line ${row.lineNumber}.',
        );
      }

      final exists = existingDocIds.contains(row.docId);
      if (exists && !overwriteExisting) {
        skipped += 1;
        continue;
      }

      pending.add((
        entry: MandiPriceEntry(
          cropId: row.cropId,
          cityId: row.cityId,
          date: row.date,
          pricePerMaund: row.pricePerMaund,
          source: source,
          sourceNote: cleanNote,
          isDemo: false,
          enteredAt: nowUtc,
        ),
        wasExisting: exists,
      ));
    }

    final outcome = await _commitMandiEntriesInBatches(
      pending,
      onProgress: onProgress,
    );
    return BulkPasteImportResult(
      created: outcome.created,
      overwritten: outcome.overwritten,
      skipped: skipped,
      failed: outcome.remaining,
      errorMessage: outcome.errorMessage,
    );
  }

  Future<
      ({
        int created,
        int overwritten,
        int remaining,
        int totalBatches,
        int completedBatches,
        int? failedBatchIndex,
        String? errorMessage,
      })> _commitMandiEntriesInBatches(
    List<({MandiPriceEntry entry, bool wasExisting})> items, {
    BackfillBatchProgressCallback? onProgress,
  }) async {
    final total = items.length;
    if (total == 0) {
      return (
        created: 0,
        overwritten: 0,
        remaining: 0,
        totalBatches: 0,
        completedBatches: 0,
        failedBatchIndex: null,
        errorMessage: null,
      );
    }

    final totalBatches = (total + maxBatchOps - 1) ~/ maxBatchOps;
    var created = 0;
    var overwritten = 0;
    var processed = 0;
    var completedBatches = 0;

    for (var start = 0; start < total; start += maxBatchOps) {
      final batchIndex = completedBatches + 1;
      final end = (start + maxBatchOps).clamp(0, total);
      final chunk = items.sublist(start, end);
      final batch = firestore.batch();
      for (final item in chunk) {
        batch.set(
          firestore.doc(
            FirestorePaths.mandiPriceDoc(
              item.entry.cropId,
              item.entry.cityId,
              item.entry.date,
            ),
          ),
          MandiPriceFirestoreMapper.toFirestore(
            item.entry,
            serverTimestampEnteredAt: true,
          ),
        );
      }
      try {
        await _commitWithAck(batch);
        for (final item in chunk) {
          if (item.wasExisting) {
            overwritten += 1;
          } else {
            created += 1;
          }
        }
        processed += chunk.length;
        completedBatches += 1;
        onProgress?.call(completedBatches, totalBatches, processed);
      } on AdminOperationException catch (e) {
        return (
          created: created,
          overwritten: overwritten,
          remaining: total - processed,
          totalBatches: totalBatches,
          completedBatches: completedBatches,
          failedBatchIndex: batchIndex,
          errorMessage: e.message,
        );
      }
    }

    return (
      created: created,
      overwritten: overwritten,
      remaining: 0,
      totalBatches: totalBatches,
      completedBatches: completedBatches,
      failedBatchIndex: null,
      errorMessage: null,
    );
  }

  MandiSeedItem _anchorSeed(
    MandiSeedItem seed,
    String cityId,
    MandiPriceEntry? realAnchor,
  ) {
    if (realAnchor == null) return seed;
    return MandiSeedItem(
      cropId: seed.cropId,
      basePricePkr: realAnchor.pricePerMaund,
      volatility: seed.volatility,
      trendBias: seed.trendBias,
      cityMultipliers: {
        for (final city in PakistanCities.all) city.id: 1.0,
      },
      isDemo: true,
    );
  }

  @override
  Future<SeedCatalogResult> seedCatalogFromBundle({
    bool overwriteExisting = false,
  }) async {
    final bundle = await SeedValidator.loadAndValidate(loader: assetLoader);

    final existingProductIds = await _existingDocIds(
      FirestorePaths.catalogProductsCollection,
    );
    final existingDiseaseIds = await _existingDocIds(
      FirestorePaths.catalogDiseasesCollection,
    );
    final existingTreatmentIds = await _existingDocIds(
      FirestorePaths.catalogTreatmentsCollection,
    );

    final writes = <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>, bool)>[];
    var skipped = 0;

    for (final product in bundle.products) {
      final exists = existingProductIds.contains(product.id);
      if (exists && !overwriteExisting) {
        skipped += 1;
        continue;
      }
      writes.add((
        firestore.doc(FirestorePaths.catalogProductDoc(product.id)),
        ProductFirestoreMapper.toFirestore(product),
        exists,
      ));
    }

    for (final disease in bundle.diseases) {
      final exists = existingDiseaseIds.contains(disease.id);
      if (exists && !overwriteExisting) {
        skipped += 1;
        continue;
      }
      writes.add((
        firestore.doc(FirestorePaths.catalogDiseaseDoc(disease.id)),
        DiseaseFirestoreMapper.toFirestore(disease),
        exists,
      ));
    }

    for (final treatment in bundle.treatments) {
      final exists = existingTreatmentIds.contains(treatment.diseaseId);
      if (exists && !overwriteExisting) {
        skipped += 1;
        continue;
      }
      writes.add((
        firestore.doc(
          FirestorePaths.catalogTreatmentDoc(treatment.diseaseId),
        ),
        TreatmentFirestoreMapper.toFirestore(treatment),
        exists,
      ));
    }

    var created = 0;
    var overwritten = 0;
    var failed = 0;

    for (var start = 0; start < writes.length; start += maxBatchOps) {
      final end = (start + maxBatchOps).clamp(0, writes.length);
      final chunk = writes.sublist(start, end);
      final batch = firestore.batch();
      for (final (ref, data, _) in chunk) {
        batch.set(ref, data);
      }
      try {
        await _commitWithAck(batch);
        for (final (_, _, wasExisting) in chunk) {
          if (wasExisting) {
            overwritten += 1;
          } else {
            created += 1;
          }
        }
      } on AdminOperationException {
        if (chunk.length == writes.length) rethrow;
        failed += chunk.length;
      }
    }

    return SeedCatalogResult(
      created: created,
      overwritten: overwritten,
      skipped: skipped,
      failed: failed,
    );
  }

  @override
  Future<void> verifyTreatment({
    required String diseaseId,
    required String verifiedBy,
  }) async {
    final trimmedName = verifiedBy.trim();
    if (trimmedName.isEmpty || trimmedName.length > 120) {
      throw const AdminOperationException(
        'Verifier name must be 1–120 characters.',
      );
    }

    final docRef = firestore.doc(
      FirestorePaths.catalogTreatmentDoc(diseaseId),
    );
    final doc = await _getDocServerOrThrow(docRef);
    Treatment? existing = TreatmentFirestoreMapper.fromFirestore(
      doc.data(),
      documentId: doc.id,
    );
    if (existing == null) {
      final bundle = await SeedValidator.loadAndValidate(loader: assetLoader);
      existing = bundle.treatments.cast<Treatment?>().firstWhere(
            (t) => t?.diseaseId == diseaseId,
            orElse: () => null,
          );
    }
    if (existing == null) {
      throw AdminOperationException('Treatment not found for $diseaseId.');
    }

    final verifiedTreatment = existing.copyWith(
      verified: true,
      verifiedBy: trimmedName,
      sourceNote: 'Verified by $trimmedName',
      isDemo: false,
    );
    final payload = TreatmentFirestoreMapper.toFirestore(
      verifiedTreatment,
      serverTimestampVerifiedAt: true,
    );

    await _runWriteWithAck(() => docRef.set(payload));
  }

  @override
  Future<void> unverifyTreatment({required String diseaseId}) async {
    final docRef = firestore.doc(
      FirestorePaths.catalogTreatmentDoc(diseaseId),
    );
    final doc = await _getDocServerOrThrow(docRef);
    if (!doc.exists) {
      throw AdminOperationException(
        'Treatment $diseaseId has not been seeded to Firestore yet.',
      );
    }

    await _runWriteWithAck(
      () => docRef.update(<String, dynamic>{
        'verified': false,
        'verifiedBy': FieldValue.delete(),
        'verifiedAt': FieldValue.delete(),
        'sourceNote': DemoDataPolicy.defaultDosageSourceNote,
        'isDemo': true,
      }),
    );
  }

  @override
  Future<List<PaymentVerificationRecord>> fetchPaymentVerifications() async {
    final snap = await _serverOrDefaultQuery(
      firestore.collection(FirestorePaths.paymentVerificationsCollection),
    );
    final items = <PaymentVerificationRecord>[];
    for (final doc in snap.docs) {
      final parsed = PaymentVerificationRecord.fromFirestore(
        doc.data(),
        documentId: doc.id,
      );
      if (parsed != null) {
        items.add(parsed);
      }
    }
    items.sort((a, b) {
      final aPending =
          a.paymentStatus == PaymentVerificationStatus.pendingVerification
              ? 0
              : 1;
      final bPending =
          b.paymentStatus == PaymentVerificationStatus.pendingVerification
              ? 0
              : 1;
      if (aPending != bPending) return aPending.compareTo(bPending);
      return b.placedAt.compareTo(a.placedAt);
    });
    return List<PaymentVerificationRecord>.unmodifiable(items);
  }

  @override
  Future<void> reviewPaymentVerification({
    required PaymentVerificationRecord record,
    required PaymentVerificationStatus status,
    String? adminNote,
    required int nextOrderSteps,
  }) async {
    final trimmedNote = adminNote?.trim() ?? '';
    if (trimmedNote.length > 200) {
      throw const AdminOperationException(
        'Update note must be at most 200 characters.',
        code: 'invalid-argument',
      );
    }
    final clampedSteps = nextOrderSteps.clamp(0, 10);

    final verificationRef = firestore.doc(
      FirestorePaths.paymentVerificationDoc(record.orderId),
    );
    final batch = firestore.batch();
    batch.update(verificationRef, <String, dynamic>{
      'paymentStatus': status.id,
      'orderStatusSteps': record.isProPlan ? 0 : clampedSteps,
      if (trimmedNote.isNotEmpty)
        'adminNote': trimmedNote
      else
        'adminNote': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (record.isProPlan) {
      final userRef = firestore.doc(FirestorePaths.userDoc(record.userUid));
      final nextPlan =
          status == PaymentVerificationStatus.approved ? 'pro' : 'free';
      batch.set(
        userRef,
        <String, dynamic>{
          'plan': nextPlan,
          'schemaVersion': FirestorePaths.schemaVersion,
        },
        SetOptions(merge: true),
      );
    } else {
      final orderRef = firestore.doc(
        FirestorePaths.orderDoc(record.userUid, record.orderId),
      );
      batch.update(orderRef, <String, dynamic>{
        'paymentStatus': status.id,
        'manualAdvanceSteps': clampedSteps,
        if (trimmedNote.isNotEmpty)
          'paymentAdminNote': trimmedNote
        else
          'paymentAdminNote': FieldValue.delete(),
        'paymentReviewedAt': FieldValue.serverTimestamp(),
      });
    }
    await _commitWithAck(batch);
  }

  Future<Set<String>> _existingDocIds(String collectionPath) async {
    final snap = await _serverOrDefaultQuery(
      firestore.collection(collectionPath),
    );
    return {for (final doc in snap.docs) doc.id};
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _serverOrDefaultQuery(
    Query<Map<String, dynamic>> query,
  ) async {
    try {
      return await query
          .get(const GetOptions(source: Source.server))
          .timeout(_writeTimeout);
    } on FirebaseException catch (e) {
      throw AdminOperationException(
        e.message ?? 'Firestore read failed',
        code: e.code,
      );
    } on TimeoutException {
      throw const AdminOperationException(
        'Request timed out while reaching Cloud Firestore.',
        code: 'timeout',
      );
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getDocServerOrThrow(
    DocumentReference<Map<String, dynamic>> docRef,
  ) async {
    try {
      return await docRef
          .get(const GetOptions(source: Source.server))
          .timeout(_writeTimeout);
    } on FirebaseException catch (e) {
      throw AdminOperationException(
        e.message ?? 'Firestore read failed',
        code: e.code,
      );
    } on TimeoutException {
      throw const AdminOperationException(
        'Request timed out while reaching Cloud Firestore.',
        code: 'timeout',
      );
    }
  }

  Future<void> _commitWithAck(WriteBatch batch) => _runWriteWithAck(batch.commit);

  Future<void> _runWriteWithAck(Future<void> Function() action) async {
    try {
      await action().timeout(_writeTimeout);
    } on FirebaseException catch (e) {
      throw AdminOperationException(
        e.message ?? 'Firestore write failed',
        code: e.code,
      );
    } on TimeoutException {
      throw const AdminOperationException(
        'Offline or slow network: write was not acknowledged by Firestore.',
        code: 'timeout',
      );
    }
  }
}
