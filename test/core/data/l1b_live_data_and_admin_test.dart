import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/catalog_origin_provider.dart';
import 'package:fasalguard/core/data/data_origin.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/data_unavailable.dart';
import 'package:fasalguard/core/data/demo_data_policy.dart';
import 'package:fasalguard/core/data/firestore_catalog_loader.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/features/admin/data/firestore_admin_service.dart';
import 'package:fasalguard/features/admin/domain/admin_repository.dart';
import 'package:fasalguard/features/agent/domain/agent_tool.dart';
import 'package:fasalguard/features/agent/domain/number_guard.dart';
import 'package:fasalguard/features/agent/presentation/agent_providers.dart';
import 'package:fasalguard/features/diseases/data/disease_firestore_mapper.dart';
import 'package:fasalguard/features/diseases/data/firestore_disease_repository.dart';
import 'package:fasalguard/features/diseases/data/firestore_treatment_repository.dart';
import 'package:fasalguard/features/diseases/data/local_treatment_repository.dart';
import 'package:fasalguard/features/diseases/data/treatment_firestore_mapper.dart';
import 'package:fasalguard/features/diseases/domain/disease.dart';
import 'package:fasalguard/features/diseases/domain/treatment.dart';
import 'package:fasalguard/features/mandi/data/firestore_mandi_repository.dart';
import 'package:fasalguard/features/mandi/data/mandi_price_firestore_mapper.dart';
import 'package:fasalguard/features/mandi/data/mandi_price_query.dart';
import 'package:fasalguard/features/mandi/domain/demo_event_controller.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/mandi/domain/price_trend.dart';
import 'package:fasalguard/features/mandi/domain/sell_advisor.dart';
import 'package:fasalguard/features/mandi/domain/sell_rules.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/store/data/firestore_product_repository.dart';
import 'package:fasalguard/features/store/data/local_product_repository.dart';
import 'package:fasalguard/features/store/data/product_firestore_mapper.dart';
import 'package:fasalguard/features/store/domain/product.dart';
import 'package:fasalguard/features/weather/domain/weather_forecast.dart';
import 'package:fasalguard/features/weather/domain/weather_repository.dart';
import 'package:fasalguard/features/weather/presentation/weather_providers.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async {
    return assets[assetPath]!;
  }
}

class _DummyWeatherRepo implements WeatherRepository {
  @override
  Future<WeatherForecast> getForecast(
    PakistanCity city, {
    bool forceRefresh = false,
  }) async {
    final now = DateTime.utc(2026, 12, 18, 6);
    return WeatherForecast(
      cityId: city.id,
      latitude: city.latitude,
      longitude: city.longitude,
      current: CurrentWeather(
        time: now,
        temperatureC: 24,
        relativeHumidity: 45,
        weatherCode: 0,
        windSpeedKmh: 7,
        precipitationMm: 0,
      ),
      hourly: const [],
      daily: const [],
      fetchedAt: now,
      isFromCache: false,
    );
  }
}

// ignore: subtype_of_sealed_class
class _OfflineServerCollectionRef extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _OfflineServerCollectionRef(this._delegate);

  final CollectionReference<Map<String, dynamic>> _delegate;

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) {
    if (options?.source == Source.cache) {
      return _delegate.get(options);
    }
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unavailable',
      message: 'Simulated offline network',
    );
  }
}

// ignore: subtype_of_sealed_class
class _OfflineCatalogFirestore extends Fake implements FirebaseFirestore {
  _OfflineCatalogFirestore(this._delegate);

  final FakeFirebaseFirestore _delegate;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _OfflineServerCollectionRef(_delegate.collection(collectionPath));
  }
}

// ignore: subtype_of_sealed_class
/// Captures executed Firestore queries and fails fast if any code path adds a
/// descending `FieldPath.documentId` orderBy or `limit()` on ascending bounds.
class _NoIndexGuardQuery extends Fake implements Query<Map<String, dynamic>> {
  _NoIndexGuardQuery(this._delegate, this._onExecuted);

  final Query<Map<String, dynamic>> _delegate;
  final void Function(Query<Map<String, dynamic>> query) _onExecuted;

  @override
  Map<String, dynamic> get parameters => _delegate.parameters;

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    return _NoIndexGuardQuery(
      _delegate.where(
        field,
        isEqualTo: isEqualTo,
        isNotEqualTo: isNotEqualTo,
        isLessThan: isLessThan,
        isLessThanOrEqualTo: isLessThanOrEqualTo,
        isGreaterThan: isGreaterThan,
        isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
        arrayContains: arrayContains,
        arrayContainsAny: arrayContainsAny,
        whereIn: whereIn,
        whereNotIn: whereNotIn,
        isNull: isNull,
      ),
      _onExecuted,
    );
  }

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    if (descending) {
      fail('Descending orderBy($field) requires a Firestore index.');
    }
    return _NoIndexGuardQuery(
      _delegate.orderBy(field, descending: descending),
      _onExecuted,
    );
  }

  @override
  Query<Map<String, dynamic>> limit(int limit) {
    fail('limit($limit) on ascending range query could drop newest entries.');
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) {
    _onExecuted(_delegate);
    return _delegate.get(options);
  }
}

// ignore: subtype_of_sealed_class
class _NoIndexGuardCollectionRef extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _NoIndexGuardCollectionRef(this._delegate, this._onExecuted);

  final CollectionReference<Map<String, dynamic>> _delegate;
  final void Function(Query<Map<String, dynamic>> query) _onExecuted;

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    return _NoIndexGuardQuery(_delegate, _onExecuted).where(
      field,
      isEqualTo: isEqualTo,
      isNotEqualTo: isNotEqualTo,
      isLessThan: isLessThan,
      isLessThanOrEqualTo: isLessThanOrEqualTo,
      isGreaterThan: isGreaterThan,
      isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
      arrayContains: arrayContains,
      arrayContainsAny: arrayContainsAny,
      whereIn: whereIn,
      whereNotIn: whereNotIn,
      isNull: isNull,
    );
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) {
    _onExecuted(_delegate);
    return _delegate.get(options);
  }
}

// ignore: subtype_of_sealed_class
class _NoIndexGuardFirestore extends Fake implements FirebaseFirestore {
  _NoIndexGuardFirestore(this._delegate);

  final FakeFirebaseFirestore _delegate;
  final List<Query<Map<String, dynamic>>> executedQueries =
      <Query<Map<String, dynamic>>>[];

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _NoIndexGuardCollectionRef(
      _delegate.collection(collectionPath),
      executedQueries.add,
    );
  }

  @override
  DocumentReference<Map<String, dynamic>> doc(String documentPath) =>
      _delegate.doc(documentPath);

  @override
  WriteBatch batch() => _delegate.batch();
}

void assertNoDescendingDocumentIdOrderBy(
  Iterable<Query<Map<String, dynamic>>> queries,
) {
  expect(queries, isNotEmpty);
  for (final query in queries) {
    final params = query.parameters;
    final orderedBy = (params['orderedBy'] as List?) ?? const [];
    final directions = (params['orderedByDirection'] as List?) ?? const [];
    for (var i = 0; i < orderedBy.length; i++) {
      final isDesc = i < directions.length && directions[i] == true;
      expect(
        isDesc,
        isFalse,
        reason: 'Descending orderBy on ${orderedBy[i]} requires an index.',
      );
    }
  }
}

Map<String, Map<String, dynamic>> _loadSeedAssetsFromDisk() {
  const paths = <String>[
    'assets/data/crops.json',
    'assets/data/diseases.json',
    'assets/data/treatments.json',
    'assets/data/products.json',
    'assets/data/mandi_seed.json',
    'assets/data/mandi_markets.json',
  ];
  return <String, Map<String, dynamic>>{
    for (final path in paths)
      path: jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
  };
}

Product _sampleProduct({String id = 'prod_1', bool isDemo = false}) {
  return Product(
    id: id,
    names: const LocalizedText(
      en: 'Propiconazole 25 EC',
      ur: 'پروپیکونازول 25 ای سی',
      urLatn: 'Propiconazole 25 EC',
    ),
    category: ProductCategory.fungicide,
    activeIngredient: 'Propiconazole 25%',
    packSize: 250,
    unit: 'ml',
    pricePkr: 1450,
    rating: 4.5,
    reviewCount: 18,
    brandName: 'AgriCare Verified',
    sponsored: false,
    partnerLabel: null,
    inStock: true,
    deliveryDays: 2,
    relatedDiseaseIds: const ['wheat_leaf_rust'],
    relatedCropIds: const ['wheat'],
    iconKey: 'fungicide',
    isDemo: isDemo,
  );
}

Disease _sampleDisease() {
  return const Disease(
    id: 'wheat_leaf_rust',
    cropId: 'wheat',
    aiLabel: 'wheat_leaf_rust',
    names: LocalizedText(
      en: 'Wheat Leaf Rust',
      ur: 'گندم کا پتوں کا زنگ',
      urLatn: 'Gandum ka pattay ka zang',
    ),
    symptoms: [
      LocalizedText(
        en: 'Orange-brown pustules on leaves',
        ur: 'پتوں پر نارنجی بھورے دھبے',
        urLatn: 'Patton par narangi dhabbay',
      ),
    ],
    severityLevels: ['low', 'medium', 'high'],
    hasChemicalControl: true,
    isDemo: false,
  );
}

Treatment _sampleTreatment({
  bool verified = false,
  String? verifiedBy,
  DateTime? verifiedAt,
}) {
  return Treatment(
    id: 'tr_wheat_leaf_rust',
    diseaseId: 'wheat_leaf_rust',
    medicineProductIds: const ['prod_1'],
    activeIngredient: 'Propiconazole',
    dosagePerAcre: const Dosage(amount: 200, unit: 'ml'),
    waterPerAcreLitres: 120,
    applicationIntervalDays: 14,
    maxApplications: 2,
    preHarvestIntervalDays: 21,
    bestSprayConditions: const LocalizedText(
      en: 'Dry morning wind < 15 km/h',
      ur: 'خشک صبح ہلکی ہوا میں',
      urLatn: 'Khushk subah halki hawa mein',
    ),
    safetyNotes: const LocalizedText(
      en: 'Wear gloves and mask',
      ur: 'دستانے اور ماسک پہنیں',
      urLatn: 'Dastanay aur mask pehnein',
    ),
    culturalAdvice: const LocalizedText(
      en: 'Remove infected debris',
      ur: 'متاثرہ پتے ہٹا دیں',
      urLatn: 'Mutassira pattay hata dein',
    ),
    verified: verified,
    verifiedBy: verifiedBy,
    verifiedAt: verifiedAt,
    sourceNote: verified
        ? 'Verified by $verifiedBy'
        : DemoDataPolicy.defaultDosageSourceNote,
    isDemo: !verified,
  );
}

Future<void> _putMandiPrice(
  FakeFirebaseFirestore firestore, {
  required String cropId,
  required String cityId,
  required String date,
  required int pricePkr,
  MandiPriceSource source = MandiPriceSource.adminManual,
  String? sourceNote,
}) async {
  final entry = MandiPriceEntry(
    cropId: cropId,
    cityId: cityId,
    date: date,
    pricePerMaund: pricePkr,
    source: source,
    sourceNote: sourceNote,
    isDemo: source == MandiPriceSource.demoGenerator,
    enteredAt: DateTime.utc(2026, 12, 18, 6),
  );
  await firestore
      .doc(FirestorePaths.mandiPriceDoc(cropId, cityId, date))
      .set(MandiPriceFirestoreMapper.toFirestore(entry));
}

void main() {
  late Map<String, Map<String, dynamic>> seedAssets;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    seedAssets = _loadSeedAssetsFromDisk();
  });

  group('L1b Firestore Mappers & Corrupt Documents', () {
    test('Product, Disease & Treatment roundtrip and reject corrupt docs', () {
      final prodMap = ProductFirestoreMapper.toFirestore(
        _sampleProduct(isDemo: false),
      );
      final parsedProd = ProductFirestoreMapper.fromFirestore(
        prodMap,
        documentId: 'prod_1',
      );
      expect(parsedProd, isNotNull);
      expect(parsedProd!.isDemo, isFalse);
      expect(
        ProductFirestoreMapper.fromFirestore(prodMap, documentId: 'wrong_id'),
        isNull,
      );
      expect(
        ProductFirestoreMapper.fromFirestore(
          <String, dynamic>{...prodMap, 'schemaVersion': 99},
          documentId: 'prod_1',
        ),
        isNull,
      );

      final disMap = DiseaseFirestoreMapper.toFirestore(_sampleDisease());
      final parsedDisease = DiseaseFirestoreMapper.fromFirestore(
        disMap,
        documentId: 'wheat_leaf_rust',
      );
      expect(parsedDisease?.isDemo, isFalse);
      expect(
        DiseaseFirestoreMapper.fromFirestore(
          <String, dynamic>{...disMap, 'symptoms': 'bad'},
          documentId: 'wheat_leaf_rust',
        ),
        isNull,
      );

      final verifiedAt = DateTime.utc(2026, 12, 17, 10);
      final trMap = TreatmentFirestoreMapper.toFirestore(
        _sampleTreatment(
          verified: true,
          verifiedBy: 'Dr. Tariq',
          verifiedAt: verifiedAt,
        ),
      );
      final parsedTr = TreatmentFirestoreMapper.fromFirestore(
        trMap,
        documentId: 'wheat_leaf_rust',
      );
      expect(parsedTr?.verified, isTrue);
      expect(parsedTr?.verifiedBy, 'Dr. Tariq');
      expect(parsedTr?.verifiedAt, verifiedAt);
      expect(
        TreatmentFirestoreMapper.fromFirestore(trMap, documentId: 'other'),
        isNull,
      );
    });

    test('MandiPriceFirestoreMapper validates id, date calendar, underscore and isDemo', () {
      final entry = MandiPriceEntry(
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-18',
        pricePerMaund: 3750,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Admin entry',
        isDemo: false,
        enteredAt: DateTime.utc(2026, 12, 18, 7),
      );
      final doc = MandiPriceFirestoreMapper.toFirestore(entry);
      final roundtrip = MandiPriceFirestoreMapper.fromFirestore(
        doc,
        documentId: 'wheat_multan_2026-12-18',
      );
      expect(roundtrip?.pricePerMaund, 3750);
      expect(roundtrip?.isDemo, isFalse);

      // Mismatched documentId
      expect(
        MandiPriceFirestoreMapper.fromFirestore(
          doc,
          documentId: 'wheat_lahore_2026-12-18',
        ),
        isNull,
      );
      // Invalid calendar date (Feb 30)
      expect(
        MandiPriceFirestoreMapper.fromFirestore(
          <String, dynamic>{...doc, 'date': '2026-02-30'},
          documentId: 'wheat_multan_2026-02-30',
        ),
        isNull,
      );
      // demo_generator with isDemo=false rejected
      expect(
        MandiPriceFirestoreMapper.fromFirestore(
          <String, dynamic>{
            ...doc,
            'source': 'demo_generator',
            'isDemo': false,
          },
          documentId: 'wheat_multan_2026-12-18',
        ),
        isNull,
      );
      // Underscore inside cropId rejected
      expect(
        MandiPriceFirestoreMapper.fromFirestore(
          <String, dynamic>{...doc, 'cropId': 'bad_crop'},
          documentId: 'bad_crop_multan_2026-12-18',
        ),
        isNull,
      );
    });
  });

  group('Firestore Catalogue Repositories & DataOrigin', () {
    test('loads live Firestore catalog, falls back to bundled when empty, and resolves cached when server offline', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      final assetLoader = _DiskAssetJsonLoader(seedAssets);

      DataOrigin? resolvedProductOrigin;
      final emptyProductRepo = FirestoreProductRepository(
        firestore: firestore,
        bundledFallback: LocalProductRepository(
          loader: assetLoader,
          latencyOverride: Duration.zero,
        ),
        preferences: prefs,
        onOriginResolved: (o) => resolvedProductOrigin = o,
      );

      final bundledProducts = await emptyProductRepo.getAll();
      expect(bundledProducts, isNotEmpty);
      expect(resolvedProductOrigin?.type, DataOriginType.bundledFallback);

      // Seed live product + disease + verified treatment
      await firestore
          .doc(FirestorePaths.catalogProductDoc('prod_1'))
          .set(ProductFirestoreMapper.toFirestore(_sampleProduct(isDemo: false)));
      await firestore
          .doc(FirestorePaths.catalogDiseaseDoc('wheat_leaf_rust'))
          .set(DiseaseFirestoreMapper.toFirestore(_sampleDisease()));
      await firestore
          .doc(FirestorePaths.catalogTreatmentDoc('wheat_leaf_rust'))
          .set(
            TreatmentFirestoreMapper.toFirestore(
              _sampleTreatment(
                verified: true,
                verifiedBy: 'Dr. Ahmad',
                verifiedAt: DateTime.utc(2026, 12, 17, 10),
              ),
            ),
          );

      emptyProductRepo.invalidateCache();
      final liveProducts = await emptyProductRepo.getAll();
      expect(liveProducts.single.isDemo, isFalse);
      expect(resolvedProductOrigin?.type, DataOriginType.live);
      expect(prefs.getString(AppStorageKeys.catalogProductsFetchAt), isNotNull);

      final diseaseRepo = FirestoreDiseaseRepository(
        firestore: firestore,
        assetLoader: assetLoader,
        preferences: prefs,
      );
      final liveDiseases = await diseaseRepo.getByCrop('wheat');
      expect(liveDiseases.single.id, 'wheat_leaf_rust');

      final treatmentRepo = FirestoreTreatmentRepository(
        firestore: firestore,
        bundledFallback: LocalTreatmentRepository(
          loader: assetLoader,
          latencyOverride: Duration.zero,
        ),
        preferences: prefs,
      );
      final tr = await treatmentRepo.getForDisease('wheat_leaf_rust');
      expect(tr.verified, isTrue);
      expect(tr.verifiedBy, 'Dr. Ahmad');

      // Offline server failure with existing cache resolves DataOriginType.cached
      DataOrigin? cachedOrigin;
      final offlineLoader = FirestoreCatalogLoader<Product>(
        firestore: _OfflineCatalogFirestore(firestore),
        collectionPath: FirestorePaths.catalogProductsCollection,
        fromFirestore: (data, id) =>
            ProductFirestoreMapper.fromFirestore(data, documentId: id),
        loadBundledFallback: () async => const [],
        preferences: prefs,
        cacheTimestampKey: AppStorageKeys.catalogProductsFetchAt,
        onOriginResolved: (o) => cachedOrigin = o,
      );
      final cachedProducts = await offlineLoader.loadAll();
      expect(cachedProducts.single.id, 'prod_1');
      expect(cachedOrigin?.type, DataOriginType.cached);
      expect(cachedOrigin?.updatedAt, isNotNull);
    });
  });

  group('FirestoreMandiRepository queries, gaps, staleness & honesty', () {
    test('throws DataUnavailable(noPriceRecorded) when Firestore has no records', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FirestoreMandiRepository(
        firestore: firestore,
        loader: _DiskAssetJsonLoader(seedAssets),
        now: () => DateTime.utc(2026, 12, 18, 6),
      );

      await expectLater(
        repo.getCurrentPrice('wheat', 'multan'),
        throwsA(
          isA<DataUnavailable>().having(
            (e) => e.isNoPriceRecorded,
            'isNoPriceRecorded',
            isTrue,
          ),
        ),
      );
    });

    test('computes gap-tolerant changePct, enforces 3-day Karachi staleness boundary, includesDemo and missing nearby comparisons', () async {
      final firestore = FakeFirebaseFirestore();
      // Day boundaries relative to 2026-12-18 19:05 UTC == 2026-12-19 00:05 PKT (Asia/Karachi Dec 19!)
      final anchorUtcDec19Pkt = DateTime.utc(2026, 12, 18, 19, 5);

      // Multan: Dec 12 (demo), Dec 14 (admin), Dec 16 (admin, ageDays = 3 vs Dec 19 -> NOT stale!)
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-12',
        pricePkr: 3500,
        source: MandiPriceSource.demoGenerator,
      );
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-14',
        pricePkr: 3600,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Admin entry',
      );
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-16',
        pricePkr: 3960,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Admin entry',
      );

      // Sahiwal: Dec 14 -> ageDays = 5 vs Dec 19 -> STALE!
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'sahiwal',
        date: '2026-12-14',
        pricePkr: 4100,
      );

      final demoController = FakeDemoEventController();
      DataOrigin? mandiOrigin;
      final repo = FirestoreMandiRepository(
        firestore: firestore,
        loader: _DiskAssetJsonLoader(seedAssets),
        readDemoEvents: () => demoController.current,
        onOriginResolved: (o) => mandiOrigin = o,
        now: () => anchorUtcDec19Pkt,
      );

      final current = await repo.getCurrentPrice('wheat', 'multan');
      expect(current.pricePerMaund, 3960);
      expect(current.isStale, isFalse); // 3 days old on Dec 19 PKT -> fresh
      expect(current.isDemo, isFalse);
      expect(current.source, MandiPriceSource.adminManual);
      expect(current.changePct, closeTo(10.0, 0.01)); // 3600 -> 3960 across 2-day gap
      expect(mandiOrigin?.type, DataOriginType.live);

      // 7d history on Dec 19 includes Dec 12..Dec 16 -> has demo point => includesDemo == true
      final hist14 = await repo.getHistory('wheat', 'multan', days: 14);
      expect(hist14.includesDemo, isTrue);
      expect(hist14.points.length, 3);

      // Stale nearby market Sahiwal (Dec 14 on Dec 19 = 5d old > 3d)
      final sahiwal = await repo.getCurrentPrice('wheat', 'sahiwal');
      expect(sahiwal.isStale, isTrue);

      // Nearest comparisons keep own city first and omit prices for stale/missing nearby markets
      final comparisons = await repo.getNearestMarketComparisons(
        'wheat',
        'multan',
        limit: 4,
      );
      expect(comparisons.first.market.cityId, 'multan');
      expect(comparisons.first.distanceKm, 0);
      expect(comparisons.first.rate?.pricePerMaund, 3960);
      final sahiwalComp = comparisons.firstWhere(
        (c) => c.market.cityId == 'sahiwal',
      );
      expect(sahiwalComp.rate, isNull); // stale excluded from comparison rate

      // Simulate hit overlays latest real price without modifying stored doc
      demoController.setSpike('wheat', 'multan', 4000);
      final spiked = await repo.getCurrentPrice('wheat', 'multan');
      expect(spiked.isSimulatedSpike, isTrue);
      expect(spiked.pricePerMaund, 4080);

      // Exactly 4 days old (Dec 15 on Dec 19) -> isStale == true
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'lahore',
        date: '2026-12-15',
        pricePkr: 3800,
      );
      final lahore4d = await repo.getCurrentPrice('wheat', 'lahore');
      expect(lahore4d.isStale, isTrue);
    });

    test('builds ascending no-index query, reverses newest-first, enforces 35-day window boundary, handles gaps, staleness, and demo_generator rows', () async {
      final backingFirestore = FakeFirebaseFirestore();
      final guardedFirestore = _NoIndexGuardFirestore(backingFirestore);
      final anchorDec19Pkt = DateTime.utc(2026, 12, 19, 8);

      // Build query helper sanity check directly.
      final builtQuery = buildMandiPriceRangeQuery(
        guardedFirestore,
        cropId: 'wheat',
        cityId: 'multan',
        lowerBoundDate: '2026-11-14',
        upperBoundDate: '2026-12-19',
      );
      assertNoDescendingDocumentIdOrderBy(<Query<Map<String, dynamic>>>[
        builtQuery,
      ]);

      // 36 days before Dec 19 -> outside [Dec 19 - 35d, Dec 19] lower bound.
      await _putMandiPrice(
        backingFirestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-11-13',
        pricePkr: 3100,
      );
      // Exactly 35 days before Dec 19 -> included on boundary.
      await _putMandiPrice(
        backingFirestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-11-14',
        pricePkr: 3200,
      );
      // Middle gap (Dec 15-16 omitted) between Dec 14 and Dec 19, seeded out of order.
      await _putMandiPrice(
        backingFirestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-19',
        pricePkr: 3960,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Admin entry',
      );
      await _putMandiPrice(
        backingFirestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-14',
        pricePkr: 3600,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Admin entry',
      );
      // Future row past upperBoundDate -> must be excluded.
      await _putMandiPrice(
        backingFirestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-20',
        pricePkr: 4500,
      );

      // Rice in Karachi with only demo_generator entries (isDemo remains true).
      await _putMandiPrice(
        backingFirestore,
        cropId: 'rice',
        cityId: 'karachi',
        date: '2026-12-17',
        pricePkr: 5200,
        source: MandiPriceSource.demoGenerator,
      );

      // Cotton in Lahore 10 days old (inside 35d window, > 3d staleness -> stale).
      await _putMandiPrice(
        backingFirestore,
        cropId: 'cotton',
        cityId: 'lahore',
        date: '2026-12-09',
        pricePkr: 7100,
      );

      final repo = FirestoreMandiRepository(
        firestore: guardedFirestore,
        loader: _DiskAssetJsonLoader(seedAssets),
        now: () => anchorDec19Pkt,
      );

      final newestFirst = await repo.queryEntriesNewestFirst(
        'wheat',
        'multan',
        upperBoundDate: '2026-12-19',
      );
      expect(
        newestFirst.map((e) => e.date).toList(),
        <String>['2026-12-19', '2026-12-14', '2026-11-14'],
      );
      assertNoDescendingDocumentIdOrderBy(guardedFirestore.executedQueries);

      final currentWheat = await repo.getCurrentPrice('wheat', 'multan');
      expect(currentWheat.pricePerMaund, 3960);
      expect(currentWheat.changePct, closeTo(10.0, 0.01)); // gap Dec 14->19
      expect(currentWheat.isStale, isFalse);
      expect(currentWheat.isDemo, isFalse);
      expect(currentWheat.source, MandiPriceSource.adminManual);

      final demoOnlyRate = await repo.getCurrentPrice('rice', 'karachi');
      expect(demoOnlyRate.isDemo, isTrue);
      expect(demoOnlyRate.source, MandiPriceSource.demoGenerator);
      expect(demoOnlyRate.isStale, isFalse);

      final demoHistory = await repo.getHistory('rice', 'karachi', days: 7);
      expect(demoHistory.isDemo, isTrue);
      expect(demoHistory.includesDemo, isTrue);

      final staleCotton = await repo.getCurrentPrice('cotton', 'lahore');
      expect(staleCotton.isStale, isTrue);
      expect(staleCotton.pricePerMaund, 7100);

      // Admin service queries must also avoid descending documentId orderBy.
      final adminService = FirestoreAdminService(
        firestore: guardedFirestore,
        assetLoader: _DiskAssetJsonLoader(seedAssets),
        now: () => anchorDec19Pkt,
      );
      final latestMultan = await adminService.fetchLatestPricesForCity('multan');
      expect(latestMultan['wheat']?.pricePerMaund, 3960);
      expect(latestMultan['wheat']?.changePct, closeTo(10.0, 0.01));

      await adminService.backfillDemoHistory(
        cityId: 'multan',
        cropId: 'wheat',
        days: 7,
      );
      assertNoDescendingDocumentIdOrderBy(guardedFirestore.executedQueries);
    });
  });

  group('SellAdvisor gap-offset regression, 5-in-14d, staleness & PriceAlertEvaluator', () {
    test('PriceTrend uses calendar day offsets across uneven gaps', () {
      final base = DateTime.utc(2026, 12, 1);
      // Price rises +100 every 2 calendar days -> slope ~50 PKR/day
      final points = <MandiHistoryPoint>[
        MandiHistoryPoint(date: base, pricePerMaund: 3000, isDemo: false),
        MandiHistoryPoint(
          date: base.add(const Duration(days: 2)),
          pricePerMaund: 3100,
          isDemo: false,
        ),
        MandiHistoryPoint(
          date: base.add(const Duration(days: 6)),
          pricePerMaund: 3300,
          isDemo: false,
        ),
        MandiHistoryPoint(
          date: base.add(const Duration(days: 10)),
          pricePerMaund: 3500,
          isDemo: false,
        ),
        MandiHistoryPoint(
          date: base.add(const Duration(days: 14)),
          pricePerMaund: 3700,
          isDemo: false,
        ),
      ];

      final trend = PriceTrend.compute(
        points,
        asOf: base.add(const Duration(days: 14)),
      );
      // Avg ~ 3320, slope ~ 50/day => ~ 1.50%/day rising
      expect(trend.direction, TrendDirection.rising);
      expect(trend.slopePctPerDay, closeTo(1.5, 0.1));
    });

    test('SellAdvisor requires >= 5 points in 14d and returns noConclusion on stale data', () {
      final today = DateTime.utc(2026, 12, 18);
      final fourPoints = [
        for (final offset in [10, 6, 3, 0])
          MandiHistoryPoint(
            date: today.subtract(Duration(days: offset)),
            pricePerMaund: 3700,
            isDemo: false,
          ),
      ];

      final insufficient = SellAdvisor.evaluate(
        currentPrice: 3900,
        targetPrice: 3800,
        history: fourPoints,
        asOf: today,
      );
      expect(insufficient.type, SellDecisionType.noConclusion);
      expect(insufficient.reasons, contains(SellReason.insufficientData));

      final fivePoints = [
        MandiHistoryPoint(
          date: today.subtract(const Duration(days: 12)),
          pricePerMaund: 3650,
          isDemo: false,
        ),
        ...fourPoints,
      ];

      final valid = SellAdvisor.evaluate(
        currentPrice: 3900,
        targetPrice: 3800,
        history: fivePoints,
        asOf: today,
        isStale: false,
      );
      expect(valid.type, SellDecisionType.sellNow);

      final staleDecision = SellAdvisor.evaluate(
        currentPrice: 3900,
        targetPrice: 3800,
        history: fivePoints,
        asOf: today,
        isStale: true,
      );
      expect(staleDecision.type, SellDecisionType.noConclusion);
      expect(staleDecision.reasons, contains(SellReason.staleData));
      expect(SellRules.staleAfterDays, 3);
    });

    test('PriceAlertEvaluator skips stale and missing prices, triggers on fresh price', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      final fixedNow = DateTime.utc(2026, 12, 18, 6);

      // Multan wheat is 5 days old (stale!) even though price >= target
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-13',
        pricePkr: 4200,
      );
      // Lahore wheat has a fresh price today >= target
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'lahore',
        date: '2026-12-18',
        pricePkr: 4100,
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue('farmer-1'),
          assetJsonLoaderProvider.overrideWithValue(
            _DiskAssetJsonLoader(seedAssets),
          ),
          mandiRepositoryProvider.overrideWithValue(
            FirestoreMandiRepository(
              firestore: firestore,
              loader: _DiskAssetJsonLoader(seedAssets),
              now: () => fixedNow,
            ),
          ),
          weatherRepositoryProvider.overrideWithValue(_DummyWeatherRepo()),
        ],
      );
      addTearDown(container.dispose);

      final alertsNotifier = container.read(priceAlertsProvider.notifier);
      await alertsNotifier.createAlert(
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 3900,
        currentPrice: 3800,
      );
      await alertsNotifier.createAlert(
        cropId: 'wheat',
        cityId: 'rice_missing',
        targetPrice: 3500,
        currentPrice: 3600,
      );
      await alertsNotifier.createAlert(
        cropId: 'wheat',
        cityId: 'lahore',
        targetPrice: 4000,
        currentPrice: 3800,
      );

      final triggered =
          await container.read(priceAlertEvaluatorProvider).evaluateAll(
                fixedNow,
              );
      expect(triggered.map((a) => a.cityId).toList(), ['lahore']);
      final currentAlerts = container.read(priceAlertsProvider);
      expect(
        currentAlerts.firstWhere((a) => a.cityId == 'multan').status,
        PriceAlertStatus.active,
      );
      expect(
        currentAlerts.firstWhere((a) => a.cityId == 'lahore').status,
        PriceAlertStatus.triggered,
      );
    });
  });

  group('FirestoreAdminService workflows', () {
    test('checks admin membership, saves daily prices, backfills without overwriting, seeds catalog idempotently, and toggles treatment verification', () async {
      final firestore = FakeFirebaseFirestore();
      final fixedNow = DateTime.utc(2026, 12, 18, 6);
      final service = FirestoreAdminService(
        firestore: firestore,
        assetLoader: _DiskAssetJsonLoader(seedAssets),
        now: () => fixedNow,
      );

      expect(await service.checkIsAdmin('user-a'), isFalse);
      await firestore
          .doc(FirestorePaths.adminDoc('admin-a'))
          .set({'role': 'admin'});
      expect(await service.checkIsAdmin('admin-a'), isTrue);

      // Save daily prices on 2026-12-17 first (simulating existing real entry)
      final yesterday = DateTime.utc(2026, 12, 17);
      await service.saveDailyMandiPrices(
        date: yesterday,
        cityId: 'multan',
        entries: const [
          AdminMandiEntryInput(cropId: 'wheat', pricePerMaund: 3999),
        ],
        sourceNote: 'Official Multan mandi sheet',
      );

      // Backfill 30 days ending yesterday for wheat/multan -> skips 2026-12-17 and preserves 3999!
      final backfill = await service.backfillDemoHistory(
        cityId: 'multan',
        cropId: 'wheat',
        days: 30,
      );
      expect(backfill.written, 29);
      expect(backfill.skipped, 1);

      final preservedDoc = await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', '2026-12-17'))
          .get();
      final preservedEntry = MandiPriceFirestoreMapper.fromFirestore(
        preservedDoc.data(),
        documentId: preservedDoc.id,
      );
      expect(preservedEntry?.pricePerMaund, 3999);
      expect(preservedEntry?.source, MandiPriceSource.adminManual);
      expect(preservedEntry?.isDemo, isFalse);

      // Seed catalogue idempotently vs overwrite
      final firstSeed = await service.seedCatalogFromBundle();
      expect(firstSeed.created, greaterThan(0));
      expect(firstSeed.skipped, 0);
      expect(firstSeed.failed, 0);

      final secondSeed = await service.seedCatalogFromBundle(
        overwriteExisting: false,
      );
      expect(secondSeed.created, 0);
      expect(secondSeed.skipped, firstSeed.created);

      final overwriteSeed = await service.seedCatalogFromBundle(
        overwriteExisting: true,
      );
      expect(overwriteSeed.overwritten, firstSeed.created);

      // Verify + Unverify treatment
      await service.verifyTreatment(
        diseaseId: 'wheat_leaf_rust',
        verifiedBy: 'Dr. Saima',
      );
      final verifiedSnap = await firestore
          .doc(FirestorePaths.catalogTreatmentDoc('wheat_leaf_rust'))
          .get();
      final verifiedTr = TreatmentFirestoreMapper.fromFirestore(
        verifiedSnap.data(),
        documentId: verifiedSnap.id,
      );
      expect(verifiedTr?.verified, isTrue);
      expect(verifiedTr?.verifiedBy, 'Dr. Saima');
      expect(verifiedTr?.isDemo, isFalse);

      await service.unverifyTreatment(diseaseId: 'wheat_leaf_rust');
      final unverifiedSnap = await firestore
          .doc(FirestorePaths.catalogTreatmentDoc('wheat_leaf_rust'))
          .get();
      final unverifiedTr = TreatmentFirestoreMapper.fromFirestore(
        unverifiedSnap.data(),
        documentId: unverifiedSnap.id,
      );
      expect(unverifiedTr?.verified, isFalse);
      expect(unverifiedTr?.verifiedBy, isNull);
      expect(unverifiedTr?.isDemo, isTrue);
    });
  });

  group('Agent tools and NumberGuard with L1b Firestore honesty', () {
    test('agent tools expose live/verified/stale flags and NumberGuard grounds against them', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      final fixedNow = DateTime.utc(2026, 12, 18, 6);

      // Seed 1 live product, 1 verified treatment, and a stale mandi price
      await firestore
          .doc(FirestorePaths.catalogProductDoc('prod_1'))
          .set(ProductFirestoreMapper.toFirestore(_sampleProduct(isDemo: false)));
      await firestore
          .doc(FirestorePaths.catalogDiseaseDoc('wheat_leaf_rust'))
          .set(DiseaseFirestoreMapper.toFirestore(_sampleDisease()));
      await firestore
          .doc(FirestorePaths.catalogTreatmentDoc('wheat_leaf_rust'))
          .set(
            TreatmentFirestoreMapper.toFirestore(
              _sampleTreatment(
                verified: true,
                verifiedBy: 'Dr. Ahmad',
                verifiedAt: DateTime.utc(2026, 12, 17, 9),
              ),
            ),
          );
      await _putMandiPrice(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-10',
        pricePkr: 3820,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Admin entry',
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue('farmer-1'),
          assetJsonLoaderProvider.overrideWithValue(
            _DiskAssetJsonLoader(seedAssets),
          ),
          dataLatencyOverrideProvider.overrideWithValue(Duration.zero),
          weatherRepositoryProvider.overrideWithValue(_DummyWeatherRepo()),
          mandiRepositoryProvider.overrideWith(
            (ref) => FirestoreMandiRepository(
              firestore: firestore,
              loader: _DiskAssetJsonLoader(seedAssets),
              preferences: prefs,
              readDemoEvents: () => ref.read(demoEventControllerProvider),
              onOriginResolved: ref.read(mandiOriginProvider.notifier).setOrigin,
              now: () => fixedNow,
            ),
          ),
          schedulerNowProvider.overrideWithValue(() => fixedNow),
          agentNowProvider.overrideWithValue(() => fixedNow),
        ],
      );
      addTearDown(container.dispose);

      await container.read(farmProfileProvider.notifier).saveProfile(
            FarmProfile(
              fullName: 'Bilal Ahmad',
              cityId: 'multan',
              landAcres: 3.0,
              crops: const ['wheat'],
              createdAt: fixedNow,
            ),
          );

      final registry = container.read(agentToolRegistryProvider);
      final ctx = ToolExecutionContext(localeCode: 'en', now: () => fixedNow);

      final treatmentResult = await registry.execute(
        'get_treatment',
        {'diseaseId': 'wheat_leaf_rust'},
        ctx,
      );
      expect(treatmentResult.ok, isTrue);
      expect(treatmentResult.data['verified'], isTrue);
      expect(treatmentResult.data['verifiedBy'], 'Dr. Ahmad');
      expect(treatmentResult.data['isDemo'], isFalse);

      final productsResult = await registry.execute('list_products', {}, ctx);
      expect(productsResult.ok, isTrue);
      expect(productsResult.data['catalogOrigin'], 'live');
      final productsList = productsResult.data['products'] as List<dynamic>;
      expect((productsList.first as Map)['isDemo'], isFalse);

      final mandiResult = await registry.execute(
        'get_mandi_price',
        {'cropId': 'wheat', 'cityId': 'multan'},
        ctx,
      );
      expect(mandiResult.ok, isTrue);
      expect(mandiResult.data['isStale'], isTrue);
      expect(mandiResult.data['source'], 'admin_manual');
      expect(mandiResult.data['isDemo'], isFalse);

      final adviceResult = await registry.execute(
        'get_sell_advice',
        {'cropId': 'wheat', 'cityId': 'multan', 'targetPrice': 3800},
        ctx,
      );
      expect(adviceResult.ok, isTrue);
      expect(adviceResult.data['decision'], 'noConclusion');
      expect(adviceResult.data['reasonCodes'], contains('staleData'));

      // Missing crop+city returns noPriceRecorded error code cleanly
      final missingResult = await registry.execute(
        'get_mandi_price',
        {'cropId': 'cotton', 'cityId': 'lahore'},
        ctx,
      );
      expect(missingResult.ok, isFalse);
      expect(missingResult.errorCode, DataUnavailable.noPriceRecordedReason);

      final grounded = NumberGuard.check(
        responseText: 'Last recorded rate Rs. 3,820 on 2026-12-10 is stale.',
        toolOutputs: [mandiResult.data, adviceResult.data],
        userText: 'Should I sell wheat at Rs. 3,800?',
      );
      expect(grounded.isGrounded, isTrue);

      final ungrounded = NumberGuard.check(
        responseText: 'Sell today for Rs. 4,500 per maund.',
        toolOutputs: [mandiResult.data],
        userText: 'Should I sell wheat?',
      );
      expect(ungrounded.isGrounded, isFalse);
    });
  });
}

class FakeDemoEventController {
  DemoEventState current = const DemoEventState();

  void setSpike(String cropId, String cityId, int targetPrice) {
    current = DemoEventState(
      mandiSpikes: {
        DemoEventState.keyFor(cropId, cityId): MandiSpikeOverride(
          cropId: cropId,
          cityId: cityId,
          pricePerMaund: (targetPrice * 1.02).round(),
          triggeredAt: DateTime.utc(2026, 12, 18),
        ),
      },
    );
  }
}
