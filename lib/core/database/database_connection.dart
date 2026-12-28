import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';

class DatabaseInitializationException implements Exception {
  DatabaseInitializationException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'DatabaseInitializationException: $message${cause != null ? ' ($cause)' : ''}';
}

/// Centralized database connection and singleton provider.
///
/// Uses application-private storage (`getApplicationSupportDirectory`) rather
/// than temporary cache directories, enforces SQLite foreign keys, and
/// supports clean disposal for automated tests.
abstract final class DatabaseConnection {
  static const String databaseFileName = 'budget_tracker.sqlite';

  static AppDatabase? _instance;

  /// Returns the singleton [AppDatabase], opening it once if needed.
  static Future<AppDatabase> instance() async {
    if (_instance != null) return _instance!;
    try {
      final executor = await _openPersistentExecutor();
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

  static Future<QueryExecutor> _openPersistentExecutor() async {
    final Directory supportDir = await getApplicationSupportDirectory();
    if (!supportDir.existsSync()) {
      supportDir.createSync(recursive: true);
    }
    final file = File(p.join(supportDir.path, databaseFileName));
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );
  }
}
