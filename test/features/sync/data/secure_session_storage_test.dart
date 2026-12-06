import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/features/sync/data/secure_session_storage.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('keeps the session in secure storage', () async {
    const storage = SecureSessionStorage(key: 'sb-test-auth-token');
    await storage.initialize();
    expect(await storage.hasAccessToken(), isFalse);

    await storage.persistSession('{"access_token":"a"}');
    expect(await storage.hasAccessToken(), isTrue);
    expect(await storage.accessToken(), '{"access_token":"a"}');
    expect(
      await secureStorage.read(key: 'sb-test-auth-token'),
      '{"access_token":"a"}',
    );

    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), isFalse);
  });

  test('keeps the PKCE verifier in secure storage', () async {
    const storage = SecurePkceStorage();
    await storage.setItem(key: 'verifier', value: 'v1');
    expect(await storage.getItem(key: 'verifier'), 'v1');
    await storage.removeItem(key: 'verifier');
    expect(await storage.getItem(key: 'verifier'), isNull);
  });
}
