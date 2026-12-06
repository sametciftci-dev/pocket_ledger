import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/presentation/transactions_bloc.dart';

import '../../../helpers/sample_ledger.dart';
import '../../../helpers/test_app.dart';

void main() {
  late TestApp app;
  late TransactionsBloc bloc;

  setUp(() async {
    app = TestApp();
    await seedSample(app);
    bloc = TransactionsBloc(
      transactions: app.transactions,
      accounts: app.accounts,
      categories: app.categories,
      month: YearMonth(2026, 12),
      searchDebounce: const Duration(milliseconds: 10),
    )..add(const TransactionsStarted());
  });
  tearDown(() async {
    await bloc.close();
    await app.close();
  });

  /// The ids shown, day by day.
  List<List<String>> ids(TransactionsState s) => [
    for (final g in s.groups) [for (final i in g.items) i.transaction.id],
  ];

  Future<TransactionsState> until(bool Function(TransactionsState) test) =>
      test(bloc.state)
      ? Future.value(bloc.state)
      : bloc.stream.firstWhere(test);

  test('groups the month by day, newest first', () async {
    final s = await until((s) => !s.loading);
    expect(ids(s), [
      ['fun1', 'food2'],
      ['food1'],
      ['pay1'],
    ]);
    expect(s.groups.first.day, LocalDate(2026, 12, 5));
    expect(s.groups.first.items.first.account?.name, 'Travel');
    expect(s.accounts, hasLength(2));
    expect(s.isFiltered, isFalse);
  });

  test('shows another month', () async {
    await until((s) => !s.loading);
    bloc.add(MonthChanged(YearMonth(2026, 11)));
    final s = await until((s) => s.month == YearMonth(2026, 11) && !s.loading);
    expect(ids(s), [
      ['food0'],
    ]);
  });

  test('filters by kind and account', () async {
    await until((s) => !s.loading);
    bloc.add(const KindFilterChanged(EntryKind.income));
    var s = await until((s) => ids(s).length == 1);
    expect(ids(s), [
      ['pay1'],
    ]);
    expect(s.isFiltered, isTrue);

    bloc
      ..add(const KindFilterChanged(null))
      ..add(const AccountFilterChanged('usd'));
    s = await until(
      (s) => s.filter.accountId == 'usd' && ids(s).firstOrNull?.first == 'fun1',
    );
    expect(ids(s), [
      ['fun1'],
    ]);

    bloc.add(const AccountFilterChanged(null));
    s = await until((s) => ids(s).length == 3);
    expect(s.isFiltered, isFalse);
  });

  test('searches notes after typing stops', () async {
    await until((s) => !s.loading);
    bloc
      ..add(const SearchChanged('c'))
      ..add(const SearchChanged('ci'))
      ..add(const SearchChanged('CIN'));
    final s = await until((s) => ids(s).length == 1);
    expect(s.filter.search, 'CIN');
    expect(ids(s), [
      ['fun1'],
    ]);

    bloc.add(const SearchChanged('nothing like this'));
    final empty = await until((s) => s.isEmpty);
    expect(empty.isFiltered, isTrue);
  });

  test('deletes a transaction', () async {
    await until((s) => !s.loading);
    bloc.add(const TransactionDeleted('food1'));
    final s = await until((s) => ids(s).length == 2);
    expect(ids(s).expand((d) => d), isNot(contains('food1')));
  });

  test('reports a failed delete', () async {
    await until((s) => !s.loading);
    bloc.add(const TransactionDeleted('no-such-id'));
    final s = await until((s) => s.failure != null);
    expect(s.failure, isA<NotFoundFailure>());
  });
}
