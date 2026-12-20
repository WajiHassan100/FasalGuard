import 'package:flutter/foundation.dart';

/// How the user completed FasalGuard's onboarding sign-in step.
enum AuthSessionMethod {
  guest('guest'),
  google('google'),
  phone('phone');

  const AuthSessionMethod(this.id);

  final String id;

  static AuthSessionMethod fromId(String? raw, {String phoneE164 = ''}) {
    for (final value in values) {
      if (value.id == raw) return value;
    }
    if (phoneE164.trim().isNotEmpty) return AuthSessionMethod.phone;
    return AuthSessionMethod.guest;
  }
}

/// Persisted local onboarding and optional delivery contact session.
@immutable
class AuthSession {
  const AuthSession({
    required this.phoneE164,
    required this.loggedIn,
    this.loggedInAt,
    this.method = AuthSessionMethod.guest,
  });

  const AuthSession.loggedOut()
      : phoneE164 = '',
        loggedIn = false,
        loggedInAt = null,
        method = AuthSessionMethod.guest;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final phoneE164 = json['phoneE164'] as String? ?? '';
    final loggedInAtRaw = json['loggedInAt'] as String?;
    return AuthSession(
      phoneE164: phoneE164,
      loggedIn: json['loggedIn'] as bool? ?? false,
      loggedInAt: loggedInAtRaw == null ? null : DateTime.tryParse(loggedInAtRaw),
      method: AuthSessionMethod.fromId(
        json['method'] as String?,
        phoneE164: phoneE164,
      ),
    );
  }

  final String phoneE164;
  final bool loggedIn;
  final DateTime? loggedInAt;
  final AuthSessionMethod method;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'phoneE164': phoneE164,
      'loggedIn': loggedIn,
      'loggedInAt': loggedInAt?.toIso8601String(),
      'method': method.id,
    };
  }
}
