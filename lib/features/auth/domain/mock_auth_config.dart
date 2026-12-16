/// DEMO ONLY configuration for the mocked phone OTP flow.
///
/// Never connect this class to real SMS gateways or production authentication.
abstract final class MockAuthConfig {
  static const String testOtp = '123456';
  static const int otpLength = 6;
  static const int resendCooldownSeconds = 30;
  static const int maxWrongAttempts = 5;
  static const int simulatedLatencyMinMs = 600;
  static const int simulatedLatencyMaxMs = 900;
}
