import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The secure store for the sync session: the iOS Keychain and the Android
/// Keystore. Readable after the device was first unlocked (so a sync can
/// run in the background), and never copied to another device by a backup.
const secureStorage = FlutterSecureStorage(
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);

/// Keeps the Supabase session (access and refresh token) in secure storage
/// instead of the plain preferences file `supabase_flutter` uses by
/// default. A refresh token lets anyone holding it act as the user, so it
/// is the one real secret on the device.
class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage({required this.key, this.storage = secureStorage});

  final String key;
  final FlutterSecureStorage storage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => storage.containsKey(key: key);

  @override
  Future<String?> accessToken() => storage.read(key: key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      storage.write(key: key, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => storage.delete(key: key);
}

/// Secure storage for the PKCE code verifier, used between starting a
/// sign-up and confirming it.
class SecurePkceStorage extends GotrueAsyncStorage {
  const SecurePkceStorage([this.storage = secureStorage]);

  final FlutterSecureStorage storage;

  @override
  Future<String?> getItem({required String key}) => storage.read(key: key);

  @override
  Future<void> setItem({required String key, required String value}) =>
      storage.write(key: key, value: value);

  @override
  Future<void> removeItem({required String key}) => storage.delete(key: key);
}
