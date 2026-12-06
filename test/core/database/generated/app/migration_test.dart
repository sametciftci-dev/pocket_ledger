// Written by hand on top of drift_dev's template; the schema helpers in
// generated/ are made by `dart run drift_dev make-migrations`.
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/core/database/app_database.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  // Every older version must upgrade to every newer one and end with
  // exactly the schema of that version.
  const versions = GeneratedHelper.versions;
  for (final (i, from) in versions.indexed) {
    for (final to in versions.skip(i + 1)) {
      test('migrates from v$from to v$to', () async {
        final schema = await verifier.schemaAt(from);
        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, to);
        await db.close();
      });
    }
  }

  test('v1 to v2 keeps existing records and their outbox entries', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase
      ..execute(
        'INSERT INTO accounts (id, name, type, currency, '
        'opening_balance_minor, archived, created_at, updated_at) '
        "VALUES ('a1', 'Card', 'card', 'EUR', 100, 0, 1, 1)",
      )
      ..execute(
        'INSERT INTO outbox (entity, record_id, queued_at, attempts) '
        "VALUES ('accounts', 'a1', 1, 0)",
      );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    expect((await db.select(db.accounts).getSingle()).name, 'Card');
    expect((await db.select(db.outbox).getSingle()).recordId, 'a1');
    expect(await db.select(db.syncState).get(), isEmpty);
    await db.close();
  });
}
