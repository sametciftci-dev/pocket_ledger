/// How an unlock attempt ended.
enum UnlockResult {
  success,

  /// The face or finger was not recognized. The user can try again.
  failed,

  /// The user or the system closed the prompt.
  canceled,

  /// Too many attempts; the device asks to wait or to use the passcode.
  lockedOut,

  /// The device has no passcode, biometrics or prompt to show, so the app
  /// lock cannot work here.
  unavailable,
}

/// The device's own authentication: Face ID, Touch ID, fingerprint, or the
/// device passcode as a fallback.
abstract interface class DeviceAuth {
  /// Whether this device can authenticate the user (a passcode or
  /// biometrics are set up). False on the web.
  Future<bool> isAvailable();

  /// Shows the system prompt with [reason]; [cancelLabel] and [title] name
  /// the buttons and title where the platform lets the app set them.
  Future<UnlockResult> authenticate({
    required String reason,
    required String title,
    required String cancelLabel,
  });
}
