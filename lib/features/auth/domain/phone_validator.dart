/// Validation error categories for Pakistani mobile numbers.
enum PhoneValidationError {
  empty,
  tooShort,
  tooLong,
  invalidPrefix,
}

/// Result of validating and normalizing a Pakistani mobile number.
class PhoneValidationResult {
  const PhoneValidationResult._({
    this.normalizedE164,
    this.error,
  });

  const PhoneValidationResult.valid(String e164)
      : this._(normalizedE164: e164);

  const PhoneValidationResult.invalid(PhoneValidationError error)
      : this._(error: error);

  final String? normalizedE164;
  final PhoneValidationError? error;

  bool get isValid => normalizedE164 != null && error == null;
}

/// Pure rule-based validator and normalizer for Pakistani mobile numbers.
///
/// Accepts `3XXXXXXXXX` or `03XXXXXXXXX` and normalizes to `+923XXXXXXXXX`.
abstract final class PakistanPhoneValidator {
  static PhoneValidationResult validateAndNormalize(String rawInput) {
    final digitsOnly = rawInput.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const PhoneValidationResult.invalid(PhoneValidationError.empty);
    }

    final localPart = digitsOnly.startsWith('0')
        ? digitsOnly.substring(1)
        : digitsOnly;

    if (localPart.isEmpty || !localPart.startsWith('3')) {
      return const PhoneValidationResult.invalid(
        PhoneValidationError.invalidPrefix,
      );
    }

    if (localPart.length < 10) {
      return const PhoneValidationResult.invalid(
        PhoneValidationError.tooShort,
      );
    }

    if (localPart.length > 10) {
      return const PhoneValidationResult.invalid(
        PhoneValidationError.tooLong,
      );
    }

    return PhoneValidationResult.valid('+92$localPart');
  }
}
