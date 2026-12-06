import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pocket_ledger/core/format/date_format.dart';
import 'package:pocket_ledger/core/time/local_date.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  test('formats months and days in the language of the locale', () {
    final en = LedgerDateFormat('en');
    final de = LedgerDateFormat('de');
    final day = LocalDate(2026, 12, 5);

    expect(en.month(YearMonth(2026, 12)), 'December 2026');
    expect(de.month(YearMonth(2026, 12)), 'Dezember 2026');
    expect(en.monthShort(YearMonth(2026, 12)), 'Dec');
    expect(en.day(day), 'Sat, Dec 5');
    expect(en.date(day), 'Dec 5, 2026');
    expect(de.date(day), '5. Dez. 2026');
  });
}
