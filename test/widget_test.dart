import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';

void main() {
  testWidgets('FasalGuard localization and directionality smoke test', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseStartupStatusProvider.overrideWithValue(
          const FirebaseStartupStatus(
            isInitialized: true,
            isAnonymousSignedIn: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FasalGuard'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('FasalGuard'))),
      TextDirection.ltr,
    );

    await container
        .read(localeControllerProvider.notifier)
        .setLanguage(AppLanguage.urdu);
    await tester.pumpAndSettle();

    expect(find.text('فصل گارڈ'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('فصل گارڈ'))),
      TextDirection.rtl,
    );

    await container
        .read(localeControllerProvider.notifier)
        .setLanguage(AppLanguage.romanUrdu);
    await tester.pumpAndSettle();

    expect(find.text('FasalGuard'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('FasalGuard'))),
      TextDirection.ltr,
    );
    expect(prefs.getString('preferred_locale'), 'ur_Latn');
  });
}
