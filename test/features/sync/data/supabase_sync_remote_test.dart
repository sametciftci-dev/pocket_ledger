import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_ledger/features/sync/data/supabase_sync_remote.dart';
import 'package:pocket_ledger/features/sync/domain/sync_remote.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late List<http.Request> requests;

  SupabaseSyncRemote remoteAnswering(
    http.Response Function(http.Request) answer, {
    Duration timeout = const Duration(seconds: 20),
  }) {
    requests = [];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((r) async {
        requests.add(r);
        final response = answer(r);
        // postgrest reads the request back from the response.
        return http.Response(
          response.body,
          response.statusCode,
          headers: response.headers,
          request: r,
        );
      }),
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      postgrestOptions: const PostgrestClientOptions(),
    );
    addTearDown(client.dispose);
    return SupabaseSyncRemote(client, timeout: timeout);
  }

  test('push upserts by id', () async {
    final remote = remoteAnswering((_) => http.Response('', 201));
    await remote.push('accounts', [
      {'id': 'a1', 'name': 'Card', 'updated_at': 5},
    ]);

    final r = requests.single;
    expect(r.method, 'POST');
    expect(r.url.path, '/rest/v1/accounts');
    expect(r.url.queryParameters['on_conflict'], 'id');
    expect(r.headers['Prefer'], contains('resolution=merge-duplicates'));
    expect(jsonDecode(r.body), [
      {'id': 'a1', 'name': 'Card', 'updated_at': 5},
    ]);
  });

  test('pull asks for rows after a seq, in seq order, one page', () async {
    final remote = remoteAnswering(
      (_) => http.Response(
        jsonEncode([
          {'id': 'a1', 'seq': 8},
        ]),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    final rows = await remote.pull('accounts', afterSeq: 7, limit: 50);

    expect(rows, [
      {'id': 'a1', 'seq': 8},
    ]);
    final q = requests.single.url.queryParameters;
    expect(q['seq'], 'gt.7');
    expect(q['order'], startsWith('seq.asc'));
    expect(q['limit'], '50');
  });

  group('errors', () {
    Future<SyncErrorKind> kindFor(http.Response response) async {
      final remote = remoteAnswering((_) => response);
      try {
        await remote.pull('accounts', afterSeq: 0, limit: 1);
      } on SyncException catch (e) {
        return e.kind;
      }
      fail('no error');
    }

    http.Response error(int status, String code) => http.Response(
      jsonEncode({'code': code, 'message': 'm'}),
      status,
      headers: {'content-type': 'application/json'},
    );

    test('an expired token means signing in again', () async {
      expect(await kindFor(error(401, 'PGRST301')), SyncErrorKind.unauthorized);
      expect(await kindFor(error(403, '42501')), SyncErrorKind.unauthorized);
    });

    test('a broken check is a rejected request', () async {
      expect(await kindFor(error(400, '23514')), SyncErrorKind.rejected);
    });

    test('no connection is a network error', () async {
      final remote = remoteAnswering(
        (_) => throw http.ClientException('Connection refused'),
      );
      await expectLater(
        remote.pull('accounts', afterSeq: 0, limit: 1),
        throwsA(
          isA<SyncException>().having(
            (e) => e.kind,
            'kind',
            SyncErrorKind.network,
          ),
        ),
      );
    });
  });
}
