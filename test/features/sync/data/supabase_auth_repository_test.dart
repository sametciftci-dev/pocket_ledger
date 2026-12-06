import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/features/sync/data/supabase_auth_repository.dart';
import 'package:pocket_ledger/features/sync/domain/auth_repository.dart';
import 'package:pocket_ledger/features/sync/domain/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

const _user = {
  'id': '11111111-1111-1111-1111-111111111111',
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': 'ada@example.com',
  'app_metadata': <String, Object?>{},
  'user_metadata': <String, Object?>{},
  'created_at': '2026-12-06T12:00:00Z',
};

Map<String, Object?> _session() => {
  'access_token': 'token',
  'token_type': 'bearer',
  'expires_in': 3600,
  'expires_at': 4102444800,
  'refresh_token': 'refresh',
  'user': _user,
};

void main() {
  SupabaseAuthRepository repoAnswering(
    http.Response Function(http.Request) answer,
  ) {
    final client = GoTrueClient(
      url: 'https://example.supabase.co/auth/v1',
      httpClient: MockClient((r) async => answer(r)),
      autoRefreshToken: false,
      asyncStorage: _MemoryStorage(),
    );
    addTearDown(client.dispose);
    return SupabaseAuthRepository(client);
  }

  // Current Supabase servers name their API version; errors then carry
  // their code in `code`.
  http.Response json(int status, Object body) => http.Response(
    jsonEncode(body),
    status,
    headers: {
      'content-type': 'application/json',
      'x-supabase-api-version': '2024-01-01',
    },
  );

  test('signs in and reports the user', () async {
    final repo = repoAnswering((r) {
      expect(r.url.path, '/auth/v1/token');
      expect(r.url.queryParameters['grant_type'], 'password');
      expect(jsonDecode(r.body), containsPair('email', 'ada@example.com'));
      return json(200, _session());
    });
    final users = <AuthUser?>[];
    final sub = repo.watchUser().listen(users.add);

    final result = await repo.signIn(
      email: ' ada@example.com ',
      password: 'secret-password',
    );

    const ada = AuthUser(
      id: '11111111-1111-1111-1111-111111111111',
      email: 'ada@example.com',
    );
    expect(result, const Ok(ada));
    expect(repo.currentUser, ada);
    await pumpEventQueue();
    expect(users, [null, ada]);
    await sub.cancel();
  });

  test('wrong password', () async {
    final repo = repoAnswering(
      (_) => json(400, {
        'code': 'invalid_credentials',
        'msg': 'Invalid login credentials',
      }),
    );
    expect(
      await repo.signIn(email: 'a@b.c', password: 'x'),
      const Err<AuthUser>(AuthFailure(AuthFailureReason.invalidCredentials)),
    );
  });

  test('sign-up waits for the confirmation email', () async {
    final repo = repoAnswering((_) => json(200, _user));
    expect(
      await repo.signUp(email: 'ada@example.com', password: 'long-password'),
      const Ok(SignUpOutcome.confirmationSent),
    );
  });

  test('sign-up signs in when no confirmation is needed', () async {
    final repo = repoAnswering((_) => json(200, _session()));
    expect(
      await repo.signUp(email: 'ada@example.com', password: 'long-password'),
      const Ok(SignUpOutcome.signedIn),
    );
  });

  test('no connection is a network failure', () async {
    final repo = repoAnswering(
      (_) => throw http.ClientException('Connection refused'),
    );
    expect(
      (await repo.signIn(email: 'a@b.c', password: 'x')).failureOrNull,
      isA<NetworkFailure>(),
    );
  });

  test('maps the server error codes', () {
    for (final (code, reason) in [
      ('email_not_confirmed', AuthFailureReason.emailNotConfirmed),
      ('user_already_exists', AuthFailureReason.emailTaken),
      ('weak_password', AuthFailureReason.weakPassword),
      ('email_address_invalid', AuthFailureReason.invalidEmail),
      ('session_expired', AuthFailureReason.sessionExpired),
      ('something_new', AuthFailureReason.unknown),
      (null, AuthFailureReason.unknown),
    ]) {
      expect(SupabaseAuthRepository.reasonOf(code), reason, reason: code);
    }
  });

  test('signs out', () async {
    final repo = repoAnswering((r) {
      if (r.url.path.endsWith('/token')) return json(200, _session());
      return http.Response('', 204);
    });
    await repo.signIn(email: 'ada@example.com', password: 'p');
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });
}

/// GoTrue keeps the PKCE code verifier here during sign-up.
class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);
}
