import 'package:intl/intl.dart';

import '../time/local_date.dart';

/// Dates in the user's language.
class LedgerDateFormat {
  LedgerDateFormat(this.locale)
    : _month = DateFormat.yMMMM(locale),
      _monthShort = DateFormat.MMM(locale),
      _day = DateFormat.MMMEd(locale),
      _date = DateFormat.yMMMd(locale),
      _dateTime = DateFormat.yMMMd(locale).add_jm();

  final String locale;
  final DateFormat _month;
  final DateFormat _monthShort;
  final DateFormat _day;
  final DateFormat _date;
  final DateFormat _dateTime;

  /// "December 2026".
  String month(YearMonth m) => _month.format(DateTime(m.year, m.month));

  /// "Dec", for chart labels.
  String monthShort(YearMonth m) =>
      _monthShort.format(DateTime(m.year, m.month));

  /// "Sat, Dec 5", for list headers.
  String day(LocalDate d) => _day.format(d.toDateTime());

  /// "Dec 5, 2026".
  String date(LocalDate d) => _date.format(d.toDateTime());

  /// "Dec 5, 2026, 9:41 AM", in the device's time zone.
  String dateTime(DateTime t) => _dateTime.format(t.toLocal());
}
