import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Web (Chrome / Browser) persistent SQLite executor backed by WebAssembly
/// (`sqlite3.wasm`) and Drift's web worker (`drift_worker.dart.js`).
Future<QueryExecutor> openPersistentExecutor(String databaseName) async {
  final result = await WasmDatabase.open(
    databaseName: databaseName,
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.dart.js'),
  );
  return result.resolvedExecutor;
}

QueryExecutor openInMemoryExecutor() {
  return LazyDatabase(() => openPersistentExecutor('budget_tracker_fallback'));
}
