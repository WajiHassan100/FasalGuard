import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/app.dart';
import 'package:fasalguard/core/constants/app_constants.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/services/firebase_startup_service.dart';
import 'package:fasalguard/features/auth/presentation/auth_session_provider.dart';
import 'package:fasalguard/features/onboarding/presentation/onboarding_providers.dart';
import 'package:fasalguard/features/profile/domain/farm_profile.dart';
import 'package:fasalguard/features/profile/presentation/farm_profile_provider.dart';
import 'package:fasalguard/shared/widgets/shared_widgets.dart';

class _DoneSplashNotifier extends SplashCompletedNotifier {
  @override
  bool build() => true;
}

void main() {
  testWidgets(
    'FoundationCheckScreen greets farmer, switches language, and resets onboarding',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        AppStorageKeys.languageChosen: true,
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          splashCompletedProvider.overrideWith(_DoneSplashNotifier.new),
          firebaseStartupStatusProvider.overrideWithValue(
            const FirebaseStartupStatus(
              isInitialized: true,
              isAnonymousSignedIn: true,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authSessionProvider.notifier)
          .loginWithPhone('+923001234567');
      await container.read(farmProfileProvider.notifier).saveProfile(
            FarmProfile(
              fullName: 'Ali',
              cityId: 'multan',
              landAcres: 2.0,
              crops: const ['wheat'],
              createdAt: DateTime(2026),
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FasalGuardApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Assalam-o-Alaikum, Ali (Multan)'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.byType(AppCard), findsNWidgets(2));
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
      expect(prefs.getString('preferred_locale'), 'ur_Latn');

      // Reset onboarding returns to Language screen.
      await tester.ensureVisible(
        find.byKey(const ValueKey('reset_onboarding_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('reset_onboarding_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Zuban Chunein'), findsOneWidget);
    },
  );
}
