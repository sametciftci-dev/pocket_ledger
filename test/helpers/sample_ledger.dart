import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';

import 'fixtures.dart';
import 'test_app.dart';

/// A small, known ledger for bloc tests (today is 2026-12-06):
///
/// - accounts `eur` (Card, EUR, opening 100.00) and `usd` (Travel, USD)
/// - categories `food` (expense, limit 200 EUR in December), `fun`
///   (expense) and `pay` (income)
/// - December: pay +1000.00 on the 1st, food 50.00 on the 3rd ("Market"),
///   food 30.00 on the 5th, fun 11.00 USD on the 5th ("Cinema")
/// - November: food 80.00 on the 20th
Future<void> seedSample(TestApp app) async {
  T ok<T>(Result<T> r) => (r as Ok<T>).value;
  ok(await app.accounts.save(account('eur', name: 'Card', opening: 10000)));
  ok(
    await app.accounts.save(
      account('usd', name: 'Travel', currency: Currency.usd),
    ),
  );
  ok(await app.categories.save(category('food', name: 'Food')));
  ok(
    await app.categories.save(
      category('fun', name: 'Fun', icon: 'entertainment', colorIndex: 3),
    ),
  );
  ok(
    await app.categories.save(
      category(
        'pay',
        name: 'Pay',
        kind: EntryKind.income,
        icon: 'salary',
        colorIndex: 1,
      ),
    ),
  );
  for (final t in [
    tx(
      'pay1',
      accountId: 'eur',
      categoryId: 'pay',
      kind: EntryKind.income,
      minor: 100000,
      date: LocalDate(2026, 12, 1),
    ),
    tx(
      'food1',
      accountId: 'eur',
      categoryId: 'food',
      minor: 5000,
      date: LocalDate(2026, 12, 3),
      note: 'Market',
    ),
    tx(
      'food2',
      accountId: 'eur',
      categoryId: 'food',
      minor: 3000,
      date: LocalDate(2026, 12, 5),
    ),
    tx(
      'fun1',
      accountId: 'usd',
      categoryId: 'fun',
      minor: 1100,
      currency: Currency.usd,
      date: LocalDate(2026, 12, 5),
      note: 'Cinema',
    ),
    tx(
      'food0',
      accountId: 'eur',
      categoryId: 'food',
      minor: 8000,
      date: LocalDate(2026, 11, 20),
    ),
  ]) {
    ok(await app.transactions.save(t));
  }
  ok(
    await app.budgets.setLimit(
      'food',
      YearMonth(2026, 12),
      Money.major(200, Currency.eur),
    ),
  );
}
