import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/features/rates/data/cached_exchange_rate_repository.dart';
import 'package:pocket_ledger/features/rates/data/frankfurter_client.dart';

import '../../../helpers/database.dart';

const body = '''
{"amount":1.0,"base":"EUR","date":"2026-12-04",
 "rates":{"USD":1.05,"GBP":0.83,"TRY":36.4,"JPY":160,"XAU":0.0004}}''';

void main() {
  group('FrankfurterClient', () {
    test('asks for every supported currency against the euro', () async {
      late Uri asked;
      final client = FrankfurterClient(
        MockClient((request) async {
          asked = request.url;
          return http.Response(body, 200);
        }),
      );

      final result = await client.latest();

      expect(asked.path, '/v1/latest');
      expect(asked.queryParameters['base'], 'EUR');
      expect(asked.queryParameters['symbols']!.split(','), hasLength(7));
      final rates = result.valueOrNull!;
      expect(rates.date, '2026-12-04');
      expect(rates.rates[Currency.usd], 1.05);
      expect(rates.rates[Currency.jpy], 160.0);
      expect(rates.rates[Currency.eur], 1.0);
      // Unsupported codes such as gold are skipped.
      expect(rates.rates, hasLength(5));
    });

    test('maps errors to NetworkFailure', () async {
      Future<Failure?> failWith(MockClientHandler handler) async =>
          (await FrankfurterClient(
            MockClient(handler),
            timeout: const Duration(milliseconds: 50),
          ).latest()).failureOrNull;

      expect(
        await failWith((_) async => http.Response('', 503)),
        const NetworkFailure(statusCode: 503),
      );
      expect(
        await failWith((_) async => http.Response('{"oops":1}', 200)),
        isA<NetworkFailure>().having((f) => f.statusCode, 'status', 200),
      );
      expect(
        await failWith((_) async => throw http.ClientException('offline')),
        isA<NetworkFailure>(),
      );
      expect(
        await failWith((_) => Completer<http.Response>().future),
        isA<NetworkFailure>().having(
          (f) => f.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      );
    });
  });

  group('CachedExchangeRateRepository', () {
    late FakeClock clock;
    late AppDatabase db;
    late int calls;
    late http.Response Function() respond;

    CachedExchangeRateRepository repo() => CachedExchangeRateRepository(
      db,
      FrankfurterClient(
        MockClient((_) async {
          calls++;
          return respond();
        }),
      ),
    );

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 12, 6, 9));
      db = testDatabase(clock);
      calls = 0;
      respond = () => http.Response(body, 200);
    });
    tearDown(() => db.close());

    test('fetches once, then serves the cache while fresh', () async {
      final r = repo();
      final first = (await r.latest()).valueOrNull!;
      clock.advance(const Duration(hours: 11));
      final second = (await r.latest()).valueOrNull!;

      expect(calls, 1);
      expect(second, first);
      expect(second.isStale, isFalse);
      expect(await db.select(db.exchangeRateCache).get(), hasLength(5));
    });

    test('refreshes after 12 hours or when forced', () async {
      final r = repo();
      await r.latest();
      await r.latest(forceRefresh: true);
      expect(calls, 2);
      clock.advance(const Duration(hours: 12));
      await r.latest();
      expect(calls, 3);
    });

    test('falls back to stale cache when offline', () async {
      final r = repo();
      await r.latest();
      clock.advance(const Duration(days: 2));
      respond = () => throw http.ClientException('offline');

      final rates = (await r.latest()).valueOrNull!;
      expect(rates.isStale, isTrue);
      expect(rates.date, '2026-12-04');
    });

    test('fails with nothing cached and no connection', () async {
      respond = () => throw http.ClientException('offline');
      expect((await repo().latest()).failureOrNull, isA<NetworkFailure>());
    });
  });
}
