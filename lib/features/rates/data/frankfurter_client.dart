import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/exchange_rates.dart';

/// Reads European Central Bank reference rates from the Frankfurter API,
/// which is free and needs no key.
class FrankfurterClient {
  FrankfurterClient(
    this._http, {
    this.baseUrl = 'https://api.frankfurter.dev/v1',
    this.timeout = const Duration(seconds: 10),
  });

  final http.Client _http;
  final String baseUrl;
  final Duration timeout;

  /// The latest rates against the euro for every supported currency.
  Future<Result<ExchangeRates>> latest() async {
    final symbols = [
      for (final c in Currency.values)
        if (c != Currency.eur) c.code,
    ].join(',');
    final uri = Uri.parse('$baseUrl/latest?base=EUR&symbols=$symbols');
    try {
      final response = await _http.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        return Err(NetworkFailure(statusCode: response.statusCode));
      }
      return Ok(parse(response.body));
    } on FormatException catch (e) {
      return Err(NetworkFailure(statusCode: 200, cause: e));
    } on TimeoutException catch (e) {
      return Err(NetworkFailure(cause: e));
    } on http.ClientException catch (e) {
      return Err(NetworkFailure(cause: e));
    }
  }

  /// Parses a response body. Unknown currencies are skipped.
  ///
  /// Throws a [FormatException] if the body is not the expected shape.
  static ExchangeRates parse(String body) {
    final json = jsonDecode(body);
    if (json case {
      'base': 'EUR',
      'date': final String date,
      'rates': final Map<String, Object?> rates,
    }) {
      final supported = {for (final c in Currency.values) c.code: c};
      return ExchangeRates(
        base: Currency.eur,
        date: date,
        rates: {
          for (final MapEntry(:key, :value) in rates.entries)
            if (supported[key] case final currency? when value is num)
              currency: value.toDouble(),
        },
      );
    }
    throw FormatException('Unexpected exchange rate response', body);
  }
}
