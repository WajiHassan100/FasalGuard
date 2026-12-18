import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/features/agent/domain/agent_events.dart';
import 'package:fasalguard/features/cart/data/cart_firestore_mapper.dart';
import 'package:fasalguard/features/cart/domain/cart_item.dart';
import 'package:fasalguard/features/crop_doctor/data/scan_firestore_mapper.dart';
import 'package:fasalguard/features/crop_doctor/domain/diagnosis_model.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_quota.dart';
import 'package:fasalguard/features/crop_doctor/domain/scan_record.dart';
import 'package:fasalguard/features/mandi/data/price_alert_firestore_mapper.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/orders/data/order_firestore_mapper.dart';
import 'package:fasalguard/features/orders/domain/order.dart';
import 'package:fasalguard/features/profile/data/profile_firestore_mapper.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/scheduler/data/scheduler_firestore_mappers.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixedDate = DateTime.utc(2026, 4, 10, 8, 30);

  group('Firestore mappers round-trip & schema validation', () {
    test('ProfileFirestoreMapper round-trips profile and parses server plan', () {
      final profile = FarmProfile(
        fullName: 'Muhammad Tariq',
        cityId: 'multan',
        landAcres: 4.5,
        crops: const ['wheat', 'cotton'],
        createdAt: fixedDate,
      );

      final map = ProfileFirestoreMapper.profileToFirestore(
        profile,
        updatedAt: fixedDate.add(const Duration(hours: 1)),
      );

      expect(map.containsKey('plan'), isFalse);
      expect(map['schemaVersion'], FirestorePaths.schemaVersion);
      final rawProfile = map['profile'] as Map<String, dynamic>;
      expect(rawProfile['createdAt'], isA<Timestamp>());
      expect(rawProfile['updatedAt'], isA<Timestamp>());

      final parsed = ProfileFirestoreMapper.fromFirestore(<String, dynamic>{
        ...map,
        'plan': 'pro',
      });
      expect(parsed, isNotNull);
      expect(parsed!.plan, SubscriptionPlan.pro);
      expect(parsed.profile, isNotNull);
      expect(parsed.profile!.fullName, 'Muhammad Tariq');
      expect(parsed.profile!.cityId, 'multan');
      expect(parsed.profile!.landAcres, 4.5);
      expect(parsed.profile!.crops, ['wheat', 'cotton']);
      expect(parsed.profile!.createdAt.toUtc(), fixedDate);

      final absentProfileDoc = ProfileFirestoreMapper.fromFirestore(
        const <String, dynamic>{
          'schemaVersion': FirestorePaths.schemaVersion,
          'plan': 'free',
        },
      );
      expect(absentProfileDoc, isNotNull);
      expect(absentProfileDoc!.profile, isNull);
      expect(absentProfileDoc.plan, SubscriptionPlan.free);
    });

    test('ProfileFirestoreMapper ignores unsupported schema or corrupt profile', () {
      expect(
        ProfileFirestoreMapper.fromFirestore(const <String, dynamic>{
          'schemaVersion': 999,
          'profile': {'fullName': 'Ali'},
        }),
        isNull,
      );

      final corruptProfileDoc = ProfileFirestoreMapper.fromFirestore(
        <String, dynamic>{
          'schemaVersion': FirestorePaths.schemaVersion,
          'profile': <String, dynamic>{
            'schemaVersion': FirestorePaths.schemaVersion,
            'fullName': 'X',
            'cityId': 'unknown_city',
            'landAcres': -3,
            'crops': const <String>[],
            'createdAt': Timestamp.fromDate(fixedDate),
          },
        },
      );
      expect(corruptProfileDoc, isNotNull);
      expect(corruptProfileDoc!.profile, isNull);
    });

    test('SchedulerFirestoreMappers round-trips SprayTask and RescheduleEvent', () {
      final task = SprayTask(
        id: 'task_1',
        cropId: 'wheat',
        diseaseId: 'wheat_leaf_rust',
        productId: 'prod_1',
        medicine: const SprayMedicineSnapshot(
          activeIngredient: 'Propiconazole',
          productName: LocalizedText(
            en: 'Shield 25EC',
            ur: 'شیلڈ 25EC',
            urLatn: 'Shield 25EC',
          ),
        ),
        dosage: const SprayDosageSnapshot(
          amountPerAcre: 200,
          unit: 'ml',
          waterPerAcreLitres: 100,
          applicationIntervalDays: 14,
        ),
        acres: 5.0,
        scheduledDate: fixedDate,
        window: SprayWindowSlot.morning,
        status: SprayTaskStatus.rescheduled,
        originalDate: fixedDate.subtract(const Duration(days: 1)),
        rescheduleCount: 1,
        lastRescheduleReason: RescheduleReason.rain,
        createdBy: SprayTaskSource.agent,
        agentReason: 'Rain expected on original day',
        createdAt: fixedDate,
      );

      final taskMap = SchedulerFirestoreMappers.taskToFirestore(task);
      expect(taskMap['scheduledDate'], isA<Timestamp>());
      expect(taskMap['originalDate'], isA<Timestamp>());
      expect(taskMap['createdAt'], isA<Timestamp>());
      expect(taskMap['schemaVersion'], FirestorePaths.schemaVersion);

      final restoredTask = SchedulerFirestoreMappers.taskFromFirestore(taskMap);
      expect(restoredTask, isNotNull);
      expect(restoredTask!.id, task.id);
      expect(restoredTask.medicine?.activeIngredient, 'Propiconazole');
      expect(restoredTask.dosage?.amountPerAcre, 200);
      expect(restoredTask.lastRescheduleReason, RescheduleReason.rain);
      expect(restoredTask.createdBy, SprayTaskSource.agent);

      final event = RescheduleEvent(
        taskId: 'task_1',
        cropId: 'wheat',
        oldDate: fixedDate.subtract(const Duration(days: 1)),
        newDate: fixedDate,
        reason: RescheduleReason.rain,
        at: fixedDate,
        isSimulated: true,
      );

      final eventMap = SchedulerFirestoreMappers.eventToFirestore(event);
      expect(eventMap['oldDate'], isA<Timestamp>());
      expect(eventMap['newDate'], isA<Timestamp>());
      expect(eventMap['at'], isA<Timestamp>());

      final restoredEvent = SchedulerFirestoreMappers.eventFromFirestore(
        eventMap,
      );
      expect(restoredEvent, isNotNull);
      expect(restoredEvent!.taskId, 'task_1');
      expect(restoredEvent.isSimulated, isTrue);

      expect(
        SchedulerFirestoreMappers.taskFromFirestore(const {'schemaVersion': 9}),
        isNull,
      );
      expect(
        SchedulerFirestoreMappers.eventFromFirestore(const {'taskId': 'broken'}),
        isNull,
      );
    });

    test('PriceAlertFirestoreMapper round-trips and skips corrupt docs', () {
      final alert = PriceAlert(
        id: 'alert_1',
        cropId: 'wheat',
        cityId: 'multan',
        targetPrice: 3800,
        createdAt: fixedDate,
        status: PriceAlertStatus.triggered,
        triggeredAt: fixedDate.add(const Duration(hours: 2)),
        triggeredPrice: 3850,
      );

      final map = PriceAlertFirestoreMapper.toFirestore(alert);
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['triggeredAt'], isA<Timestamp>());

      final restored = PriceAlertFirestoreMapper.fromFirestore(map);
      expect(restored, isNotNull);
      expect(restored!.targetPrice, 3800);
      expect(restored.triggeredPrice, 3850);
      expect(restored.status, PriceAlertStatus.triggered);

      expect(
        PriceAlertFirestoreMapper.fromFirestore(<String, dynamic>{
          'schemaVersion': FirestorePaths.schemaVersion,
          'id': 'bad',
          'targetPrice': -10,
        }),
        isNull,
      );
    });

    test('CartFirestoreMapper & OrderFirestoreMapper round-trip and skip corrupt docs', () {
      final item = CartItem(
        productId: 'prod_seed_1',
        quantity: 2,
        addedAt: fixedDate,
        source: CartItemSource.agent,
        agentReason: 'Recommended for rust',
        diseaseId: 'wheat_leaf_rust',
      );
      final cartMap = CartFirestoreMapper.toFirestore(item);
      expect(cartMap['addedAt'], isA<Timestamp>());

      final restoredItem = CartFirestoreMapper.fromFirestore(cartMap);
      expect(restoredItem, isNotNull);
      expect(restoredItem!.quantity, 2);
      expect(restoredItem.source, CartItemSource.agent);
      expect(restoredItem.diseaseId, 'wheat_leaf_rust');

      expect(
        CartFirestoreMapper.fromFirestore(<String, dynamic>{
          'schemaVersion': FirestorePaths.schemaVersion,
          'productId': 'prod_1',
          'quantity': 999,
          'addedAt': Timestamp.fromDate(fixedDate),
        }),
        isNull,
      );

      final order = Order(
        id: 'FG-100001',
        placedAt: fixedDate,
        items: const [
          OrderLineSnapshot(
            productId: 'prod_1',
            names: LocalizedText(
              en: 'Shield 25EC',
              ur: 'شیلڈ',
              urLatn: 'Shield 25EC',
            ),
            unitPricePkr: 1200,
            quantity: 2,
            source: CartItemSource.agent,
          ),
        ],
        subtotal: 2400,
        deliveryFee: 150,
        total: 2550,
        deliveryAddress: 'Chak 45 NB, Sargodha Road',
        city: 'Multan',
        contactPhoneMasked: '+92 3** ***4567',
        manualAdvanceSteps: 1,
      );

      final orderMap = OrderFirestoreMapper.toFirestore(order);
      expect(orderMap['placedAt'], isA<Timestamp>());

      final restoredOrder = OrderFirestoreMapper.fromFirestore(orderMap);
      expect(restoredOrder, isNotNull);
      expect(restoredOrder!.id, 'FG-100001');
      expect(restoredOrder.total, 2550);
      expect(restoredOrder.items.single.unitPricePkr, 1200);

      expect(
        OrderFirestoreMapper.fromFirestore(<String, dynamic>{
          'schemaVersion': FirestorePaths.schemaVersion,
          'id': 'broken',
          'items': const [],
        }),
        isNull,
      );
    });

    test('ScanFirestoreMapper never writes photoPath and injects localPhotoPath cleanly', () {
      final scan = ScanRecord(
        id: 'scan_1',
        cropId: 'wheat',
        outcome: DiagnosisOutcome.diseased,
        diseaseId: 'wheat_leaf_rust',
        label: 'wheat_leaf_rust',
        confidence: 0.87,
        severity: DiagnosisSeverity.medium,
        createdAt: fixedDate,
        photoPath: '/local/only/scans/scan_1.jpg',
        planStatus: PlanStatus.complete,
        sprayTaskId: 'task_1',
        cartProductIds: const ['prod_1'],
        agentSummaryText: 'Apply recommended dose carefully.',
        steps: [
          PersistedPlanStep(
            id: 'step_1',
            toolName: 'get_treatment',
            status: AgentStepStatus.done,
            startedAt: fixedDate,
            finishedAt: fixedDate.add(const Duration(seconds: 2)),
            elapsedMs: 2000,
          ),
        ],
        missingSteps: const [PlanMissingStep.cartItem],
        reasonCodes: const [DiagnosisUncertainReason.lowConfidence],
        unverifiedFigures: true,
      );

      final scanMap = ScanFirestoreMapper.toFirestore(scan);
      expect(scanMap.containsKey('photoPath'), isFalse);
      expect(scanMap['createdAt'], isA<Timestamp>());

      final restored = ScanFirestoreMapper.fromFirestore(
        scanMap,
        localPhotoPath: '/restored/scans/scan_1.jpg',
      );
      expect(restored, isNotNull);
      expect(restored!.photoPath, '/restored/scans/scan_1.jpg');
      expect(restored.steps.single.toolName, 'get_treatment');
      expect(restored.unverifiedFigures, isTrue);

      expect(
        ScanFirestoreMapper.fromFirestore(<String, dynamic>{
          'schemaVersion': FirestorePaths.schemaVersion,
          'id': 'bad_scan',
          'cropId': 'wheat',
          'outcome': 'invalid_enum',
          'confidence': 2.5,
          'createdAt': Timestamp.fromDate(fixedDate),
        }),
        isNull,
      );
    });
  });
}
