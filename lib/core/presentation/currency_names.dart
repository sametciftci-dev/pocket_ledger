import '../../l10n/app_localizations.dart';
import '../money/currency.dart';

/// The currency's name in the app's language, for lists and screen
/// readers ("Euro" instead of "E, U, R").
String currencyName(AppLocalizations l10n, Currency c) => switch (c) {
  Currency.eur => l10n.currencyEur,
  Currency.usd => l10n.currencyUsd,
  Currency.gbp => l10n.currencyGbp,
  Currency.chf => l10n.currencyChf,
  Currency.try_ => l10n.currencyTry,
  Currency.pln => l10n.currencyPln,
  Currency.sek => l10n.currencySek,
  Currency.jpy => l10n.currencyJpy,
};
