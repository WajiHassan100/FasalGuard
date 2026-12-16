import '../../../core/services/mock_latency.dart';
import 'mock_auth_config.dart';

/// Outcome of verifying a mocked 6-digit OTP code.
enum OtpVerifyStatus {
  success,
  wrongCode,
  attemptsExceeded,
}

/// Result returned by [MockOtpService.verifyOtp].
class OtpVerifyResult {
  const OtpVerifyResult({
    required this.status,
    required this.wrongAttempts,
    required this.remainingAttempts,
  });

  final OtpVerifyStatus status;
  final int wrongAttempts;
  final int remainingAttempts;

  bool get isSuccess => status == OtpVerifyStatus.success;
}

/// DEMO ONLY service simulating OTP dispatch and verification.
///
/// Never sends SMS messages and never logs or prints phone numbers or codes.
class MockOtpService {
  MockOtpService({this.latencyOverride});

  final Duration? latencyOverride;
  int _wrongAttempts = 0;

  int get wrongAttempts => _wrongAttempts;

  int get remainingAttempts =>
      (MockAuthConfig.maxWrongAttempts - _wrongAttempts)
          .clamp(0, MockAuthConfig.maxWrongAttempts);

  bool get isLocked => _wrongAttempts >= MockAuthConfig.maxWrongAttempts;

  /// Simulates sending a demo OTP and resets any prior attempt counter.
  Future<void> sendOtp() async {
    await MockLatency.simulate(
      minMs: MockAuthConfig.simulatedLatencyMinMs,
      maxMs: MockAuthConfig.simulatedLatencyMaxMs,
      overrideDuration: latencyOverride,
    );
    _wrongAttempts = 0;
  }

  /// Verifies [code] against [MockAuthConfig.testOtp] with attempt tracking.
  Future<OtpVerifyResult> verifyOtp(String code) async {
    await MockLatency.simulate(
      minMs: MockAuthConfig.simulatedLatencyMinMs,
      maxMs: MockAuthConfig.simulatedLatencyMaxMs,
      overrideDuration: latencyOverride,
    );

    if (isLocked) {
      return OtpVerifyResult(
        status: OtpVerifyStatus.attemptsExceeded,
        wrongAttempts: _wrongAttempts,
        remainingAttempts: 0,
      );
    }

    if (code == MockAuthConfig.testOtp) {
      _wrongAttempts = 0;
      return const OtpVerifyResult(
        status: OtpVerifyStatus.success,
        wrongAttempts: 0,
        remainingAttempts: MockAuthConfig.maxWrongAttempts,
      );
    }

    _wrongAttempts += 1;
    if (_wrongAttempts >= MockAuthConfig.maxWrongAttempts) {
      return OtpVerifyResult(
        status: OtpVerifyStatus.attemptsExceeded,
        wrongAttempts: _wrongAttempts,
        remainingAttempts: 0,
      );
    }

    return OtpVerifyResult(
      status: OtpVerifyStatus.wrongCode,
      wrongAttempts: _wrongAttempts,
      remainingAttempts: remainingAttempts,
    );
  }

  void resetAttempts() {
    _wrongAttempts = 0;
  }
}
