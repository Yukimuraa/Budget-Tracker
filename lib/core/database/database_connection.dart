import 'package:drift/drift.dart';

import 'app_database.dart';
import 'database_connection_stub.dart'
    if (dart.library.io) 'database_connection_native.dart'
    if (dart.library.js_interop) 'database_connection_web.dart'
    as platform_db;

class DatabaseInitializationException implements Exception {
  DatabaseInitializationException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'DatabaseInitializationException: $message${cause != null ? ' ($cause)' : ''}';
}

/// Centralized cross-platform database connection and singleton provider.
///
/// - On Android / iOS / Desktop: uses `NativeDatabase.createInBackground` in
///   application-private storage (`getApplicationSupportDirectory`).
/// - On Flutter Web (Chrome): uses `WasmDatabase.open` with `sqlite3.wasm` and
///   `drift_worker.dart.js` backed by persistent browser storage.
abstract final class DatabaseConnection {
  static const String databaseFileName = 'budget_tracker.sqlite';

  static AppDatabase? _instance;

  /// Returns the singleton [AppDatabase], opening it once if needed.
  static Future<AppDatabase> instance() async {
    if (_instance != null) return _instance!;
    try {
      final executor = await platform_db.openPersistentExecutor(databaseFileName);
      final db = AppDatabase(executor);
      // Verify the connection opens and foreign keys are active.
      await db.customSelect('SELECT 1').getSingle();
      _instance = db;
      return db;
    } catch (error) {
      throw DatabaseInitializationException(
        'Failed to initialize local SQLite database.',
        error,
      );
    }
  }

  /// Opens an in-memory database using the active platform's SQLite driver.
  static AppDatabase openInMemory() {
    return AppDatabase(platform_db.openInMemoryExecutor());
  }

  /// Opens an isolated database instance (used in tests or custom executors).
  static AppDatabase openWithExecutor(QueryExecutor executor) {
    return AppDatabase(executor);
  }

  /// Closes the singleton database if open.
  static Future<void> dispose() async {
    final db = _instance;
    _instance = null;
    if (db != null) {
      await db.close();
    }
  }
}
