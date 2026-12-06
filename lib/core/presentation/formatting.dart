import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../di/bloc_factory.dart';
import '../format/date_format.dart';
import '../format/money_format.dart';
import '../time/local_date.dart';

/// Formatters for the current locale, cached per locale, and today's date
/// from the app's clock (fixed in tests).
extension FormattingContext on BuildContext {
  String get localeName => Localizations.localeOf(this).toLanguageTag();

  MoneyFormat get money =>
      _money.putIfAbsent(localeName, () => MoneyFormat(localeName));

  LedgerDateFormat get dates =>
      _dates.putIfAbsent(localeName, () => LedgerDateFormat(localeName));

  LocalDate get today =>
      LocalDate.fromDateTime(read<BlocFactory>().clock.now());
}

final _money = <String, MoneyFormat>{};
final _dates = <String, LedgerDateFormat>{};
