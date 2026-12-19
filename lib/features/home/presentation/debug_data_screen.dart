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
import '../../../features/admin/presentation/admin_providers.dart';
import '../../../features/auth/presentation/auth_session_provider.dart';
import '../../../features/mandi/domain/mandi_rate.dart';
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
}
