import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';
import 'package:pocket_ledger/core/error/failure.dart';
import 'package:pocket_ledger/core/error/result.dart';
import 'package:pocket_ledger/core/time/clock.dart';

import '../../helpers/database.dart';

void main() {
  late FakeClock clock;
  late AppDatabase db;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 12, 6));
    db = testDatabase(clock);
  });
  tearDown(() => db.close());

  test('nowMs follows the clock', () {
    expect(db.nowMs(), DateTime.utc(2026, 12, 6).millisecondsSinceEpoch);
  });

  test('enqueue keeps one row per record and resets its retry state', () async {
    await db.enqueue('accounts', 'a1');
    await (db.update(db.outbox)).write(
      const OutboxCompanion(
        attempts: Value(3),
        nextAttemptAt: Value(99),
        lastError: Value('timeout'),
      ),
    );
    clock.advance(const Duration(minutes: 1));
    await db.enqueue('accounts', 'a1');
    await db.enqueue('transactions', 'a1');

    final rows = await db.select(db.outbox).get();
    expect(rows, hasLength(2));
    final account = rows.firstWhere((r) => r.entity == 'accounts');
    expect(account.attempts, 0);
    expect(account.nextAttemptAt, isNull);
    expect(account.lastError, isNull);
    expect(account.queuedAt, db.nowMs());
  });

  test('guard turns exceptions into a StorageFailure', () async {
    final error = Exception('disk full');
    final result = await db.guard<int>(() async => throw error);
    expect(result, Err<int>(StorageFailure(error)));
    expect(await db.guard(() async => const Ok(1)), const Ok(1));
  });
}
