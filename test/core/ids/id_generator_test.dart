import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/ids/id_generator.dart';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

void main() {
  const ids = UuidGenerator();

  test('newId makes distinct random UUIDs', () {
    final a = ids.newId();
    expect(a, matches(_uuid));
    expect(a[14], '4');
    expect(ids.newId(), isNot(a));
  });

  test('idFor is stable for a name and differs between names', () {
    final a = ids.idFor('budget:c1:202612');
    expect(a, matches(_uuid));
    expect(a[14], '5');
    expect(ids.idFor('budget:c1:202612'), a);
    expect(ids.idFor('budget:c1:202611'), isNot(a));
  });
}
