import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/l10n/locale_provider.dart';
import 'core/services/firebase_startup_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ur');
  final prefs = await SharedPreferences.getInstance();
  final firebaseStatus = await initializeFirebaseAndSignInAnonymously();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseStartupStatusProvider.overrideWithValue(firebaseStatus),
      ],
      child: const FasalGuardApp(),
    ),
  );
}
