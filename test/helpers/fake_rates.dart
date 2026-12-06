import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/exchange_rates.dart';
import 'package:pocket_ledger/features/rates/domain/exchange_rate_repository.dart';

/// Fixed rates: 1 EUR = 1.10 USD, 0.85 GBP. With [available] false it
/// behaves like an offline first start.
class FakeRates implements ExchangeRateRepository {
  FakeRates({this.available = true, this.stale = false});

  bool available;
  bool stale;

  static final rates = ExchangeRates(
    base: Currency.eur,
    date: '2026-12-04',
    rates: const {Currency.usd: 1.10, Currency.gbp: 0.85},
  );

  @override
  Future<Result<ExchangeRates>> latest({bool forceRefresh = false}) async {
    if (!available) return const Err(NetworkFailure());
    return Ok(stale ? rates.asStale() : rates);
  }
}
