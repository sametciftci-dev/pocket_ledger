import 'package:equatable/equatable.dart';

/// A calendar date without a time or time zone, such as the day a purchase
/// was made.
///
/// Transactions store this instead of a timestamp: a coffee bought on
/// 5 December stays on 5 December when the phone travels to another time
/// zone, and month filters are simple integer ranges.
final class LocalDate extends Equatable implements Comparable<LocalDate> {
  /// Throws an [ArgumentError] for a date that does not exist.
  LocalDate(this.year, this.month, this.day) {
    final check = DateTime.utc(year, month, day);
    if (check.year != year || check.month != month || check.day != day) {
      throw ArgumentError('Not a date: $year-$month-$day');
    }
  }

  /// The local calendar date of [time].
  factory LocalDate.fromDateTime(DateTime time) {
    final local = time.toLocal();
    return LocalDate(local.year, local.month, local.day);
  }

  /// Reads the `yyyymmdd` form written by [toInt].
  factory LocalDate.fromInt(int value) =>
      LocalDate(value ~/ 10000, value ~/ 100 % 100, value % 100);

  /// Reads an ISO date such as `2026-12-04`.
  factory LocalDate.parseIso(String iso) =>
      LocalDate.fromInt(int.parse(iso.replaceAll('-', '')));

  final int year;
  final int month;
  final int day;

  /// `yyyymmdd`, for example 20261205. Sorts like the date itself.
  int toInt() => year * 10000 + month * 100 + day;

  YearMonth get yearMonth => YearMonth(year, month);

  LocalDate addDays(int days) {
    final d = DateTime.utc(year, month, day + days);
    return LocalDate(d.year, d.month, d.day);
  }

  /// Midnight at the start of this date, in local time.
  DateTime toDateTime() => DateTime(year, month, day);

  @override
  int compareTo(LocalDate other) => toInt().compareTo(other.toInt());

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  List<Object?> get props => [year, month, day];

  @override
  String toString() =>
      '$year-${'$month'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')}';
}

/// A month of a year, the unit of budgets and monthly reports.
final class YearMonth extends Equatable implements Comparable<YearMonth> {
  /// Normalizes [month], so `YearMonth(2026, 13)` is January 2027.
  factory YearMonth(int year, int month) {
    final total = year * 12 + month - 1;
    return YearMonth._(total ~/ 12, total % 12 + 1);
  }

  const YearMonth._(this.year, this.month);

  factory YearMonth.of(DateTime time) {
    final local = time.toLocal();
    return YearMonth(local.year, local.month);
  }

  /// Reads the `yyyymm` form written by [toInt].
  factory YearMonth.fromInt(int value) => YearMonth(value ~/ 100, value % 100);

  final int year;
  final int month;

  /// `yyyymm`, for example 202612.
  int toInt() => year * 100 + month;

  LocalDate get firstDay => LocalDate(year, month, 1);
  LocalDate get lastDay => LocalDate(year, month, daysInMonth);

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  YearMonth get previous => YearMonth(year, month - 1);
  YearMonth get next => YearMonth(year, month + 1);
  YearMonth addMonths(int months) => YearMonth(year, month + months);

  bool contains(LocalDate date) => date.year == year && date.month == month;

  @override
  int compareTo(YearMonth other) => toInt().compareTo(other.toInt());

  @override
  List<Object?> get props => [year, month];

  @override
  String toString() => '$year-${'$month'.padLeft(2, '0')}';
}
