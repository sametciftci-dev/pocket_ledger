import '../../../core/error/result.dart';
import '../../../core/money/exchange_rates.dart';

abstract interface class ExchangeRateRepository {
  /// The latest rates. Fresh rates come from the cache; older ones are
  /// fetched. If fetching fails, cached rates are returned marked stale;
  /// with nothing cached the result is a [NetworkFailure].
  Future<Result<ExchangeRates>> latest({bool forceRefresh = false});
}
