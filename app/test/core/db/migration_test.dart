import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/db/app_database.dart';
import 'package:supermarket_app/core/db/daos/sync_meta_keys.dart' as keys;

import '../../generated_migrations/schema.dart';

/// Scaffold for future migrations: regenerate `test/generated_migrations/`
/// with `dart run drift_dev schema generate lib/core/db/drift_schemas
/// test/generated_migrations/` after each `schema dump`, then add
/// `verifier.migrateAndValidate(...)` tests from the previous version.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  for (final from in [1, 2]) {
    test('a v$from database upgrades to v3', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 3);
    });
  }

  test('a fresh database matches the v3 schema dump', () async {
    final connection = await verifier.startAt(3);
    final db = AppDatabase(connection);
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 3);
  });

  test('upgrading forgets numbers cached without their shop', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase
      ..execute("INSERT INTO payment_methods VALUES "
          "('wave', '+2250100000001', 'Wave', '', '2026-11-03T10:00:00Z')")
      ..execute("INSERT INTO sync_meta (key, value) VALUES "
          "('${keys.paymentLastChecked}', '2026-11-03T10:00:00Z')");
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    expect(await db.select(db.paymentMethods).get(), isEmpty);
    expect(await db.syncMetaDao.get(keys.paymentLastChecked), isNull);
  });
}
