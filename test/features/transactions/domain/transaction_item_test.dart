import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/features/transactions/domain/transaction_item.dart';

import '../../../helpers/fixtures.dart';

void main() {
  test('joins transactions with their account and category', () {
    final items = TransactionItem.join(
      [tx('t1'), tx('t2', categoryId: 'gone'), tx('t3', categoryId: null)],
      [account('a1')],
      [category('c1')],
    );
    expect(items[0].account?.id, 'a1');
    expect(items[0].category?.id, 'c1');
    expect(items[1].category, isNull);
    expect(items[2].category, isNull);
  });
}
