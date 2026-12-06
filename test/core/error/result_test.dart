import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';

void main() {
  const failure = ValidationFailure(ValidationIssue.nameEmpty);

  test('Ok carries a value', () {
    const Result<int> r = Ok(2);
    expect(r.isOk, isTrue);
    expect(r.valueOrNull, 2);
    expect(r.failureOrNull, isNull);
    expect(r.map((v) => v * 10), const Ok(20));
    expect(r.fold((_) => 'err', (v) => 'ok $v'), 'ok 2');
    expect(r, const Ok(2));
    expect(r.hashCode, const Ok(2).hashCode);
    expect('$r', 'Ok(2)');
  });

  test('Err carries a failure', () {
    const Result<int> r = Err(failure);
    expect(r.isOk, isFalse);
    expect(r.valueOrNull, isNull);
    expect(r.failureOrNull, failure);
    expect(r.map((v) => v * 10), const Err<int>(failure));
    expect(r.fold((f) => f, (_) => null), failure);
    expect(r, const Err<int>(failure));
    expect(r.hashCode, const Err<int>(failure).hashCode);
    expect('$r', contains('Err('));
  });

  test('failures compare by value', () {
    expect(const NotFoundFailure('a', '1'), const NotFoundFailure('a', '1'));
    expect(const StorageFailure('x'), const StorageFailure('x'));
    expect(
      const NetworkFailure(statusCode: 500),
      isNot(const NetworkFailure(statusCode: 502)),
    );
  });
}
