// Writes the current schema as SQL to test/fixtures/schema_v<N>.sql so
// migration tests can create a database exactly as an older release did.
//   dart run tool/dump_schema.dart
import 'dart:io';

import 'package:aegis_ledger/core/database/app_database.dart';
import 'package:drift/native.dart';

Future<void> main() async {
  final db = AppDatabase(NativeDatabase.memory());
  final rows = await db
      .customSelect("SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY type DESC, name")
      .get();
  final file = File('test/fixtures/schema_v${db.schemaVersion}.sql');
  await file.writeAsString('${rows.map((r) => '${r.read<String>('sql')};').join('\n')}\n');
  await db.close();
  stdout.writeln('Wrote ${file.path}');
}
