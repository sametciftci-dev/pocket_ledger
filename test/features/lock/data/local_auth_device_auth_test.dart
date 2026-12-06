import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocket_ledger/features/lock/data/local_auth_device_auth.dart';
import 'package:pocket_ledger/features/lock/domain/device_auth.dart';

class _MockLocalAuth extends Mock implements LocalAuthentication {}

void main() {
  late _MockLocalAuth plugin;
  late LocalAuthDeviceAuth auth;

  setUp(() {
    plugin = _MockLocalAuth();
    auth = LocalAuthDeviceAuth(plugin, false);
  });

  Future<UnlockResult> prompt(LocalAuthDeviceAuth a) =>
      a.authenticate(reason: 'Unlock', title: 'Locked', cancelLabel: 'Cancel');

  void answer(Future<bool> Function() result) => when(
    () => plugin.authenticate(
      localizedReason: any(named: 'localizedReason'),
      authMessages: any(named: 'authMessages'),
      persistAcrossBackgrounding: any(named: 'persistAcrossBackgrounding'),
    ),
  ).thenAnswer((_) => result());

  test('asks with the reason and allows the passcode', () async {
    answer(() async => true);
    expect(await prompt(auth), UnlockResult.success);
    final call = verify(
      () => plugin.authenticate(
        localizedReason: captureAny(named: 'localizedReason'),
        authMessages: any(named: 'authMessages'),
        persistAcrossBackgrounding: true,
      ),
    );
    expect(call.captured, ['Unlock']);
  });

  test('a face or finger not recognized is a failure', () async {
    answer(() async => false);
    expect(await prompt(auth), UnlockResult.failed);
  });

  test('maps the plugin errors', () async {
    answer(
      () => Future.error(
        const LocalAuthException(code: LocalAuthExceptionCode.userCanceled),
      ),
    );
    expect(await prompt(auth), UnlockResult.canceled);

    for (final (code, result) in [
      (LocalAuthExceptionCode.systemCanceled, UnlockResult.canceled),
      (LocalAuthExceptionCode.timeout, UnlockResult.canceled),
      (LocalAuthExceptionCode.temporaryLockout, UnlockResult.lockedOut),
      (LocalAuthExceptionCode.biometricLockout, UnlockResult.lockedOut),
      (LocalAuthExceptionCode.noCredentialsSet, UnlockResult.unavailable),
      // The passcode still works without biometrics.
      (LocalAuthExceptionCode.noBiometricsEnrolled, UnlockResult.failed),
      (LocalAuthExceptionCode.unknownError, UnlockResult.failed),
    ]) {
      expect(LocalAuthDeviceAuth.resultOf(code), result, reason: code.name);
    }
  });

  test('is available when the device supports it', () async {
    when(() => plugin.isDeviceSupported()).thenAnswer((_) async => true);
    expect(await auth.isAvailable(), isTrue);
    when(() => plugin.isDeviceSupported())
        .thenAnswer((_) => Future.error(Exception('no plugin')));
    expect(await auth.isAvailable(), isFalse);
  });

  test('is never available on the web', () async {
    final web = LocalAuthDeviceAuth(plugin, true);
    expect(await web.isAvailable(), isFalse);
    expect(await prompt(web), UnlockResult.unavailable);
    verifyZeroInteractions(plugin);
  });
}
