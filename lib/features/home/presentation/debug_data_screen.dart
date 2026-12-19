import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/data/cloud_sync_service.dart';
import '../../../core/data/data_providers.dart';
import '../../../core/data/firestore_providers.dart';
import '../../../core/data/firestore_sync_helper.dart';
import '../../../core/data/seed_validator.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../features/admin/presentation/admin_providers.dart';
import '../../../features/auth/presentation/auth_session_provider.dart';
import '../../../features/mandi/domain/mandi_rate.dart';
import '../../../features/notifications/data/background_alert_worker.dart';
import '../../../features/notifications/domain/notification_channel_spec.dart';
import '../../../features/notifications/domain/notification_service.dart';
import '../../../features/notifications/presentation/notification_service_providers.dart';
import '../../../features/notifications/presentation/reminder_sync_providers.dart';
import '../../../features/weather/domain/karachi_time.dart';
import '../../../shared/widgets/demo_data_label.dart';

final _debugMandiSampleProvider = FutureProvider<MandiRate>(
  (ref) async {
    return ref.read(mandiRepositoryProvider).getCurrentPrice('wheat', 'multan');
  },
  retry: (_, _) => null,
);

/// Plain debug-only screen for verifying bundled seed data and deterministic mandi rates.
class DebugDataScreen extends ConsumerWidget {
  const DebugDataScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final seedAsync = ref.watch(seedBundleProvider);
    final mandiAsync = ref.watch(_debugMandiSampleProvider);
    final cloudSync = ref.watch(cloudSyncControllerProvider);
    final isAdmin = ref.watch(isAdminProvider).asData?.value ?? false;
    final currentUid = ref.watch(currentUidProvider);
    final accountState = ref.watch(authAccountStateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Debug Seed Data')),
      body: seedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const ListTile(title: Text('Seed data valid: no')),
            ListTile(
              title: const Text('Validation error'),
              subtitle: Text('$error'),
            ),
          ],
        ),
        data: (SeedBundle bundle) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const ListTile(title: Text('Seed data valid: yes')),
            ValueListenableBuilder<int>(
              valueListenable: FirestoreSyncHelper.pendingLocalWrites,
              builder: (context, pendingWrites, _) {
                final signedText = cloudSync.isSignedIn
                    ? 'signed in'
                    : 'not signed in';
                final migratedText = cloudSync.isMigrated
                    ? 'migrated'
                    : 'not migrated';
                return ListTile(
                  key: const ValueKey('debug_cloud_sync_status'),
                  title: Text(
                    'Cloud sync: $signedText / $migratedText / pending writes: $pendingWrites',
                  ),
                );
              },
            ),
            ListTile(
              key: const ValueKey('debug_admin_status'),
              title: Text(
                l10n.debugAdminStatus(
                  isAdmin ? l10n.debugAdminYes : l10n.debugAdminNo,
                ),
              ),
              trailing: OutlinedButton.icon(
                key: const ValueKey('debug_copy_uid_button'),
                onPressed: () async {
                  if (currentUid == null || currentUid.trim().isEmpty) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(content: Text(l10n.debugUidUnavailableMessage)),
                      );
                    return;
                  }
                  await Clipboard.setData(ClipboardData(text: currentUid));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(content: Text(l10n.debugUidCopiedMessage)),
                    );
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(l10n.debugCopyUidLabel),
              ),
            ),
            ListTile(
              key: const ValueKey('debug_account_status'),
              title: Text(
                l10n.debugAccountLine(
                  accountState.isGoogleLinked
                      ? l10n.debugAccountGoogle
                      : l10n.debugAccountAnonymous,
                ),
              ),
            ),
            ListTile(title: Text('Crops: ${bundle.crops.length}')),
            ListTile(title: Text('Diseases: ${bundle.diseases.length}')),
            ListTile(title: Text('Treatments: ${bundle.treatments.length}')),
            ListTile(title: Text('Products: ${bundle.products.length}')),
            ListTile(title: Text('Cities: ${bundle.cityCount}')),
            if (kDebugMode) ...[
              const Divider(),
              ListTile(
                key: const ValueKey('debug_open_tts_spike_tile'),
                leading: const Icon(Icons.graphic_eq_rounded),
                title: const Text('Gemini TTS Spike (M9b)'),
                subtitle: const Text('Debug Urdu audio latency & quality test'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(AppRoutes.debugTts),
              ),
              ListTile(
                key: const ValueKey('debug_schedule_1min_reminder_tile'),
                leading: const Icon(Icons.alarm_add_outlined),
                title: const Text('Schedule a test reminder in 1 minute'),
                subtitle: const Text(
                  'Schedules 60s ahead via inexactAllowWhileIdle (PKT)',
                ),
                onTap: () => _scheduleDebugOneMinuteReminder(context, ref),
              ),
              ListTile(
                key: const ValueKey('debug_list_pending_notifications_tile'),
                leading: const Icon(Icons.pending_actions_outlined),
                title: const Text('List pending notifications'),
                subtitle: const Text(
                  'Inspect scheduled IDs & Asia/Karachi fire times',
                ),
                onTap: () => _showPendingNotificationsDialog(context, ref),
              ),
              ListTile(
                key: const ValueKey('debug_trigger_workmanager_tile'),
                leading: const Icon(Icons.work_history_outlined),
                title: const Text('Run background alert check in 5s'),
                subtitle: const Text(
                  'Enqueues a one-off Android WorkManager task (swipe app away to test)',
                ),
                onTap: () => _triggerDebugWorkmanager(context),
              ),
            ],
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DemoDataLabel(),
              ),
            ),
            mandiAsync.when(
              loading: () => const ListTile(
                title: Text('Sample mandi rate (Wheat / Multan): loading...'),
              ),
              error: (error, _) => ListTile(
                title: const Text('Sample mandi rate unavailable'),
                subtitle: Text('$error'),
              ),
              data: (rate) => ListTile(
                title: Text(
                  'Wheat (Multan): Rs. ${rate.pricePerMaund} / maund',
                ),
                subtitle: Text(
                  'Change vs yesterday: ${rate.changePct.toStringAsFixed(2)}% (Market reference)',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scheduleDebugOneMinuteReminder(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = context.l10n;
    final lang = ref.read(localeControllerProvider);
    final service = ref.read(notificationServiceProvider);
    final nowUtc = ref.read(notificationNowProvider)().toUtc();
    final targetUtc = nowUtc.add(const Duration(minutes: 1));

    await service.initialize();
    await syncLocalizedNotificationChannels(service, lang);
    await service.scheduleInexactAt(
      NotificationDispatchRequest(
        id: 950001,
        channelId: NotificationChannelIds.sprayReminders,
        channelName: l10n.notificationsChannelSprayName,
        channelDescription: l10n.notificationsChannelSprayDesc,
        title: 'Debug test spray reminder',
        body: 'Sample 1-minute scheduled reminder from Debug Seed Data.',
        payload: AppRoutes.scheduler,
      ),
      scheduledAt: targetUtc,
    );

    final pktText = KarachiTime.formatWallClock12h(targetUtc);
    debugPrint('[NotificationsDebug] scheduled id=950001 at=$pktText PKT');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Scheduled 1-min test reminder for $pktText PKT'),
        ),
      );
  }

  Future<void> _showPendingNotificationsDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final pending = await ref.read(notificationServiceProvider).listPending();
    final tracked = ref
        .read(reminderSyncCoordinatorProvider)
        .trackedForCurrentUser();
    final trackedById = {for (final item in tracked) item.id: item};

    final lines = pending.map((entry) {
      final fireAt = entry.scheduledAtUtc ?? trackedById[entry.id]?.fireAtUtc;
      final timeText = fireAt != null
          ? '${KarachiTime.toTzDateTime(fireAt)}'.substring(0, 16)
          : 'time unknown';
      debugPrint(
        '[NotificationsDebug] pending id=${entry.id} at=$timeText PKT',
      );
      return 'ID ${entry.id} • $timeText PKT';
    }).toList(growable: false);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('debug_pending_notifications_dialog'),
        title: Text('Pending notifications (${pending.length})'),
        content: pending.isEmpty
            ? const Text('No pending scheduled notifications.')
            : SingleChildScrollView(child: Text(lines.join('\n'))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _triggerDebugWorkmanager(BuildContext context) async {
    await BackgroundCheckScheduler.triggerDebugOneOffCheck();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'WorkManager check enqueued (5s). Check logcat for [BackgroundCheck].',
          ),
        ),
      );
  }
}
