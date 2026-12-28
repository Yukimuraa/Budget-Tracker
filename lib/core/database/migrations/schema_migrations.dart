import 'package:drift/drift.dart';

/// Centralized non-destructive schema versioning and migration strategy.
///
/// Future schema changes must increment [currentVersion] and add explicit,
/// data-preserving migration steps inside [onUpgrade].
abstract final class SchemaMigrations {
  static const int currentVersion = 1;

  static MigrationStrategy buildStrategy(GeneratedDatabase db) {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Non-destructive step-by-step migrations will be added here as
        // schemaVersion increases beyond 1 (e.g. `if (from < 2) { ... }`).
      },
      beforeOpen: (OpeningDetails details) async {
        await db.customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }
}
