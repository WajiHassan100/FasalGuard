import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/firebase_startup_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseStatus = await initializeFirebaseAndSignInAnonymously();

  runApp(
    ProviderScope(
      overrides: [
        firebaseStartupStatusProvider.overrideWithValue(firebaseStatus),
      ],
      child: const FasalGuardApp(),
    ),
  );
}
