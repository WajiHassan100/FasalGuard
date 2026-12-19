import 'package:flutter/foundation.dart';

/// Current authentication tier of the active Firebase session.
enum AccountLinkStatus { anonymous, google }

/// Privacy-safe account state exposed to UI and providers.
///
/// Never stores raw emails, tokens, display names, or persists the UID.
@immutable
class AuthAccountState {
  const AuthAccountState({
    required this.status,
    this.uid,
    this.maskedEmail,
  });

  const AuthAccountState.anonymous({String? uid})
    : this(status: AccountLinkStatus.anonymous, uid: uid);

  final AccountLinkStatus status;

  /// In-memory Firebase UID used only for provider scoping; never log or save.
  final String? uid;

  /// Masked Google email (e.g. `w***@gmail.com`) shown only on `/account`.
  final String? maskedEmail;

  bool get isGoogleLinked => status == AccountLinkStatus.google;
  bool get isAnonymous => status == AccountLinkStatus.anonymous;

  /// Masks an email address as `<first>***@<domain>` (returns null if invalid).
  static String? maskEmail(String? rawEmail) {
    if (rawEmail == null) return null;
    final trimmed = rawEmail.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || atIndex >= trimmed.length - 1) {
      return null;
    }
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex + 1);
    if (domain.isEmpty) return null;
    return '${local[0]}***@$domain';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthAccountState &&
          status == other.status &&
          uid == other.uid &&
          maskedEmail == other.maskedEmail;

  @override
  int get hashCode => Object.hash(status, uid, maskedEmail);

  @override
  String toString() => 'AuthAccountState(status: ${status.name})';
}

/// Opaque in-memory carrier holding a verified Google AuthCredential across the
/// "switch account?" confirmation step without ever exposing raw tokens.
class PendingGoogleCredential {
  const PendingGoogleCredential(this.rawCredential);

  final Object? rawCredential;

  @override
  String toString() => 'PendingGoogleCredential()';
}

/// Typed outcome for linking the active anonymous user to Google.
sealed class GoogleLinkResult {
  const GoogleLinkResult();
}

final class GoogleLinkSuccess extends GoogleLinkResult {
  const GoogleLinkSuccess(this.account);
  final AuthAccountState account;
}

final class GoogleLinkCancelled extends GoogleLinkResult {
  const GoogleLinkCancelled();
}

final class GoogleLinkNetworkError extends GoogleLinkResult {
  const GoogleLinkNetworkError();
}

final class GoogleLinkPlayServicesUnavailable extends GoogleLinkResult {
  const GoogleLinkPlayServicesUnavailable();
}

final class GoogleLinkAlreadyInUse extends GoogleLinkResult {
  const GoogleLinkAlreadyInUse(this.pendingCredential);
  final PendingGoogleCredential pendingCredential;
}

final class GoogleLinkUnknownError extends GoogleLinkResult {
  const GoogleLinkUnknownError();
}

/// Typed outcome for switching to an existing Google-linked Firebase account.
sealed class GoogleSignInSwitchResult {
  const GoogleSignInSwitchResult();
}

final class GoogleSwitchSuccess extends GoogleSignInSwitchResult {
  const GoogleSwitchSuccess(this.account);
  final AuthAccountState account;
}

final class GoogleSwitchCancelled extends GoogleSignInSwitchResult {
  const GoogleSwitchCancelled();
}

final class GoogleSwitchNetworkError extends GoogleSignInSwitchResult {
  const GoogleSwitchNetworkError();
}

final class GoogleSwitchPlayServicesUnavailable extends GoogleSignInSwitchResult {
  const GoogleSwitchPlayServicesUnavailable();
}

final class GoogleSwitchUnknownError extends GoogleSignInSwitchResult {
  const GoogleSwitchUnknownError();
}

/// Typed outcome for signing out to a fresh anonymous session.
sealed class SignOutResult {
  const SignOutResult();
}

final class SignOutSuccess extends SignOutResult {
  const SignOutSuccess(this.account);
  final AuthAccountState account;
}

final class SignOutNetworkError extends SignOutResult {
  const SignOutNetworkError();
}

final class SignOutUnknownError extends SignOutResult {
  const SignOutUnknownError();
}

/// Lightweight summary of unsaved data in the current anonymous session shown
/// before switching into a different Google account.
@immutable
class AnonymousSessionDataSummary {
  const AnonymousSessionDataSummary({
    required this.cartCount,
    required this.taskCount,
    required this.alertCount,
    required this.orderCount,
    required this.scanCount,
  });

  final int cartCount;
  final int taskCount;
  final int alertCount;
  final int orderCount;
  final int scanCount;

  int get totalItems =>
      cartCount + taskCount + alertCount + orderCount + scanCount;

  bool get hasAnyData => totalItems > 0;
}
