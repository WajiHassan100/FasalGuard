import 'package:flutter/foundation.dart';

/// Persisted local demo authentication session for a farmer.
@immutable
class AuthSession {
  const AuthSession({
    required this.phoneE164,
    required this.loggedIn,
    this.loggedInAt,
  });

  const AuthSession.loggedOut()
      : phoneE164 = '',
        loggedIn = false,
        loggedInAt = null;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final loggedInAtRaw = json['loggedInAt'] as String?;
    return AuthSession(
      phoneE164: json['phoneE164'] as String? ?? '',
      loggedIn: json['loggedIn'] as bool? ?? false,
      loggedInAt: loggedInAtRaw == null ? null : DateTime.tryParse(loggedInAtRaw),
    );
  }

  final String phoneE164;
  final bool loggedIn;
  final DateTime? loggedInAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'phoneE164': phoneE164,
      'loggedIn': loggedIn,
      'loggedInAt': loggedInAt?.toIso8601String(),
    };
  }
}
