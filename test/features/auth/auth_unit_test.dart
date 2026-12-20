import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/features/auth/data/auth_repository.dart';
import 'package:fasalguard/features/auth/domain/auth_session.dart';
import 'package:fasalguard/features/auth/domain/phone_validator.dart';

void main() {
  group('PakistanPhoneValidator', () {
    test('normalizes 3XXXXXXXXX to +923XXXXXXXXX', () {
      final result = PakistanPhoneValidator.validateAndNormalize('3001234567');
      expect(result.isValid, isTrue);
      expect(result.normalizedE164, '+923001234567');
      expect(result.error, isNull);
    });

    test('normalizes 03XXXXXXXXX to +923XXXXXXXXX', () {
      final result = PakistanPhoneValidator.validateAndNormalize('03121234567');
      expect(result.isValid, isTrue);
      expect(result.normalizedE164, '+923121234567');
    });

    test('rejects empty input', () {
      final result = PakistanPhoneValidator.validateAndNormalize('');
      expect(result.isValid, isFalse);
      expect(result.error, PhoneValidationError.empty);
    });

    test('rejects wrong prefix', () {
      final result = PakistanPhoneValidator.validateAndNormalize('02112345678');
      expect(result.isValid, isFalse);
      expect(result.error, PhoneValidationError.invalidPrefix);
    });

    test('rejects too short number', () {
      final result = PakistanPhoneValidator.validateAndNormalize('30012345');
      expect(result.isValid, isFalse);
      expect(result.error, PhoneValidationError.tooShort);
    });

    test('rejects too long number', () {
      final result = PakistanPhoneValidator.validateAndNormalize('30012345678');
      expect(result.isValid, isFalse);
      expect(result.error, PhoneValidationError.tooLong);
    });
  });

  group('AuthSession serialization & repository persistence', () {
    test('persists Google and guest onboarding sessions cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesAuthRepository(prefs);

      expect(repo.loadSession().loggedIn, isFalse);

      final googleSession = AuthSession(
        phoneE164: '',
        loggedIn: true,
        loggedInAt: DateTime.utc(2026, 12, 20, 8),
        method: AuthSessionMethod.google,
      );
      await repo.saveSession(googleSession);

      final loaded = repo.loadSession();
      expect(loaded.loggedIn, isTrue);
      expect(loaded.phoneE164, isEmpty);
      expect(loaded.method, AuthSessionMethod.google);

      await repo.clearSession();
      expect(repo.loadSession().loggedIn, isFalse);
    });

    test('decodes legacy JSON payloads without method field safely', () {
      final legacyPhone = AuthSession.fromJson(<String, dynamic>{
        'phoneE164': '+923001234567',
        'loggedIn': true,
        'loggedInAt': '2026-12-01T10:00:00.000Z',
      });
      expect(legacyPhone.method, AuthSessionMethod.phone);
      expect(legacyPhone.loggedIn, isTrue);

      final legacyGuest = AuthSession.fromJson(<String, dynamic>{
        'phoneE164': '',
        'loggedIn': true,
      });
      expect(legacyGuest.method, AuthSessionMethod.guest);
    });
  });
}
