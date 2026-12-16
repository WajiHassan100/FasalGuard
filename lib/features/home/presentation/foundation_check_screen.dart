import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_startup_service.dart';

/// Temporary Module 0 screen replaced in Module 1.
class FoundationCheckScreen extends ConsumerWidget {
  const FoundationCheckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseStatus = ref.watch(firebaseStartupStatusProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('FasalGuard')),
      body: Center(
        child: Text(
          firebaseStatus.isAnonymousSignedIn
              ? 'Firebase: connected / anonymous user signed in'
              : 'Firebase: initializing',
        ),
      ),
    );
  }
}
