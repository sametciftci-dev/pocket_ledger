import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/money/currency.dart';
import 'package:pocket_ledger/core/money/money.dart';
import 'package:pocket_ledger/core/time/local_date.dart';
import 'package:pocket_ledger/features/categories/domain/category.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction.dart';
import 'package:pocket_ledger/features/transactions/presentation/transaction_form_bloc.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/sample_ledger.dart';
import '../../../helpers/test_app.dart';

void main() {
  late TestApp app;

  setUp(() async {
    app = TestApp();
    await seedSample(app);
  });
  tearDown(() => app.close());

  TransactionFormBloc newBloc([String locale = 'en']) =>
      app.blocs.transactionForm(locale);

  /// The current state once [test] holds, now or later.
  Future<TransactionFormState> until(
    TransactionFormBloc bloc,
    bool Function(TransactionFormState) test,
  ) => test(bloc.state)
      ? Future.value(bloc.state)
      : bloc.stream.firstWhere(test);

  Future<TransactionFormState> settle(TransactionFormBloc bloc) => until(
    bloc,
    (s) => s.status != FormStatus.loading && s.status != FormStatus.saving,
  );

  group('a new transaction', () {
    test('starts with the first account, today and no category', () async {
      final bloc = newBloc()..add(const FormStarted());
      final s = await settle(bloc);
      expect(s.status, FormStatus.editing);
      expect(s.isNew, isTrue);
      expect(s.id, isNotNull);
      expect(s.account?.name, 'Card');
      expect(s.date, LocalDate(2026, 12, 6));
      expect(s.kind, EntryKind.expense);
      expect(s.categoryId, isNull);
      expect(s.categoriesForKind.map((c) => c.id), ['food', 'fun']);
      await bloc.close();
    });

    blocTest<TransactionFormBloc, TransactionFormState>(
      'shows errors only after a submit',
      build: newBloc,
      act: (bloc) async {
        bloc.add(const FormStarted());
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const AmountChanged('abc'))
          ..add(const FormSubmitted());
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        expect(bloc.state.showErrors, isTrue);
        expect(bloc.state.amountIssue, ValidationIssue.amountNotPositive);
        expect(bloc.state.status, FormStatus.editing);
      },
    );

    test('asks for a category', () async {
      final bloc = newBloc()..add(const FormStarted());
      await settle(bloc);
      bloc
        ..add(const AmountChanged('12,50'))
        ..add(const FormSubmitted());
      final s = await until(bloc, (s) => s.failure != null);
      expect(
        s.failure,
        const ValidationFailure(ValidationIssue.unknownCategory),
      );
      await bloc.close();
    });

    test('rejects an amount that is too large', () async {
      final bloc = newBloc()..add(const FormStarted());
      await settle(bloc);
      bloc.add(const AmountChanged('99999999999'));
      await until(bloc, (s) => s.amountText.isNotEmpty);
      expect(bloc.state.amountIssue, ValidationIssue.amountTooLarge);
      await bloc.close();
    });

    test('saves in the currency of the chosen account', () async {
      final bloc = newBloc()..add(const FormStarted());
      await settle(bloc);
      bloc
        ..add(const AccountChanged('usd'))
        ..add(const CategoryChanged('fun'))
        ..add(const AmountChanged('7.25'))
        ..add(DateChanged(LocalDate(2026, 12, 4)))
        ..add(const NoteChanged('  Popcorn '))
        ..add(const FormSubmitted());
      final s = await until(bloc, (s) => s.status == FormStatus.saved);
      final saved =
          (await app.transactions.getById(s.id!) as Ok<Transaction>).value;
      expect(saved.amount, const Money(725, Currency.usd));
      expect(saved.categoryId, 'fun');
      expect(saved.date, LocalDate(2026, 12, 4));
      expect(saved.note, 'Popcorn');
      await bloc.close();
    });

    test('switching kind keeps only a matching category', () async {
      final bloc = newBloc()..add(const FormStarted());
      await settle(bloc);
      bloc
        ..add(const CategoryChanged('food'))
        ..add(const KindChanged(EntryKind.income));
      final s = await until(bloc, (s) => s.kind == EntryKind.income);
      expect(s.categoryId, isNull);
      expect(s.categoriesForKind.map((c) => c.id), ['pay']);

      bloc
        ..add(const CategoryChanged('pay'))
        ..add(const KindChanged(EntryKind.income));
      await until(bloc, (s) => s.categoryId == 'pay');
      await bloc.close();
    });

    test('a database error keeps the form open with the failure', () async {
      final bloc = newBloc()..add(const FormStarted());
      await settle(bloc);
      // The account disappears while the form is open.
      await app.accounts.delete('eur');
      bloc
        ..add(const CategoryChanged('food'))
        ..add(const AmountChanged('5'))
        ..add(const FormSubmitted());
      final s = await until(bloc, (s) => s.failure != null);
      expect(s.status, FormStatus.editing);
      expect(
        s.failure,
        const ValidationFailure(ValidationIssue.unknownAccount),
      );
      await bloc.close();
    });

    test('without accounts there is nothing to choose', () async {
      await app.accounts.delete('eur');
      await app.accounts.delete('usd');
      final bloc = newBloc()..add(const FormStarted());
      final s = await settle(bloc);
      expect(s.accounts, isEmpty);
      bloc.add(const FormSubmitted());
      final failed = await until(bloc, (s) => s.failure != null);
      expect(
        failed.failure,
        const ValidationFailure(ValidationIssue.unknownAccount),
      );
      await bloc.close();
    });
  });

  group('an existing transaction', () {
    test('loads its values, the amount in the locale', () async {
      final bloc = newBloc('de')..add(const FormStarted(id: 'food1'));
      final s = await settle(bloc);
      expect(s.isNew, isFalse);
      expect(s.amountText, '50,00');
      expect(s.amountMinor, 5000);
      expect(s.categoryId, 'food');
      expect(s.note, 'Market');
      expect(s.date, LocalDate(2026, 12, 3));
      await bloc.close();
    });

    test('keeps an archived account selectable', () async {
      await app.accounts.save(
        account('usd', name: 'Travel', currency: Currency.usd, archived: true),
      );
      final bloc = newBloc()..add(const FormStarted(id: 'fun1'));
      final s = await settle(bloc);
      expect(s.accounts.map((a) => a.id), contains('usd'));

      final fresh = newBloc()..add(const FormStarted());
      expect((await settle(fresh)).accounts.map((a) => a.id), ['eur']);
      await bloc.close();
      await fresh.close();
    });

    test('updates it', () async {
      final bloc = newBloc()..add(const FormStarted(id: 'food2'));
      await settle(bloc);
      bloc
        ..add(const AmountChanged('31'))
        ..add(const FormSubmitted());
      await until(bloc, (s) => s.status == FormStatus.saved);
      final t =
          (await app.transactions.getById('food2') as Ok<Transaction>).value;
      expect(t.amount, Money.major(31, Currency.eur));
      await bloc.close();
    });

    test('deletes it', () async {
      final bloc = newBloc()..add(const FormStarted(id: 'food2'));
      await settle(bloc);
      bloc.add(const FormDeleteRequested());
      await until(bloc, (s) => s.status == FormStatus.deleted);
      expect(await app.transactions.getById('food2'), isA<Err<Transaction>>());
      await bloc.close();
    });

    test('says when it no longer exists', () async {
      final bloc = newBloc()..add(const FormStarted(id: 'gone'));
      final s = await settle(bloc);
      expect(s.status, FormStatus.notFound);
      await bloc.close();
    });

    test('a failed delete keeps the form open', () async {
      final bloc = newBloc()..add(const FormStarted(id: 'food2'));
      await settle(bloc);
      await app.transactions.delete('food2');
      bloc.add(const FormDeleteRequested());
      final s = await until(bloc, (s) => s.failure != null);
      expect(s.status, FormStatus.editing);
      expect(s.failure, isA<NotFoundFailure>());
      await bloc.close();
    });
  });
}
