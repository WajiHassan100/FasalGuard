import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/features/auth/domain/mock_auth_config.dart';
import 'package:fasalguard/features/auth/domain/mock_otp_service.dart';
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

  group('MockOtpService', () {
    test('accepts test OTP 123456', () async {
      final service = MockOtpService(latencyOverride: Duration.zero);
      await service.sendOtp();
      final result = await service.verifyOtp(MockAuthConfig.testOtp);

      expect(result.status, OtpVerifyStatus.success);
      expect(result.wrongAttempts, 0);
      expect(service.isLocked, isFalse);
    });

    test('tracks wrong attempts and enforces max limit', () async {
      final service = MockOtpService(latencyOverride: Duration.zero);
      await service.sendOtp();

      for (var i = 1; i < MockAuthConfig.maxWrongAttempts; i++) {
        final result = await service.verifyOtp('000000');
        expect(result.status, OtpVerifyStatus.wrongCode);
        expect(result.wrongAttempts, i);
        expect(
          result.remainingAttempts,
          MockAuthConfig.maxWrongAttempts - i,
        );
        expect(service.isLocked, isFalse);
      }

      final finalAttempt = await service.verifyOtp('000000');
      expect(finalAttempt.status, OtpVerifyStatus.attemptsExceeded);
      expect(finalAttempt.remainingAttempts, 0);
      expect(service.isLocked, isTrue);

      // Even the valid code is rejected until user requests Send OTP again.
      final lockedAttempt = await service.verifyOtp(MockAuthConfig.testOtp);
      expect(lockedAttempt.status, OtpVerifyStatus.attemptsExceeded);

      // Sending OTP again resets the counter.
      await service.sendOtp();
      expect(service.isLocked, isFalse);
      final afterResend = await service.verifyOtp(MockAuthConfig.testOtp);
      expect(afterResend.status, OtpVerifyStatus.success);
    });
  });
}
