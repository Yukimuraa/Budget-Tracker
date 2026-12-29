import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Native (Android / iOS / Desktop) SQLite executor backed by application-private
/// storage and `NativeDatabase.createInBackground`.
Future<QueryExecutor> openPersistentExecutor(String databaseName) async {
  final Directory supportDir = await getApplicationSupportDirectory();
  if (!supportDir.existsSync()) {
    supportDir.createSync(recursive: true);
  }
  final file = File(p.join(supportDir.path, databaseName));
  return NativeDatabase.createInBackground(
    file,
    setup: (rawDb) {
      rawDb.execute('PRAGMA foreign_keys = ON;');
    },
  );
}

QueryExecutor openInMemoryExecutor() {
  return NativeDatabase.memory(
    setup: (rawDb) {
      rawDb.execute('PRAGMA foreign_keys = ON;');
    },
  );
}
