import 'dart:math';

import '../../features/accounts/domain/account.dart';
import '../../features/accounts/domain/account_repository.dart';
import '../../features/budget/domain/budget_repository.dart';
import '../../features/categories/domain/category.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../../l10n/app_localizations.dart';
import '../database/app_database.dart';
import '../error/result.dart';
import '../ids/id_generator.dart';
import '../money/currency.dart';
import '../money/money.dart';
import '../time/clock.dart';
import '../time/local_date.dart';

/// Names for the sample data, so they can be given in the user's language.
class DemoNames {
  const DemoNames({
    this.categories = const {
      'groceries': 'Groceries',
      'eating_out': 'Eating out',
      'transport': 'Transport',
      'housing': 'Rent',
      'utilities': 'Utilities',
      'shopping': 'Shopping',
      'health': 'Health',
      'entertainment': 'Entertainment',
      'salary': 'Salary',
      'side_income': 'Side income',
    },
    this.wallet = 'Wallet',
    this.debitCard = 'Debit card',
    this.travelCard = 'Travel card',
    this.salaryNote = 'Monthly salary',
    this.passNote = 'Monthly pass',
    this.streamingNote = 'Streaming',
  });

  /// The names in the language of [l10n].
  factory DemoNames.of(AppLocalizations l10n) => DemoNames(
    categories: {
      'groceries': l10n.demoGroceries,
      'eating_out': l10n.demoEatingOut,
      'transport': l10n.demoTransport,
      'housing': l10n.demoHousing,
      'utilities': l10n.demoUtilities,
      'shopping': l10n.demoShopping,
      'health': l10n.demoHealth,
      'entertainment': l10n.demoEntertainment,
      'salary': l10n.demoSalary,
      'side_income': l10n.demoSideIncome,
    },
    wallet: l10n.demoWallet,
    debitCard: l10n.demoDebitCard,
    travelCard: l10n.demoTravelCard,
    salaryNote: l10n.demoNoteSalary,
    passNote: l10n.demoNotePass,
    streamingNote: l10n.demoNoteStreaming,
  );

  /// Category name by icon key.
  final Map<String, String> categories;
  final String wallet;
  final String debitCard;
  final String travelCard;
  final String salaryNote;
  final String passNote;
  final String streamingNote;
}

/// Fills an empty database with six months of believable data for the
/// demo. Uses the repositories, so the data passes the same validation as
/// the user's own. The same seed gives the same data.
///
/// Sample data must never sync. It is only written to the demo database
/// (see `AppConfig.databaseName`), and the outbox entries the repositories
/// make for it are removed at the end, so nothing is waiting to be sent.
class DemoSeeder {
  DemoSeeder({
    required this.database,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.ids,
    required this.clock,
    this.seed = 42,
  });

  final AppDatabase database;
  final AccountRepository accounts;
  final CategoryRepository categories;
  final TransactionRepository transactions;
  final BudgetRepository budgets;
  final IdGenerator ids;
  final Clock clock;
  final int seed;

  static const _expense = [
    'groceries',
    'eating_out',
    'transport',
    'housing',
    'utilities',
    'shopping',
    'health',
    'entertainment',
  ];
  static const _income = ['salary', 'side_income'];

  /// Seeds only if there are no accounts yet. Returns whether it seeded.
  Future<bool> seedIfEmpty({DemoNames names = const DemoNames()}) async {
    if ((await accounts.getAccounts()).isNotEmpty) return false;
    final random = Random(seed);

    final cat = <String, String>{};
    for (final (i, key) in [..._expense, ..._income].indexed) {
      final category = Category(
        id: ids.newId(),
        name: names.categories[key] ?? key,
        kind: _income.contains(key) ? EntryKind.income : EntryKind.expense,
        icon: key,
        colorIndex: i % 8,
      );
      _check(await categories.save(category));
      cat[key] = category.id;
    }

    Future<Account> account(
      String name,
      AccountType type,
      Currency currency,
      int opening,
    ) async => _check(
      await accounts.save(
        Account(
          id: ids.newId(),
          name: name,
          type: type,
          currency: currency,
          openingBalanceMinor: opening,
        ),
      ),
    );

    final wallet = await account(
      names.wallet,
      AccountType.cash,
      Currency.eur,
      25000,
    );
    final debit = await account(
      names.debitCard,
      AccountType.card,
      Currency.eur,
      245000,
    );
    final travel = await account(
      names.travelCard,
      AccountType.card,
      Currency.usd,
      30000,
    );

    final today = LocalDate.fromDateTime(clock.now());
    final thisMonth = today.yearMonth;

    Future<void> add(
      Account a,
      String category,
      int minor,
      LocalDate date, [
      String note = '',
    ]) async {
      if (date.isAfter(today)) return;
      _check(
        await transactions.save(
          Transaction(
            id: ids.newId(),
            accountId: a.id,
            categoryId: cat[category],
            kind: _income.contains(category)
                ? EntryKind.income
                : EntryKind.expense,
            amount: Money(minor, a.currency),
            date: date,
            note: note,
          ),
        ),
      );
    }

    int between(int min, int max) => min + random.nextInt(max - min + 1);
    LocalDate day(YearMonth m, int d) =>
        LocalDate(m.year, m.month, min(d, m.daysInMonth));

    // The wallet's opening balance is the cash on hand now, so it is only
    // used this month and does not run dry over six months.
    for (var back = 5; back >= 0; back--) {
      final m = thisMonth.addMonths(-back);
      await add(debit, 'salary', 320000, day(m, 1), names.salaryNote);
      await add(debit, 'housing', 115000, day(m, 3));
      await add(debit, 'utilities', between(11000, 16000), day(m, 8));
      if (random.nextBool()) {
        await add(debit, 'side_income', between(15000, 45000), day(m, 20));
      }
      for (var i = 0; i < between(6, 9); i++) {
        await add(
          back == 0 && random.nextInt(3) == 0 ? wallet : debit,
          'groceries',
          between(1500, 9000),
          day(m, between(1, 28)),
        );
      }
      for (var i = 0; i < between(3, 6); i++) {
        await add(
          back == 0 && random.nextBool() ? wallet : debit,
          'eating_out',
          between(1200, 4500),
          day(m, between(1, 28)),
        );
      }
      await add(debit, 'transport', 4900, day(m, 2), names.passNote);
      for (var i = 0; i < between(1, 3); i++) {
        await add(
          debit,
          'shopping',
          between(2000, 12000),
          day(m, between(5, 27)),
        );
      }
      if (random.nextInt(3) == 0) {
        await add(debit, 'health', between(1500, 6000), day(m, between(4, 25)));
      }
      await add(debit, 'entertainment', 1299, day(m, 15), names.streamingNote);
      if (back == 2) {
        // A trip abroad, paid with the dollar card.
        for (var i = 0; i < 5; i++) {
          await add(
            travel,
            i.isEven ? 'eating_out' : 'transport',
            between(1500, 6000),
            day(m, 10 + i),
          );
        }
      }
    }

    for (final m in [thisMonth.previous, thisMonth]) {
      for (final (key, major) in [
        ('groceries', 450),
        ('eating_out', 200),
        ('transport', 120),
        ('shopping', 250),
        ('entertainment', 60),
      ]) {
        _check(
          await budgets.setLimit(
            cat[key]!,
            m,
            Money.major(major, Currency.eur),
          ),
        );
      }
    }
    await database.delete(database.outbox).go();
    return true;
  }

  static T _check<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw StateError('Demo data rejected: $failure'),
  };
}
