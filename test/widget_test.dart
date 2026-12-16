import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';

void main() {
  testWidgets('FasalGuard foundation smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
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
    expect(find.text('FasalGuard'), findsOneWidget);
  });
}
