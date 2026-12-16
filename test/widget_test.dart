import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/shared/widgets/shared_widgets.dart';

void main() {
  testWidgets('FoundationCheckScreen switches languages and shows shared widgets', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
        ],
        child: const FasalGuardApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.byType(AppCard), findsOneWidget);
    expect(find.byType(StatusChip), findsNWidgets(3));
    expect(find.byType(SponsoredBadge), findsOneWidget);
    expect(find.byType(SectionHeader), findsNWidgets(2));
    expect(find.byType(DemoDataLabel), findsOneWidget);
    expect(
      find.text('Firebase: connected / anonymous user signed in'),
      findsOneWidget,
    );

    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();

    expect(find.text('فصل گارڈ'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.text('فصل گارڈ').first)),
      TextDirection.rtl,
    );

    await tester.tap(find.text('Roman Urdu'));
    await tester.pumpAndSettle();

    expect(find.text('Aagay Barhein'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Aagay Barhein'))),
      TextDirection.ltr,
    );
    expect(prefs.getString('preferred_locale'), 'ur_Latn');
  });
}
