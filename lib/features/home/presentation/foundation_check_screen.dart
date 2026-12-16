import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/services/firebase_startup_service.dart';

/// Temporary Module 0 screen replaced in Module 1.
class FoundationCheckScreen extends ConsumerWidget {
  const FoundationCheckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final firebaseStatus = ref.watch(firebaseStartupStatusProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appName)),
      body: Center(
        child: Text(
          firebaseStatus.isAnonymousSignedIn
              ? l10n.firebaseConnectedSignedIn
              : l10n.firebaseOffline,
        ),
      ),
    );
  }
}
