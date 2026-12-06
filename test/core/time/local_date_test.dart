import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/time/clock.dart';
import 'package:pocket_ledger/core/time/local_date.dart';

void main() {
  group('LocalDate', () {
    test('round-trips through yyyymmdd', () {
      final d = LocalDate(2026, 2, 28);
      expect(d.toInt(), 20260228);
      expect(LocalDate.fromInt(20260228), d);
      expect('$d', '2026-02-28');
    });

    test('rejects dates that do not exist', () {
      expect(() => LocalDate(2026, 2, 29), throwsArgumentError);
      expect(() => LocalDate(2026, 13, 1), throwsArgumentError);
      expect(LocalDate(2028, 2, 29).day, 29);
    });

    test('adds days across months and years', () {
      expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2026, 3, 1).addDays(-1), LocalDate(2026, 2, 28));
    });

    test('compares', () {
      final a = LocalDate(2026, 1, 5);
      final b = LocalDate(2026, 1, 6);
      expect(a.isBefore(b), isTrue);
      expect(b.isAfter(a), isTrue);
      expect(a.compareTo(a), 0);
    });

    test('uses the local calendar day of a timestamp', () {
      final t = DateTime(2026, 12, 6, 23, 59);
      expect(LocalDate.fromDateTime(t), LocalDate(2026, 12, 6));
      expect(LocalDate(2026, 12, 6).toDateTime(), DateTime(2026, 12, 6));
      expect(LocalDate(2026, 12, 6).yearMonth, YearMonth(2026, 12));
    });
  });

  group('YearMonth', () {
    test('normalizes and steps', () {
      expect(YearMonth(2026, 13), YearMonth(2027, 1));
      expect(YearMonth(2026, 0), YearMonth(2025, 12));
      expect(YearMonth(2026, 1).previous, YearMonth(2025, 12));
      expect(YearMonth(2026, 12).next, YearMonth(2027, 1));
      expect(YearMonth(2026, 3).addMonths(-5), YearMonth(2025, 10));
    });

    test('knows its days', () {
      expect(YearMonth(2026, 2).daysInMonth, 28);
      expect(YearMonth(2028, 2).daysInMonth, 29);
      expect(YearMonth(2026, 4).lastDay, LocalDate(2026, 4, 30));
      expect(YearMonth(2026, 4).firstDay, LocalDate(2026, 4, 1));
      expect(YearMonth(2026, 4).contains(LocalDate(2026, 4, 9)), isTrue);
      expect(YearMonth(2026, 4).contains(LocalDate(2026, 5, 1)), isFalse);
    });

    test('round-trips through yyyymm and compares', () {
      expect(YearMonth.fromInt(202612), YearMonth(2026, 12));
      expect(YearMonth(2026, 12).toInt(), 202612);
      expect(YearMonth.of(DateTime(2026, 7, 4)), YearMonth(2026, 7));
      expect(YearMonth(2026, 1).compareTo(YearMonth(2025, 12)), 1);
      expect('${YearMonth(2026, 3)}', '2026-03');
    });
  });

  test('FakeClock moves only when told', () {
    final clock = FakeClock(DateTime.utc(2026));
    expect(clock.now(), DateTime.utc(2026));
    clock.advance(const Duration(hours: 1));
    expect(clock.now(), DateTime.utc(2026, 1, 1, 1));
    clock.set(DateTime.utc(2027));
    expect(clock.now(), DateTime.utc(2027));
    expect(const SystemClock().now().isUtc, isTrue);
  });
}
