import 'package:drift/drift.dart';

Future<QueryExecutor> openPersistentExecutor(String databaseName) {
  throw UnsupportedError(
    'No SQLite database implementation is available on this platform.',
  );
}

QueryExecutor openInMemoryExecutor() {
  throw UnsupportedError(
    'No in-memory SQLite implementation is available on this platform.',
  );
}
