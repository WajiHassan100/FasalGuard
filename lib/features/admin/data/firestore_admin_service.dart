import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/data/asset_json_loader.dart';
import '../../../core/data/demo_data_policy.dart';
import '../../../core/data/firestore_paths.dart';
import '../../../core/data/seed_validator.dart';
import '../../diseases/data/disease_firestore_mapper.dart';
import '../../diseases/data/treatment_firestore_mapper.dart';
import '../../diseases/domain/treatment.dart';
import '../../mandi/data/mandi_price_firestore_mapper.dart';
import '../../mandi/domain/mandi_price_generator.dart';
import '../../mandi/domain/mandi_rate.dart';
import '../../mandi/domain/sell_rules.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../store/data/product_firestore_mapper.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/admin_repository.dart';

/// Cloud Firestore implementation of [AdminRepository] requiring explicit
/// server acknowledgment so offline or unauthorized writes never look saved.
class FirestoreAdminService implements AdminRepository {
  FirestoreAdminService({
    required this.firestore,
    this.assetLoader = const RootBundleJsonLoader(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const Duration _writeTimeout = Duration(seconds: 12);
  static const int _maxBatchOps = 400;

  final FirebaseFirestore firestore;
  final AssetJsonLoader assetLoader;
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
    final endIso = formatKarachiIsoDate(today);
    final result = <String, MandiRate?>{};

    for (final crop in CropType.values) {
      final prefix = FirestorePaths.mandiPricePrefix(crop.id, cityId);
      final snap = await _serverOrDefaultQuery(
        firestore
            .collection(FirestorePaths.mandiPricesCollection)
            .where(FieldPath.documentId, isGreaterThanOrEqualTo: prefix)
            .where(
              FieldPath.documentId,
              isLessThanOrEqualTo: '$prefix$endIso',
            )
            .orderBy(FieldPath.documentId, descending: true)
            .limit(2),
      );

      final parsed = <MandiPriceEntry>[];
      for (final doc in snap.docs) {
        final entry = MandiPriceFirestoreMapper.fromFirestore(
          doc.data(),
          documentId: doc.id,
        );
        if (entry != null) parsed.add(entry);
      }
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
      final prefix = FirestorePaths.mandiPricePrefix(seed.cropId, cityId);
      final existingSnap = await _serverOrDefaultQuery(
        firestore
            .collection(FirestorePaths.mandiPricesCollection)
            .where(
              FieldPath.documentId,
              isGreaterThanOrEqualTo: '$prefix$startIso',
            )
            .where(
              FieldPath.documentId,
              isLessThanOrEqualTo: '$prefix$endIso',
            )
            .orderBy(FieldPath.documentId, descending: true),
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
          sourceNote: 'Backfilled demo history',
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
    for (var start = 0; start < pendingWrites.length; start += _maxBatchOps) {
      final end = (start + _maxBatchOps).clamp(0, pendingWrites.length);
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

    for (var start = 0; start < writes.length; start += _maxBatchOps) {
      final end = (start + _maxBatchOps).clamp(0, writes.length);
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
