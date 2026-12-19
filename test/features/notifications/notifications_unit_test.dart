import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/data/localized_text.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/router/app_router.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/mandi/domain/price_alert.dart';
import 'package:fasalguard/features/mandi/domain/price_alert_evaluator.dart';
import 'package:fasalguard/features/notifications/data/alert_notification_service.dart';
import 'package:fasalguard/features/notifications/data/reminder_sync_service.dart';
import 'package:fasalguard/features/notifications/data/shared_preferences_notification_inbox_repository.dart';
import 'package:fasalguard/features/notifications/domain/notification_inbox_item.dart';
import 'package:fasalguard/features/notifications/domain/notification_inbox_repository.dart';
import 'package:fasalguard/features/notifications/domain/notification_route_parser.dart';
import 'package:fasalguard/features/notifications/domain/notification_settings.dart';
import 'package:fasalguard/features/notifications/domain/reminder_planner.dart';
import 'package:fasalguard/features/notifications/presentation/notification_inbox_provider.dart';
import 'package:fasalguard/features/notifications/presentation/notification_service_providers.dart';
import 'package:fasalguard/features/notifications/presentation/notification_settings_provider.dart';
import 'package:fasalguard/features/notifications/presentation/notification_tap_coordinator.dart';
import 'package:fasalguard/features/notifications/presentation/reminder_sync_providers.dart';
import 'package:fasalguard/features/onboarding/domain/onboarding_step.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/scheduler/data/spray_schedule_repository.dart';
import 'package:fasalguard/features/scheduler/domain/reschedule_event.dart';
import 'package:fasalguard/features/scheduler/domain/spray_task.dart';
import 'package:fasalguard/features/scheduler/presentation/scheduler_providers.dart';
import 'package:fasalguard/features/weather/domain/karachi_time.dart';

import 'fakes/fake_notification_service.dart';

class _TestUidHolder extends Notifier<String?> {
  _TestUidHolder(this._initial);
  final String? _initial;

  @override
  String? build() => _initial;

  void setUid(String? next) => state = next;
}

class _TestOnboardingHolder extends Notifier<OnboardingStep> {
  _TestOnboardingHolder(this._initial);
  final OnboardingStep _initial;

  @override
  OnboardingStep build() => _initial;

  void setStep(OnboardingStep next) => state = next;
}

class _TestSplashNotifier extends SplashCompletedNotifier {
  _TestSplashNotifier(this._done);
  final bool _done;

  @override
  bool build() => _done;

  void setDone(bool next) => state = next;
}

class _FakeSprayRepo implements SprayScheduleRepository {
  _FakeSprayRepo(this.tasks);
  List<SprayTask> tasks;
  List<RescheduleEvent> events = [];

  @override
  Future<List<RescheduleEvent>> getRescheduleEvents() async => events;

  @override
  Future<List<SprayTask>> getTasks() async => tasks;

  @override
  Future<void> saveRescheduleEvents(List<RescheduleEvent> next) async {
    events = next;
  }

  @override
  Future<void> saveTasks(List<SprayTask> next) async {
    tasks = next;
  }
}

SprayTask _sampleSprayTask({
  required String id,
  required DateTime karachiDay,
  SprayWindowSlot window = SprayWindowSlot.morning,
  SprayTaskStatus status = SprayTaskStatus.scheduled,
  SprayTaskSource source = SprayTaskSource.user,
}) {
  return SprayTask(
    id: id,
    cropId: 'wheat',
    diseaseId: 'wheat_leaf_rust',
    productId: 'prod_propiconazole',
    medicine: const SprayMedicineSnapshot(
      activeIngredient: 'Propiconazole',
      productName: LocalizedText(
        en: 'Propiconazole 25EC',
        ur: 'پروپیکونازول',
        urLatn: 'Propiconazole 25EC',
      ),
    ),
    dosage: const SprayDosageSnapshot(
      amountPerAcre: 200,
      unit: 'ml',
      waterPerAcreLitres: 100,
      applicationIntervalDays: 14,
    ),
    acres: 4.5,
    scheduledDate: karachiDay.subtract(KarachiTime.karachiOffset),
    window: window,
    status: status,
    originalDate: karachiDay.subtract(KarachiTime.karachiOffset),
    createdBy: source,
    createdAt: DateTime.utc(2026, 12, 18),
  );
}

void main() {
  group('ReminderPlanner & ReminderSyncService', () {
    test(
      'schedules 18:00 PKT evening-before & 30m pre-window, skips past, supports all 3 timings, never shows dosage numbers',
      () {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final taskMorning = _sampleSprayTask(
          id: 'task_morning',
          karachiDay: DateTime.utc(2026, 12, 20),
          window: SprayWindowSlot.morning,
        );
        final taskEvening = _sampleSprayTask(
          id: 'task_evening',
          karachiDay: DateTime.utc(2026, 12, 20),
          window: SprayWindowSlot.evening,
        );

        // Now = 19 Dec 2026 10:00 AM PKT (05:00 UTC): both evening-before & opening are future.
        final nowMorning = DateTime.utc(2026, 12, 19, 5, 0);
        final bothPlans = ReminderPlanner.planForTasks(
          tasks: [taskMorning, taskEvening],
          settings: const NotificationSettings(
            sprayReminderTiming: SprayReminderTiming.eveningAndMorning,
          ),
          now: nowMorning,
          language: AppLanguage.english,
          l10n: l10n,
        );

        expect(bothPlans, hasLength(4));

        final mEve = bothPlans.firstWhere(
          (p) =>
              p.taskId == 'task_morning' &&
              p.kind == SprayReminderKind.eveningBefore,
        );
        final mOpen = bothPlans.firstWhere(
          (p) =>
              p.taskId == 'task_morning' &&
              p.kind == SprayReminderKind.windowOpening,
        );
        final eOpen = bothPlans.firstWhere(
          (p) =>
              p.taskId == 'task_evening' &&
              p.kind == SprayReminderKind.windowOpening,
        );

        // 19 Dec 18:00 PKT == 19 Dec 13:00 UTC
        expect(mEve.scheduledAtUtc, DateTime.utc(2026, 12, 19, 13, 0));
        // Morning window 06:00 PKT - 30 min = 05:30 PKT == 00:30 UTC on 20 Dec
        expect(mOpen.scheduledAtUtc, DateTime.utc(2026, 12, 20, 0, 30));
        // Evening window 16:00 PKT - 30 min = 15:30 PKT == 10:30 UTC on 20 Dec
        expect(eOpen.scheduledAtUtc, DateTime.utc(2026, 12, 20, 10, 30));

        // Stable deterministic IDs & NO dosage digits/units leaked.
        expect(
          mEve.id,
          ReminderPlanner.stableNotificationId(
            'task_morning',
            SprayReminderKind.eveningBefore,
          ),
        );
        for (final p in bothPlans) {
          expect(p.title, isNot(contains('200')));
          expect(p.body, isNot(contains('200')));
          expect(p.body, isNot(contains('100')));
          expect(p.body.toLowerCase(), isNot(contains('900 ml')));
        }

        // Morning-only omits eveningBefore.
        final morningOnly = ReminderPlanner.planForTasks(
          tasks: [taskMorning],
          settings: const NotificationSettings(
            sprayReminderTiming: SprayReminderTiming.morningOnly,
          ),
          now: nowMorning,
          language: AppLanguage.english,
          l10n: l10n,
        );
        expect(morningOnly, hasLength(1));
        expect(morningOnly.first.kind, SprayReminderKind.windowOpening);

        // Off produces zero plans.
        final offPlans = ReminderPlanner.planForTasks(
          tasks: [taskMorning],
          settings: const NotificationSettings(
            sprayReminderTiming: SprayReminderTiming.off,
          ),
          now: nowMorning,
          language: AppLanguage.english,
          l10n: l10n,
        );
        expect(offPlans, isEmpty);

        // Past evening-before skipped when now = 19 Dec 19:00 PKT (14:00 UTC).
        final afterEvening = DateTime.utc(2026, 12, 19, 14, 0);
        final skippedPast = ReminderPlanner.planForTasks(
          tasks: [taskMorning],
          settings: const NotificationSettings(),
          now: afterEvening,
          language: AppLanguage.english,
          l10n: l10n,
        );
        expect(skippedPast, hasLength(1));
        expect(skippedPast.first.kind, SprayReminderKind.windowOpening);
      },
    );

    test(
      'sync cancels completed/needsAttention, moves rescheduled, isolates UIDs, rebuilds on language change, logs fired once',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final fakeNotifs = FakeNotificationService();
        final inboxItems = <NotificationInboxItem>[];
        final seenDedupe = <String>{};
        var fakeNow = DateTime.utc(2026, 12, 19, 5, 0); // 10:00 AM PKT 19 Dec

        final syncService = ReminderSyncService(
          notificationService: fakeNotifs,
          preferences: prefs,
          now: () => fakeNow,
          addInboxItem: (item) async {
            if (item.dedupeKey != null && !seenDedupe.add(item.dedupeKey!)) {
              return false;
            }
            inboxItems.add(item);
            return true;
          },
        );

        final taskAgent = _sampleSprayTask(
          id: 'agent_t1',
          karachiDay: DateTime.utc(2026, 12, 20),
          source: SprayTaskSource.agent,
        );

        await syncService.sync(
          uid: 'uid_alpha',
          tasks: [taskAgent],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );

        expect(fakeNotifs.scheduled.length, 2);
        expect(inboxItems, isEmpty);

        // Advance time past evening-before 18:00 PKT (13:00Z -> 13:05Z).
        fakeNow = DateTime.utc(2026, 12, 19, 13, 5);
        await syncService.sync(
          uid: 'uid_alpha',
          tasks: [taskAgent],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        // Evening-before logged once into inbox; only opening remains scheduled.
        expect(inboxItems, hasLength(1));
        expect(inboxItems.first.type, NotificationInboxType.sprayReminder);
        expect(fakeNotifs.scheduled.length, 1);

        // Repeat sync at 13:06Z never duplicates inbox item.
        fakeNow = DateTime.utc(2026, 12, 19, 13, 6);
        await syncService.sync(
          uid: 'uid_alpha',
          tasks: [taskAgent],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        expect(inboxItems, hasLength(1));

        // Reschedule task -> 22 Dec: new fire times replace old ones.
        final rescheduled = taskAgent.copyWith(
          scheduledDate: DateTime.utc(2026, 12, 22).subtract(
            KarachiTime.karachiOffset,
          ),
          status: SprayTaskStatus.rescheduled,
        );
        await syncService.sync(
          uid: 'uid_alpha',
          tasks: [rescheduled],
          settings: const NotificationSettings(),
          language: AppLanguage.urdu,
        );
        expect(fakeNotifs.scheduled.length, 2);
        expect(
          fakeNotifs.syncedChannels.first.name,
          lookupAppLocalizations(const Locale('ur')).notificationsChannelSprayName,
        );

        // Mark completed -> cancels all planned IDs for that task.
        await syncService.sync(
          uid: 'uid_alpha',
          tasks: [rescheduled.copyWith(status: SprayTaskStatus.completed)],
          settings: const NotificationSettings(),
          language: AppLanguage.urdu,
        );
        expect(fakeNotifs.scheduled, isEmpty);

        // Re-schedule an active task under uid_alpha, then switch to uid_beta -> cancelAll called.
        await syncService.sync(
          uid: 'uid_alpha',
          tasks: [rescheduled],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        final prevCancelAll = fakeNotifs.cancelAllCalls;
        await syncService.sync(
          uid: 'uid_beta',
          tasks: const [],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        expect(fakeNotifs.cancelAllCalls, prevCancelAll + 1);
        expect(fakeNotifs.scheduled, isEmpty);
      },
    );

    test(
      'ReminderSyncCoordinator automatically reacts to agent-added tasks via sprayTasksProvider',
      () async {
        SharedPreferences.setMockInitialValues({
          AppStorageKeys.preferredLocale: 'en',
        });
        final prefs = await SharedPreferences.getInstance();
        final fakeNotifs = FakeNotificationService();
        final uidHolderProvider = NotifierProvider<_TestUidHolder, String?>(
          () => _TestUidHolder('uid_farmer_1'),
        );
        final task = _sampleSprayTask(
          id: 'voice_spray_1',
          karachiDay: DateTime.utc(2026, 12, 25),
          source: SprayTaskSource.agent,
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentUidProvider.overrideWith(
              (ref) => ref.watch(uidHolderProvider),
            ),
            sprayScheduleRepositoryProvider.overrideWithValue(
              _FakeSprayRepo(const []),
            ),
            notificationServiceProvider.overrideWithValue(fakeNotifs),
            notificationNowProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 19, 6, 0),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(reminderSyncCoordinatorProvider).start();
        await Future<void>.delayed(Duration.zero);
        expect(fakeNotifs.scheduled, isEmpty);

        await container.read(sprayTasksProvider.notifier).replaceAll([task]);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(fakeNotifs.scheduled.length, 2);
      },
    );
  });

  group('AlertNotificationService', () {
    late SharedPreferences prefs;
    late SharedPreferencesNotificationInboxRepository inboxRepo;
    late FakeNotificationService fakeNotifs;
    late List<NotificationInboxItem> inboxItems;
    late AlertNotificationService alertService;
    const scope = 'uid_farmer_1';

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      inboxRepo = SharedPreferencesNotificationInboxRepository(prefs);
      fakeNotifs = FakeNotificationService();
      inboxItems = [];
      alertService = AlertNotificationService(
        notificationService: fakeNotifs,
        hasDedupeKey: (key) async =>
            (await inboxRepo.loadDedupeKeys(scope)).contains(key),
        recordDedupeKey: (key) => inboxRepo.recordDedupeKey(scope, key),
        addInboxItem: (item) async {
          inboxItems.add(item);
          return true;
        },
        now: () => DateTime.utc(2026, 12, 19, 7, 0),
      );
    });

    test(
      'batches multiple weather reschedules into 1 notification, labels simulated rain, and dedupes',
      () async {
        final batch = [
          RescheduleEvent(
            taskId: 't1',
            cropId: 'wheat',
            oldDate: DateTime.utc(2026, 12, 20),
            newDate: DateTime.utc(2026, 12, 21),
            reason: RescheduleReason.rain,
            at: DateTime.utc(2026, 12, 19, 7, 0),
            isSimulated: true,
          ),
          RescheduleEvent(
            taskId: 't2',
            cropId: 'cotton',
            oldDate: DateTime.utc(2026, 12, 20),
            newDate: DateTime.utc(2026, 12, 22),
            reason: RescheduleReason.rain,
            at: DateTime.utc(2026, 12, 19, 7, 0),
            isSimulated: true,
          ),
        ];

        final sent = await alertService.handleRescheduleBatch(
          events: batch,
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        expect(sent, isTrue);
        expect(fakeNotifs.shown, hasLength(1));
        expect(inboxItems, hasLength(1));
        expect(inboxItems.first.isSimulated, isTrue);
        expect(
          fakeNotifs.shown.first.title.toLowerCase(),
          contains('simulated rain'),
        );
        expect(fakeNotifs.shown.first.payload, AppRoutes.scheduler);

        // Second evaluation of exact same events does NOT duplicate.
        final dup = await alertService.handleRescheduleBatch(
          events: batch,
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        expect(dup, isFalse);
        expect(fakeNotifs.shown, hasLength(1));
      },
    );

    test(
      'dispatches needsAttention batch once with open task payload',
      () async {
        final sent = await alertService.handleNeedsAttentionBatch(
          events: [
            SprayNeedsAttentionEvent(
              taskId: 't_stuck',
              cropId: 'rice',
              scheduledDate: DateTime.utc(2026, 12, 20),
              reason: RescheduleReason.wind,
              at: DateTime.utc(2026, 12, 19, 7, 0),
              isSimulated: false,
            ),
          ],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );

        expect(sent, isTrue);
        expect(fakeNotifs.shown, hasLength(1));
        expect(
          fakeNotifs.shown.first.title.toLowerCase(),
          contains('attention'),
        );
        expect(
          fakeNotifs.shown.first.payload,
          AppRoutes.schedulerPath(taskId: 't_stuck'),
        );
      },
    );

    test(
      'formats price alerts honestly (sample data, simulated, no sell-now), dedupes per alertId + Karachi day, and skips stale',
      () async {
        final alertSample = PriceAlert(
          id: 'al_sample',
          cropId: 'wheat',
          cityId: 'multan',
          targetPrice: 3900,
          createdAt: DateTime.utc(2026, 12, 18),
          status: PriceAlertStatus.triggered,
          triggeredAt: DateTime.utc(2026, 12, 19),
          triggeredPrice: 3950,
        );
        final rateSample = MandiRate(
          cropId: 'wheat',
          cityId: 'multan',
          pricePerMaund: 3950,
          asOf: DateTime.utc(2026, 12, 19, 6, 0),
          changePct: 1.5,
          isDemo: true,
          source: MandiPriceSource.demoGenerator,
        );

        final alertSim = PriceAlert(
          id: 'al_sim',
          cropId: 'cotton',
          cityId: 'lahore',
          targetPrice: 8000,
          createdAt: DateTime.utc(2026, 12, 18),
          status: PriceAlertStatus.triggered,
          triggeredAt: DateTime.utc(2026, 12, 19),
          triggeredPrice: 8160,
        );
        final rateSim = MandiRate(
          cropId: 'cotton',
          cityId: 'lahore',
          pricePerMaund: 8160,
          asOf: DateTime.utc(2026, 12, 19, 6, 0),
          changePct: 2.0,
          isDemo: false,
          isSimulatedSpike: true,
          source: MandiPriceSource.adminManual,
        );

        final alertStale = PriceAlert(
          id: 'al_stale',
          cropId: 'rice',
          cityId: 'karachi',
          targetPrice: 5000,
          createdAt: DateTime.utc(2026, 12, 10),
          status: PriceAlertStatus.active,
        );
        final rateStale = MandiRate(
          cropId: 'rice',
          cityId: 'karachi',
          pricePerMaund: 5100,
          asOf: DateTime.utc(2026, 12, 10),
          changePct: 0.0,
          isDemo: false,
          source: MandiPriceSource.adminManual,
          isStale: true,
        );

        final count = await alertService.handleTriggeredPriceAlerts(
          details: [
            TriggeredPriceAlertDetail(alert: alertSample, rate: rateSample),
            TriggeredPriceAlertDetail(alert: alertSim, rate: rateSim),
            TriggeredPriceAlertDetail(alert: alertStale, rate: rateStale),
          ],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );

        expect(count, 2);
        expect(fakeNotifs.shown, hasLength(2));

        final sampleMsg = fakeNotifs.shown[0];
        expect(sampleMsg.body.toLowerCase(), contains('sample data'));
        expect(sampleMsg.body.toLowerCase(), isNot(contains('sell now')));
        expect(
          sampleMsg.payload,
          AppRoutes.mandiAdvisorPath(cropId: 'wheat', cityId: 'multan'),
        );

        final simMsg = fakeNotifs.shown[1];
        expect(simMsg.title.toLowerCase(), contains('simulated'));
        expect(simMsg.body.toLowerCase(), contains('simulated'));
        expect(simMsg.body.toLowerCase(), isNot(contains('sell now')));

        // Same Karachi date -> deduped!
        final dupCount = await alertService.handleTriggeredPriceAlerts(
          details: [
            TriggeredPriceAlertDetail(alert: alertSample, rate: rateSample),
          ],
          settings: const NotificationSettings(),
          language: AppLanguage.english,
        );
        expect(dupCount, 0);
        expect(fakeNotifs.shown, hasLength(2));

        // Disabled toggles suppress notifications.
        final mutedCount = await alertService.handleTriggeredPriceAlerts(
          details: [
            TriggeredPriceAlertDetail(
              alert: PriceAlert(
                id: 'al_new',
                cropId: 'wheat',
                cityId: 'multan',
                targetPrice: 3900,
                createdAt: DateTime.utc(2026, 12, 18),
                status: PriceAlertStatus.triggered,
                triggeredAt: DateTime.utc(2026, 12, 19),
                triggeredPrice: 3950,
              ),
              rate: rateSample,
            ),
          ],
          settings: const NotificationSettings(priceAlertsEnabled: false),
          language: AppLanguage.english,
        );
        expect(mutedCount, 0);
      },
    );
  });

  group('Inbox Repository & Tap Routing', () {
    test(
      'inbox enforces 50-item cap, unread count, markRead, markAllRead, per-UID isolation and clearForUid',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final uidHolderProvider = NotifierProvider<_TestUidHolder, String?>(
          () => _TestUidHolder('user_1'),
        );

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentUidProvider.overrideWith(
              (ref) => ref.watch(uidHolderProvider),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(notificationInboxProvider.future);
        final notifier = container.read(notificationInboxProvider.notifier);

        for (var i = 0; i < 55; i++) {
          await notifier.addItem(
            NotificationInboxItem(
              id: 'item_$i',
              type: NotificationInboxType.weatherAlert,
              title: 'Alert $i',
              body: 'Body $i',
              payload: AppRoutes.scheduler,
              createdAt: DateTime.utc(2026, 12, 19, 0, i),
            ),
          );
        }

        final stored = container.read(notificationInboxProvider).asData!.value;
        expect(stored, hasLength(NotificationInboxRepository.maxInboxItems));
        expect(stored.first.id, 'item_54');
        expect(container.read(unreadNotificationCountProvider), 50);

        await notifier.markRead('item_54');
        expect(container.read(unreadNotificationCountProvider), 49);

        await notifier.markAllRead();
        expect(container.read(unreadNotificationCountProvider), 0);

        // Switch user -> completely separate empty inbox.
        container.read(uidHolderProvider.notifier).setUid('user_2');
        final user2Inbox = await container.read(notificationInboxProvider.future);
        expect(user2Inbox, isEmpty);

        // Clear user_1 -> wipes user_1 inbox.
        await container
            .read(notificationInboxProvider.notifier)
            .clearForUid('user_1');
        container.read(uidHolderProvider.notifier).setUid('user_1');
        final reloadedUser1 = await container.read(
          notificationInboxProvider.future,
        );
        expect(reloadedUser1, isEmpty);
      },
    );

    test(
      'NotificationRouteParser & NotificationTapCoordinator route safely on cold-start after onboarding & auth complete',
      () async {
        expect(
          NotificationRouteParser.resolveTargetRoute('/scheduler?taskId=t9'),
          AppRoutes.schedulerPath(taskId: 't9'),
        );
        expect(
          NotificationRouteParser.resolveTargetRoute(
            '/mandi/advisor?cropId=wheat&cityId=multan',
          ),
          AppRoutes.mandiAdvisorPath(cropId: 'wheat', cityId: 'multan'),
        );
        expect(
          NotificationRouteParser.resolveTargetRoute('https://evil.example/x'),
          AppRoutes.notifications,
        );
        expect(
          NotificationRouteParser.resolveTargetRoute(null),
          AppRoutes.notifications,
        );
      },
    );

    testWidgets(
      'NotificationTapCoordinator defers cold-start deep link until splash, auth and onboarding are done',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          AppStorageKeys.languageChosen: true,
          AppStorageKeys.preferredLocale: 'en',
        });
        final prefs = await SharedPreferences.getInstance();
        final fakeNotifs = FakeNotificationService(
          initialTapPayload: '/scheduler?taskId=spray_99',
        );
        final uidHolderProvider = NotifierProvider<_TestUidHolder, String?>(
          () => _TestUidHolder(null),
        );
        final splashNotifier = _TestSplashNotifier(false);
        final onboardingHolderProvider =
            NotifierProvider<_TestOnboardingHolder, OnboardingStep>(
              () => _TestOnboardingHolder(OnboardingStep.languageNeeded),
            );

        final router = GoRouter(
          initialLocation: '/splash',
          routes: [
            GoRoute(
              path: '/splash',
              builder: (_, _) => const Scaffold(body: Text('SPLASH')),
            ),
            GoRoute(
              path: AppRoutes.scheduler,
              builder: (_, state) => Scaffold(
                body: Text(
                  'SCHEDULER:${state.uri.queryParameters['taskId']}',
                ),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              currentUidProvider.overrideWith(
                (ref) => ref.watch(uidHolderProvider),
              ),
              splashCompletedProvider.overrideWith(() => splashNotifier),
              onboardingStatusProvider.overrideWith(
                (ref) => ref.watch(onboardingHolderProvider),
              ),
              requiresCloudAuthGateProvider.overrideWithValue(true),
              firebaseStartupStatusProvider.overrideWithValue(
                const FirebaseStartupStatus(
                  isInitialized: true,
                  isAnonymousSignedIn: true,
                ),
              ),
              notificationServiceProvider.overrideWithValue(fakeNotifs),
              appRouterProvider.overrideWithValue(router),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                ref.watch(notificationTapCoordinatorProvider);
                return MaterialApp.router(routerConfig: router);
              },
            ),
          ),
        );

        final element = tester.element(find.text('SPLASH'));
        final container = ProviderScope.containerOf(element);
        await container.read(notificationTapCoordinatorProvider).start();
        await tester.pumpAndSettle();
        // Still on splash while gates are incomplete.
        expect(find.text('SPLASH'), findsOneWidget);

        // Complete all gates cleanly.
        splashNotifier.setDone(true);
        container.read(uidHolderProvider.notifier).setUid('uid_ready');
        container
            .read(onboardingHolderProvider.notifier)
            .setStep(OnboardingStep.done);
        await tester.pumpAndSettle();

        expect(find.text('SCHEDULER:spray_99'), findsOneWidget);
      },
    );

    test(
      'NotificationSettingsNotifier persists toggles and timing to SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final container1 = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        final notifier = container1.read(notificationSettingsProvider.notifier);
        await notifier.setMasterEnabled(true);
        await notifier.setPriceAlertsEnabled(false);
        await notifier.setSprayReminderTiming(
          SprayReminderTiming.morningOnly,
        );
        container1.dispose();

        final container2 = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container2.dispose);
        final restored = container2.read(notificationSettingsProvider);
        expect(restored.masterEnabled, isTrue);
        expect(restored.priceAlertsEnabled, isFalse);
        expect(restored.effectivePriceAlertsEnabled, isFalse);
        expect(restored.sprayReminderTiming, SprayReminderTiming.morningOnly);
      },
    );
  });
}
