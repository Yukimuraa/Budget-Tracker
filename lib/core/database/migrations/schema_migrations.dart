import 'package:drift/drift.dart';

/// Centralized non-destructive schema versioning and migration strategy.
///
/// Version 2 adds local authentication/preference columns to `users` and
/// composite `(id, user_id)` foreign keys across `transactions`, `budgets`,
/// and `debt_payments` to enforce per-user ownership at the SQLite level.
abstract final class SchemaMigrations {
  static const int currentVersion = 3;

  static MigrationStrategy buildStrategy(GeneratedDatabase db) {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await _migrateV1ToV2(db);
        }
        if (from < 3) {
          await _migrateV2ToV3(db);
        }
      },
      beforeOpen: (OpeningDetails details) async {
        await db.customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }

  static Future<void> _migrateV2ToV3(GeneratedDatabase db) async {
    await db.customStatement(
      "ALTER TABLE users ADD COLUMN accent_color_hex TEXT NOT NULL DEFAULT '#D9F24B';",
    );
    await db.customStatement(
      "ALTER TABLE users ADD COLUMN safe_to_spend_color_mode TEXT NOT NULL DEFAULT 'follow_app_color';",
    );
    await db.customStatement(
      'ALTER TABLE users ADD COLUMN custom_safe_to_spend_color_hex TEXT NULL;',
    );
  }

  static Future<void> _migrateV1ToV2(GeneratedDatabase db) async {
    await db.customStatement('PRAGMA foreign_keys = OFF;');
    try {
      // 1. Add local auth, onboarding, and preference columns to users.
      await db.customStatement(
        "ALTER TABLE users ADD COLUMN password_hash TEXT NOT NULL DEFAULT '';",
      );
      await db.customStatement(
        'ALTER TABLE users ADD COLUMN onboarding_completed INTEGER NOT NULL DEFAULT 0;',
      );
      await db.customStatement(
        "ALTER TABLE users ADD COLUMN default_currency TEXT NOT NULL DEFAULT 'PHP';",
      );
      await db.customStatement(
        "ALTER TABLE users ADD COLUMN theme_mode TEXT NOT NULL DEFAULT 'light';",
      );
      await db.customStatement(
        'ALTER TABLE users ADD COLUMN hide_amounts INTEGER NOT NULL DEFAULT 0;',
      );
      await db.customStatement(
        'ALTER TABLE users ADD COLUMN notifications_enabled INTEGER NOT NULL DEFAULT 1;',
      );

      // 2. Add unique parent indexes on (id, user_id) for composite FKs.
      await db.customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS uq_categories_id_user ON categories (id, user_id);',
      );
      await db.customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS uq_debts_id_user ON debts (id, user_id);',
      );

      // 3. Rebuild transactions with composite FK (category_id, user_id).
      await db.customStatement('''
        CREATE TABLE transactions_v2 (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
          category_id INTEGER NOT NULL REFERENCES categories (id) ON DELETE RESTRICT,
          type TEXT NOT NULL,
          amount INTEGER NOT NULL,
          currency TEXT NOT NULL,
          description TEXT NOT NULL,
          transaction_date INTEGER NOT NULL,
          receipt_path TEXT NULL,
          created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
          updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
          CHECK (amount > 0),
          FOREIGN KEY (category_id, user_id) REFERENCES categories (id, user_id) ON DELETE RESTRICT
        );
      ''');
      await db.customStatement('''
        INSERT INTO transactions_v2 (
          id, user_id, category_id, type, amount, currency, description,
          transaction_date, receipt_path, created_at, updated_at
        )
        SELECT
          id, user_id, category_id, type, amount, currency, description,
          transaction_date, receipt_path, created_at, updated_at
        FROM transactions;
      ''');
      await db.customStatement('DROP TABLE transactions;');
      await db.customStatement(
        'ALTER TABLE transactions_v2 RENAME TO transactions;',
      );
      await db.customStatement(
        'CREATE INDEX IF NOT EXISTS idx_transactions_user_currency_date ON transactions (user_id, currency, transaction_date);',
      );
      await db.customStatement(
        'CREATE INDEX IF NOT EXISTS idx_transactions_user_category ON transactions (user_id, category_id);',
      );

      // 4. Rebuild budgets with composite FK (category_id, user_id).
      await db.customStatement('''
        CREATE TABLE budgets_v2 (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
          category_id INTEGER NOT NULL REFERENCES categories (id) ON DELETE CASCADE,
          currency TEXT NOT NULL,
          allocated_amount INTEGER NOT NULL,
          month INTEGER NOT NULL,
          year INTEGER NOT NULL,
          created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
          updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
          UNIQUE (user_id, category_id, currency, month, year),
          CHECK (allocated_amount > 0),
          CHECK (month BETWEEN 1 AND 12),
          CHECK (year >= 2000),
          FOREIGN KEY (category_id, user_id) REFERENCES categories (id, user_id) ON DELETE CASCADE
        );
      ''');
      await db.customStatement('''
        INSERT INTO budgets_v2 (
          id, user_id, category_id, currency, allocated_amount, month, year,
          created_at, updated_at
        )
        SELECT
          id, user_id, category_id, currency, allocated_amount, month, year,
          created_at, updated_at
        FROM budgets;
      ''');
      await db.customStatement('DROP TABLE budgets;');
      await db.customStatement('ALTER TABLE budgets_v2 RENAME TO budgets;');
      await db.customStatement(
        'CREATE INDEX IF NOT EXISTS idx_budgets_user_currency_period ON budgets (user_id, currency, year, month);',
      );

      // 5. Rebuild debt_payments with composite FK (debt_id, user_id).
      await db.customStatement('''
        CREATE TABLE debt_payments_v2 (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
          debt_id INTEGER NOT NULL REFERENCES debts (id) ON DELETE CASCADE,
          amount INTEGER NOT NULL,
          payment_date INTEGER NOT NULL,
          notes TEXT NULL,
          created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
          CHECK (amount > 0),
          FOREIGN KEY (debt_id, user_id) REFERENCES debts (id, user_id) ON DELETE CASCADE
        );
      ''');
      await db.customStatement('''
        INSERT INTO debt_payments_v2 (
          id, user_id, debt_id, amount, payment_date, notes, created_at
        )
        SELECT
          id, user_id, debt_id, amount, payment_date, notes, created_at
        FROM debt_payments;
      ''');
      await db.customStatement('DROP TABLE debt_payments;');
      await db.customStatement(
        'ALTER TABLE debt_payments_v2 RENAME TO debt_payments;',
      );
      await db.customStatement(
        'CREATE INDEX IF NOT EXISTS idx_debt_payments_user_debt_date ON debt_payments (user_id, debt_id, payment_date);',
      );
    } finally {
      await db.customStatement('PRAGMA foreign_keys = ON;');
    }
  }
}
