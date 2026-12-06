import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

import '../domain/device_auth.dart';

/// [DeviceAuth] with the `local_auth` plugin. Biometrics are tried first;
/// the device passcode is always allowed as a fallback, so the lock also
/// works without biometrics.
class LocalAuthDeviceAuth implements DeviceAuth {
  LocalAuthDeviceAuth([LocalAuthentication? auth, this.isWeb = kIsWeb])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// `local_auth` has no web implementation.
  final bool isWeb;

  @override
  Future<bool> isAvailable() async {
    if (isWeb) return false;
    try {
      return await _auth.isDeviceSupported();
    } on Exception {
      return false;
    }
  }

  @override
  Future<UnlockResult> authenticate({
    required String reason,
    required String title,
    required String cancelLabel,
  }) async {
    if (isWeb) return UnlockResult.unavailable;
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        authMessages: [
          AndroidAuthMessages(signInTitle: title, cancelButton: cancelLabel),
          IOSAuthMessages(cancelButton: cancelLabel),
        ],
        // The prompt survives a short trip to the background (a
        // notification, for example) instead of failing.
        persistAcrossBackgrounding: true,
      );
      return ok ? UnlockResult.success : UnlockResult.failed;
    } on LocalAuthException catch (e) {
      return resultOf(e.code);
    }
  }

  @visibleForTesting
  static UnlockResult resultOf(LocalAuthExceptionCode code) => switch (code) {
    LocalAuthExceptionCode.userCanceled ||
    LocalAuthExceptionCode.systemCanceled ||
    LocalAuthExceptionCode.timeout ||
    LocalAuthExceptionCode.authInProgress ||
    LocalAuthExceptionCode.userRequestedFallback => UnlockResult.canceled,
    LocalAuthExceptionCode.temporaryLockout ||
    LocalAuthExceptionCode.biometricLockout => UnlockResult.lockedOut,
    // Only a missing passcode makes the lock impossible: without
    // biometrics, the passcode still works.
    LocalAuthExceptionCode.noCredentialsSet => UnlockResult.unavailable,
    _ => UnlockResult.failed,
  };
}
