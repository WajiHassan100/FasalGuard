import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_sync_helper.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/data/not_signed_in.dart';
import 'package:fasalguard/features/cart/data/firestore_cart_repository.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/crop_doctor/data/firestore_scan_quota_store.dart';
import 'package:fasalguard/features/crop_doctor/data/firestore_scan_repository.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_rules.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_quota.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/mandi/data/firestore_price_alert_repository.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/orders/data/firestore_order_repository.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/profile/data/firestore_profile_repository.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/scheduler/data/firestore_spray_schedule_repository.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: subtype_of_sealed_class
class _HangingDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _HangingDocumentReference(this._inner, this._gate);

  final DocumentReference<Map<String, dynamic>> _inner;
  final Completer<void> _gate;

  @override
  String get id => _inner.id;

  @override
  String get path => _inner.path;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      _inner.get(options);

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) =>
      _gate.future;

  @override
  Future<void> update(Map<Object, Object?> data) => _gate.future;

  @override
  Future<void> delete() => _gate.future;
}

class _HangingWriteBatch extends Fake implements WriteBatch {
  _HangingWriteBatch(this._gate);

  final Completer<void> _gate;

  @override
  void set<T>(
    DocumentReference<T> document,
    T data, [
    SetOptions? options,
  ]) {}

  @override
  void update<T>(DocumentReference<T> document, T data) {}

  @override
  void delete(DocumentReference<Object?> document) {}

  @override
  Future<void> commit() => _gate.future;
}

class _HangingWriteFirestore extends FakeFirebaseFirestore {
  final Completer<void> writeGate = Completer<void>();

  @override
  DocumentReference<Map<String, dynamic>> doc(String path) =>
      _HangingDocumentReference(super.doc(path), writeGate);

  @override
  WriteBatch batch() => _HangingWriteBatch(writeGate);
}

// ignore: subtype_of_sealed_class
class _UnavailableCacheDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _UnavailableCacheDocumentReference(this._path);

  final String _path;

  @override
  String get path => _path;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unavailable',
      message: 'Failed to get document from cache.',
    );
  }
}

class _UnavailableCacheFirestore extends FakeFirebaseFirestore {
  @override
  DocumentReference<Map<String, dynamic>> doc(String path) =>
      _UnavailableCacheDocumentReference(path);
}

void main() {
  const testUid = 'anon_farmer_001';
  final baseTime = DateTime.utc(2026, 5, 1, 9, 0);

  group('NotSignedIn error guard', () {
    test('all Firestore repositories throw NotSignedIn when uid is null', () async {
      final firestore = FakeFirebaseFirestore();
      String? nullUid() => null;

      final profileRepo = FirestoreProfileRepository(
        firestore: firestore,
        readUid: nullUid,
      );
      final schedulerRepo = FirestoreSprayScheduleRepository(
        firestore: firestore,
        readUid: nullUid,
      );
      final alertRepo = FirestorePriceAlertRepository(
        firestore: firestore,
        readUid: nullUid,
      );
      final cartRepo = FirestoreCartRepository(
        firestore: firestore,
        readUid: nullUid,
      );
      final orderRepo = FirestoreOrderRepository(
        firestore: firestore,
        readUid: nullUid,
      );
      final scanRepo = FirestoreScanRepository(
        firestore: firestore,
        readUid: nullUid,
      );
      final quotaStore = FirestoreScanQuotaStore(
        firestore: firestore,
        readUid: nullUid,
      );

      await expectLater(
        () => profileRepo.saveProfile(
          FarmProfile(
            fullName: 'Usman',
            cityId: 'multan',
            landAcres: 2,
            crops: const ['wheat'],
            createdAt: baseTime,
          ),
        ),
        throwsA(isA<NotSignedIn>()),
      );
      await expectLater(schedulerRepo.getTasks, throwsA(isA<NotSignedIn>()));
      await expectLater(alertRepo.getAll, throwsA(isA<NotSignedIn>()));
      await expectLater(
        () => cartRepo.saveItems(const []),
        throwsA(isA<NotSignedIn>()),
      );
      await expectLater(orderRepo.clearAll, throwsA(isA<NotSignedIn>()));
      await expectLater(scanRepo.getAll, throwsA(isA<NotSignedIn>()));
      await expectLater(
        () => quotaStore.incrementUsed(
          plan: SubscriptionPlan.free,
          now: baseTime,
        ),
        throwsA(isA<NotSignedIn>()),
      );
    });
  });

  group('Optimistic non-blocking writes when offline', () {
    test('mutations return immediately and preserve optimistic reads while writes hang', () async {
      final firestore = _HangingWriteFirestore();
      final baselineWrites = FirestoreSyncHelper.pendingLocalWrites.value;

      addTearDown(() async {
        if (!firestore.writeGate.isCompleted) {
          firestore.writeGate.complete();
        }
        await Future<void>.delayed(Duration.zero);
      });

      final profileRepo = FirestoreProfileRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      final profile = FarmProfile(
        fullName: 'Zafar Iqbal',
        cityId: 'sahiwal',
        landAcres: 6.5,
        crops: const ['cotton'],
        createdAt: baseTime,
      );
      await profileRepo.saveProfile(profile);
      expect(profileRepo.loadProfile()?.fullName, 'Zafar Iqbal');
      expect(
        FirestoreSyncHelper.pendingLocalWrites.value,
        greaterThan(baselineWrites),
      );

      final schedulerRepo = FirestoreSprayScheduleRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      final task = SprayTask(
        id: 't_offline',
        cropId: 'cotton',
        acres: 6.5,
        scheduledDate: baseTime.add(const Duration(days: 1)),
        window: SprayWindowSlot.evening,
        status: SprayTaskStatus.scheduled,
        originalDate: baseTime.add(const Duration(days: 1)),
        createdBy: SprayTaskSource.user,
        createdAt: baseTime,
      );
      await schedulerRepo.saveTasks([task]);
      expect((await schedulerRepo.getTasks()).single.id, 't_offline');

      final alertRepo = FirestorePriceAlertRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      final alert = PriceAlert(
        id: 'a_offline',
        cropId: 'cotton',
        cityId: 'multan',
        targetPrice: 8200,
        createdAt: baseTime,
        status: PriceAlertStatus.active,
      );
      await alertRepo.saveAll([alert]);
      expect((await alertRepo.getAll()).single.id, 'a_offline');

      final cartRepo = FirestoreCartRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      await cartRepo.saveItems([
        CartItem(productId: 'p1', quantity: 3, addedAt: baseTime),
      ]);
      expect((await cartRepo.hydrate()).single.quantity, 3);

      final quotaStore = FirestoreScanQuotaStore(
        firestore: firestore,
        readUid: () => testUid,
      );
      final nextQuota = await quotaStore.incrementUsed(
        plan: SubscriptionPlan.free,
        now: baseTime,
      );
      expect(nextQuota.usedThisMonth, 1);
      expect(
        quotaStore.readStatus(plan: SubscriptionPlan.free, now: baseTime).usedThisMonth,
        1,
      );

      firestore.writeGate.complete();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(FirestoreSyncHelper.pendingLocalWrites.value, baselineWrites);
    });
  });

  group('Firestore repositories CRUD, caps and parity', () {
    test('FirestoreProfileRepository preserves admin plan on save and clear', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.doc(FirestorePaths.userDoc(testUid)).set(<String, dynamic>{
        'plan': 'pro',
        'schemaVersion': FirestorePaths.schemaVersion,
      });

      final repo = FirestoreProfileRepository(
        firestore: firestore,
        readUid: () => testUid,
        now: () => baseTime,
      );
      final initial = await repo.hydrate();
      expect(initial?.plan, SubscriptionPlan.pro);
      expect(initial?.profile, isNull);

      final profile = FarmProfile(
        fullName: 'Aslam Khan',
        cityId: 'faisalabad',
        landAcres: 3.5,
        crops: const ['wheat'],
        createdAt: baseTime,
      );
      await repo.saveProfile(profile);
      await Future<void>.delayed(Duration.zero);

      final freshRepo = FirestoreProfileRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      final hydrated = await freshRepo.hydrate();
      expect(hydrated?.plan, SubscriptionPlan.pro);
      expect(hydrated?.profile?.fullName, 'Aslam Khan');

      await freshRepo.clearProfile();
      await Future<void>.delayed(Duration.zero);

      final afterClearSnap =
          await firestore.doc(FirestorePaths.userDoc(testUid)).get();
      expect(afterClearSnap.data()?['plan'], 'pro');
      expect(afterClearSnap.data()?.containsKey('profile'), isFalse);
    });

    test('FirestoreSprayScheduleRepository sorts tasks and caps events at 20', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FirestoreSprayScheduleRepository(
        firestore: firestore,
        readUid: () => testUid,
      );

      final tLater = SprayTask(
        id: 't_late',
        cropId: 'wheat',
        acres: 2,
        scheduledDate: baseTime.add(const Duration(days: 3)),
        window: SprayWindowSlot.morning,
        status: SprayTaskStatus.scheduled,
        originalDate: baseTime.add(const Duration(days: 3)),
        createdBy: SprayTaskSource.user,
        createdAt: baseTime,
      );
      final tEarlierEvening = SprayTask(
        id: 't_early_eve',
        cropId: 'wheat',
        acres: 2,
        scheduledDate: baseTime.add(const Duration(days: 1)),
        window: SprayWindowSlot.evening,
        status: SprayTaskStatus.scheduled,
        originalDate: baseTime.add(const Duration(days: 1)),
        createdBy: SprayTaskSource.agent,
        createdAt: baseTime,
      );
      final tEarlierMorning = SprayTask(
        id: 't_early_morn',
        cropId: 'wheat',
        acres: 2,
        scheduledDate: baseTime.add(const Duration(days: 1)),
        window: SprayWindowSlot.morning,
        status: SprayTaskStatus.scheduled,
        originalDate: baseTime.add(const Duration(days: 1)),
        createdBy: SprayTaskSource.agent,
        createdAt: baseTime,
      );

      await repo.saveTasks([tLater, tEarlierEvening, tEarlierMorning]);
      await Future<void>.delayed(Duration.zero);

      final freshRepo = FirestoreSprayScheduleRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      final loaded = await freshRepo.getTasks();
      expect(
        loaded.map((e) => e.id).toList(),
        ['t_early_morn', 't_early_eve', 't_late'],
      );

      await freshRepo.saveTasks([tEarlierMorning]);
      await Future<void>.delayed(Duration.zero);
      final cloudTasks =
          await firestore.collection(FirestorePaths.sprayTasks(testUid)).get();
      expect(cloudTasks.docs.map((d) => d.id).toList(), ['t_early_morn']);

      final events = List<RescheduleEvent>.generate(
        25,
        (i) => RescheduleEvent(
          taskId: 't_early_morn',
          cropId: 'wheat',
          oldDate: baseTime,
          newDate: baseTime.add(const Duration(days: 1)),
          reason: RescheduleReason.rain,
          at: baseTime.add(Duration(minutes: i)),
        ),
      );
      await freshRepo.saveRescheduleEvents(events);
      await Future<void>.delayed(Duration.zero);

      final eventDocs = await firestore
          .collection(FirestorePaths.rescheduleEvents(testUid))
          .get();
      expect(eventDocs.docs.length, RescheduleEvent.maxLogEntries);
    });

    test('FirestorePriceAlertRepository, CartRepository & OrderRepository sync CRUD', () async {
      final firestore = FakeFirebaseFirestore();
      final alertRepo = FirestorePriceAlertRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      await alertRepo.saveAll([
        PriceAlert(
          id: 'a1',
          cropId: 'wheat',
          cityId: 'lahore',
          targetPrice: 3600,
          createdAt: baseTime,
          status: PriceAlertStatus.active,
        ),
        PriceAlert(
          id: 'a2',
          cropId: 'rice',
          cityId: 'sargodha',
          targetPrice: 4100,
          createdAt: baseTime.add(const Duration(hours: 1)),
          status: PriceAlertStatus.triggered,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      final freshAlerts = await FirestorePriceAlertRepository(
        firestore: firestore,
        readUid: () => testUid,
      ).getAll();
      expect(freshAlerts.map((e) => e.id).toList(), ['a2', 'a1']);

      final cartRepo = FirestoreCartRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      await cartRepo.saveItems([
        CartItem(productId: 'p1', quantity: 2, addedAt: baseTime),
        CartItem(productId: 'p2', quantity: 1, addedAt: baseTime),
      ]);
      await Future<void>.delayed(Duration.zero);
      await cartRepo.saveItems([
        CartItem(productId: 'p2', quantity: 4, addedAt: baseTime),
      ]);
      await Future<void>.delayed(Duration.zero);

      final hydratedCart = await FirestoreCartRepository(
        firestore: firestore,
        readUid: () => testUid,
      ).hydrate();
      expect(hydratedCart.single.productId, 'p2');
      expect(hydratedCart.single.quantity, 4);

      final orderRepo = FirestoreOrderRepository(
        firestore: firestore,
        readUid: () => testUid,
      );
      final order = Order(
        id: 'FG-555111',
        placedAt: baseTime,
        items: const [
          OrderLineSnapshot(
            productId: 'p2',
            names: LocalizedText(
              en: 'BioBoost',
              ur: 'بائیوبوسٹ',
              urLatn: 'BioBoost',
            ),
            unitPricePkr: 900,
            quantity: 4,
            source: CartItemSource.user,
          ),
        ],
        subtotal: 3600,
        deliveryFee: 150,
        total: 3750,
        deliveryAddress: 'Chak 12, Tehsil Burewala',
        city: 'Multan',
        contactPhoneMasked: '+92 3** ***1234',
      );
      await orderRepo.saveOrder(order);
      await Future<void>.delayed(Duration.zero);

      await orderRepo.updateOrder(order.copyWith(manualAdvanceSteps: 2));
      await Future<void>.delayed(Duration.zero);

      final loadedOrders = await FirestoreOrderRepository(
        firestore: firestore,
        readUid: () => testUid,
      ).hydrate();
      expect(loadedOrders.single.manualAdvanceSteps, 2);

      await orderRepo.clearAll();
      await Future<void>.delayed(Duration.zero);
      final remainingOrders =
          await firestore.collection(FirestorePaths.orders(testUid)).get();
      expect(remainingOrders.docs, isEmpty);
    });

    test('FirestoreScanRepository keeps photos local, resolves missing photo safely, and evicts oldest past 30', () async {
      final tempDir = Directory.systemTemp.createTempSync('fg_scans_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final firestore = FakeFirebaseFirestore();
      final repo = FirestoreScanRepository(
        firestore: firestore,
        readUid: () => testUid,
        documentsDirectoryProvider: () async => tempDir,
      );

      final photoPath = await repo.savePhotoBytes(
        'scan_01',
        Uint8List.fromList([1, 2, 3, 4]),
        extension: 'jpg',
      );
      expect(File(photoPath).existsSync(), isTrue);

      await repo.upsert(
        ScanRecord(
          id: 'scan_01',
          cropId: 'wheat',
          outcome: DiagnosisOutcome.healthy,
          label: 'healthy',
          confidence: 0.92,
          severity: DiagnosisSeverity.low,
          createdAt: baseTime,
          photoPath: photoPath,
          planStatus: PlanStatus.notNeeded,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final docSnap =
          await firestore.doc(FirestorePaths.scanDoc(testUid, 'scan_01')).get();
      expect(docSnap.data()?.containsKey('photoPath'), isFalse);

      // Simulate reinstalling or moving device: photo deleted locally.
      File(photoPath).deleteSync();
      final freshRepo = FirestoreScanRepository(
        firestore: firestore,
        readUid: () => testUid,
        documentsDirectoryProvider: () async => tempDir,
      );
      final fromCloud = await freshRepo.getAll();
      expect(fromCloud.single.id, 'scan_01');
      expect(fromCloud.single.photoPath, '');

      // Add 31 total scans to verify cap = 30 evicts scan_01.
      for (var i = 2; i <= DiagnosisRules.maxStoredScans + 1; i++) {
        final id = 'scan_${i.toString().padLeft(2, '0')}';
        final p = await freshRepo.savePhotoBytes(id, Uint8List.fromList([i]));
        await freshRepo.upsert(
          ScanRecord(
            id: id,
            cropId: 'wheat',
            outcome: DiagnosisOutcome.healthy,
            label: 'healthy',
            confidence: 0.9,
            severity: DiagnosisSeverity.low,
            createdAt: baseTime.add(Duration(minutes: i)),
            photoPath: p,
            planStatus: PlanStatus.notNeeded,
          ),
        );
      }
      await Future<void>.delayed(Duration.zero);

      final capped = await FirestoreScanRepository(
        firestore: firestore,
        readUid: () => testUid,
        documentsDirectoryProvider: () async => tempDir,
      ).getAll();
      expect(capped.length, DiagnosisRules.maxStoredScans);
      expect(capped.any((e) => e.id == 'scan_01'), isFalse);
      expect(capped.first.id, 'scan_31');
    });

    test('FirestoreScanQuotaStore enforces 5 free scans, PKT rollover, no refund, and Pro unlimited', () async {
      final firestore = FakeFirebaseFirestore();
      final store = FirestoreScanQuotaStore(
        firestore: firestore,
        readUid: () => testUid,
      );
      // 2026-12-31 18:30 UTC == 2026-12-31 23:30 PKT (Asia/Karachi, UTC+5)
      final beforePktMidnight = DateTime.utc(2026, 12, 31, 18, 30);
      // 2026-12-31 19:05 UTC == 2027-01-01 00:05 PKT
      final afterPktMidnight = DateTime.utc(2026, 12, 31, 19, 5);

      for (var i = 1; i <= 5; i++) {
        final status = await store.incrementUsed(
          plan: SubscriptionPlan.free,
          now: beforePktMidnight,
        );
        expect(status.usedThisMonth, i);
        expect(status.monthKey, '2026-12');
      }
      await Future<void>.delayed(Duration.zero);

      // 6th free increment is blocked cleanly and does not write > 5.
      final cappedStatus = await store.incrementUsed(
        plan: SubscriptionPlan.free,
        now: beforePktMidnight,
      );
      expect(cappedStatus.usedThisMonth, 5);
      expect(cappedStatus.canScan, isFalse);

      final quotaDoc =
          await firestore.doc(FirestorePaths.scanQuotaDoc(testUid)).get();
      expect(quotaDoc.data()?['used'], 5);
      expect(quotaDoc.data()?['month'], '2026-12');

      // Deleting a scan never refunds quota.
      final tempDir = Directory.systemTemp.createTempSync('fg_quota_no_refund_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final scanRepo = FirestoreScanRepository(
        firestore: firestore,
        readUid: () => testUid,
        documentsDirectoryProvider: () async => tempDir,
      );
      await scanRepo.upsert(
        ScanRecord(
          id: 's_no_refund',
          cropId: 'wheat',
          outcome: DiagnosisOutcome.healthy,
          label: 'healthy',
          confidence: 0.9,
          severity: DiagnosisSeverity.low,
          createdAt: beforePktMidnight,
          photoPath: '',
          planStatus: PlanStatus.notNeeded,
        ),
      );
      await scanRepo.delete('s_no_refund');
      expect(
        store
            .readStatus(plan: SubscriptionPlan.free, now: beforePktMidnight)
            .usedThisMonth,
        5,
      );

      // PKT month rollover resets counter to 1 in the new month.
      final rolled = await store.incrementUsed(
        plan: SubscriptionPlan.free,
        now: afterPktMidnight,
      );
      expect(rolled.monthKey, '2027-01');
      expect(rolled.usedThisMonth, 1);
      expect(rolled.canScan, isTrue);

      // Pro plan can exceed 5 scans smoothly.
      for (var i = 0; i < 6; i++) {
        await store.incrementUsed(
          plan: SubscriptionPlan.pro,
          now: afterPktMidnight,
        );
      }
      final proStatus = store.readStatus(
        plan: SubscriptionPlan.pro,
        now: afterPktMidnight,
      );
      expect(proStatus.usedThisMonth, 7);
      expect(proStatus.isUnlimited, isTrue);
      expect(proStatus.canScan, isTrue);
    });

    test('FirestoreScanQuotaStore Demo Pro skips Firestore writes above 5 and restores Free cap when turned off', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      final store = FirestoreScanQuotaStore(
        firestore: firestore,
        readUid: () => testUid,
        preferences: prefs,
      );
      final now = DateTime.utc(2026, 12, 19, 10);

      // Start on Free for 2 scans -> cloud has 2.
      for (var i = 0; i < 2; i++) {
        await store.incrementUsed(
          plan: SubscriptionPlan.free,
          cloudPlan: SubscriptionPlan.free,
          now: now,
        );
      }
      await Future<void>.delayed(Duration.zero);
      var quotaSnap =
          await firestore.doc(FirestorePaths.scanQuotaDoc(testUid)).get();
      expect(quotaSnap.data()?['used'], 2);

      // Turn Demo Pro ON and run 5 more scans (scans 3..7).
      ScanQuotaStatus? status;
      for (var i = 3; i <= 7; i++) {
        status = await store.incrementUsed(
          plan: SubscriptionPlan.pro,
          cloudPlan: SubscriptionPlan.free,
          now: now,
        );
        expect(status.usedThisMonth, i);
        expect(status.isUnlimited, isTrue);
        expect(status.canScan, isTrue);
      }
      await Future<void>.delayed(Duration.zero);

      // Cloud document NEVER exceeded 5 (respecting firestore.rules free cap).
      quotaSnap =
          await firestore.doc(FirestorePaths.scanQuotaDoc(testUid)).get();
      expect(quotaSnap.data()?['used'], 5);

      // Switching Demo Pro OFF drops back to the true Free status (5/5, blocked).
      final afterOff = store.readStatus(
        plan: SubscriptionPlan.free,
        cloudPlan: SubscriptionPlan.free,
        now: now,
      );
      expect(afterOff.usedThisMonth, 5);
      expect(afterOff.isUnlimited, isFalse);
      expect(afterOff.remaining, 0);
      expect(afterOff.canScan, isFalse);

      // Recreating store (simulating restart) retains local Demo Pro display count 7.
      final storeRestarted = FirestoreScanQuotaStore(
        firestore: firestore,
        readUid: () => testUid,
        preferences: prefs,
      );
      final hydratedDemoPro = await storeRestarted.hydrate(
        plan: SubscriptionPlan.pro,
        cloudPlan: SubscriptionPlan.free,
        now: now,
      );
      expect(hydratedDemoPro.usedThisMonth, 7);
      expect(hydratedDemoPro.canScan, isTrue);
    });

    test('getDocCacheSafe handles cold offline cache misses without throwing unavailable', () async {
      final offlineFirestore = _UnavailableCacheFirestore();
      final profileRepo = FirestoreProfileRepository(
        firestore: offlineFirestore,
        readUid: () => testUid,
      );
      final quotaStore = FirestoreScanQuotaStore(
        firestore: offlineFirestore,
        readUid: () => testUid,
      );
      final scanRepo = FirestoreScanRepository(
        firestore: offlineFirestore,
        readUid: () => testUid,
      );

      expect(await profileRepo.hydrate(), isNull);
      expect(
        (await quotaStore.hydrate(plan: SubscriptionPlan.free, now: baseTime))
            .usedThisMonth,
        0,
      );
      expect(await scanRepo.getById('missing_scan'), isNull);
    });
  });
}
