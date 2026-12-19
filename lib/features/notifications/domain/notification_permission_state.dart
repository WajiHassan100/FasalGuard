/// Runtime Android 13+ notification permission state.
enum NotificationPermissionState {
  notAsked,
  granted,
  denied,
  permanentlyDenied,
}

extension NotificationPermissionStateX on NotificationPermissionState {
  bool get isGranted => this == NotificationPermissionState.granted;

  bool get isDeniedOrBlocked =>
      this == NotificationPermissionState.denied ||
      this == NotificationPermissionState.permanentlyDenied;

  bool get canPromptInApp =>
      this == NotificationPermissionState.notAsked ||
      this == NotificationPermissionState.denied;

  bool get requiresSettingsRedirect =>
      this == NotificationPermissionState.permanentlyDenied;
}
