import '../../../core/database/app_database.dart';
import '../../../core/error/result.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/exchange_rates.dart';
import '../domain/exchange_rate_repository.dart';
import 'frankfurter_client.dart';

/// Rates from the network, cached in the database so the app can convert
/// offline. The ECB publishes once per working day, so cached rates are
/// used for [maxAge] before asking again.
class CachedExchangeRateRepository implements ExchangeRateRepository {
  CachedExchangeRateRepository(
    this._db,
    this._client, {
    this.maxAge = const Duration(hours: 12),
  });

  final AppDatabase _db;

  final FrankfurterClient _client;
  final Duration maxAge;

  @override
  Future<Result<ExchangeRates>> latest({bool forceRefresh = false}) =>
      _db.guard(() async {
        final rows = await _db.select(_db.exchangeRateCache).get();
        final cached = rows.isEmpty ? null : _fromRows(rows);
        final fetchedAt = rows.isEmpty
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                rows.first.fetchedAt,
                isUtc: true,
              );
        final fresh =
            fetchedAt != null && _db.clock.now().difference(fetchedAt) < maxAge;
        if (cached != null && fresh && !forceRefresh) return Ok(cached);

        switch (await _client.latest()) {
          case Ok(:final value):
            await _store(value);
            return Ok(value);
          case Err(:final failure):
            return cached != null ? Ok(cached.asStale()) : Err(failure);
        }
      });

  Future<void> _store(ExchangeRates rates) => _db.transaction(() async {
    final now = _db.nowMs();
    await _db.delete(_db.exchangeRateCache).go();
    await _db.batch(
      (b) => b.insertAll(_db.exchangeRateCache, [
        for (final MapEntry(:key, :value) in rates.rates.entries)
          ExchangeRateCacheCompanion.insert(
            currency: key.code,
            rate: value,
            date: rates.date,
            fetchedAt: now,
          ),
      ]),
    );
  });

  static ExchangeRates _fromRows(List<RateRow> rows) => ExchangeRates(
    base: Currency.eur,
    date: rows.first.date,
    rates: {for (final r in rows) Currency.fromCode(r.currency): r.rate},
  );
}
