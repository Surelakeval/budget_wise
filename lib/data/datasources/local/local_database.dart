// lib/data/datasources/local/local_database.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/failures.dart';
import '../../models/expense_model.dart';
import '../../models/budget_model.dart';

/// SQLite database helper — all local persistence goes through here.
/// Singleton pattern ensures a single DB connection per app lifecycle.
class LocalDatabase {
  static LocalDatabase? _instance;
  static Database? _database;

  LocalDatabase._internal();

  factory LocalDatabase() {
    _instance ??= LocalDatabase._internal();
    return _instance!;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create all tables on first launch
  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.expensesTable} (
        id           TEXT PRIMARY KEY,
        user_id      TEXT NOT NULL,
        amount       REAL NOT NULL,
        category_id  TEXT NOT NULL,
        date         INTEGER NOT NULL,
        note         TEXT,
        is_synced    INTEGER NOT NULL DEFAULT 0,
        created_at   INTEGER NOT NULL,
        updated_at   INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.budgetsTable} (
        id         TEXT PRIMARY KEY,
        user_id    TEXT NOT NULL,
        amount     REAL NOT NULL,
        month      INTEGER NOT NULL,
        year       INTEGER NOT NULL,
        is_synced  INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        UNIQUE(user_id, month, year)
      )
    ''');

    // Indexes for common query patterns
    await db.execute(
      'CREATE INDEX idx_expenses_user_date ON ${AppConstants.expensesTable}(user_id, date)',
    );
    await db.execute(
      'CREATE INDEX idx_expenses_unsynced ON ${AppConstants.expensesTable}(is_synced) WHERE is_synced = 0',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future migration logic goes here
  }

  // ── Expense CRUD ──────────────────────────────────────────────────────────

  Future<List<ExpenseModel>> getExpenses({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
  }) async {
    final db = await database;

    String where = 'user_id = ?';
    List<dynamic> args = [userId];

    if (startDate != null) {
      where += ' AND date >= ?';
      args.add(startDate.millisecondsSinceEpoch);
    }
    if (endDate != null) {
      where += ' AND date <= ?';
      args.add(endDate.millisecondsSinceEpoch);
    }
    if (categoryId != null) {
      where += ' AND category_id = ?';
      args.add(categoryId);
    }

    final maps = await db.query(
      AppConstants.expensesTable,
      where: where,
      whereArgs: args,
      orderBy: 'date DESC',
    );

    return maps.map((m) => ExpenseModel.fromMap(m)).toList();
  }

  Future<void> insertExpense(ExpenseModel expense) async {
    final db = await database;
    await db.insert(
      AppConstants.expensesTable,
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    final db = await database;
    await db.update(
      AppConstants.expensesTable,
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<void> deleteExpense(String id) async {
    final db = await database;
    await db.delete(
      AppConstants.expensesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Returns all expenses not yet synced to Firebase
  Future<List<ExpenseModel>> getUnsyncedExpenses(String userId) async {
    final db = await database;
    final maps = await db.query(
      AppConstants.expensesTable,
      where: 'user_id = ? AND is_synced = 0',
      whereArgs: [userId],
    );
    return maps.map((m) => ExpenseModel.fromMap(m)).toList();
  }

  /// Mark expense as synced after successful Firebase write
  Future<void> markExpenseSynced(String id) async {
    final db = await database;
    await db.update(
      AppConstants.expensesTable,
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get total spending grouped by category for a month
  Future<Map<String, double>> getCategoryTotals({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT category_id, SUM(amount) as total
      FROM ${AppConstants.expensesTable}
      WHERE user_id = ? AND date >= ? AND date <= ?
      GROUP BY category_id
    ''', [
      userId,
      startDate.millisecondsSinceEpoch,
      endDate.millisecondsSinceEpoch,
    ]);

    return {
      for (final row in result)
        row['category_id'] as String: (row['total'] as num).toDouble()
    };
  }

  /// Monthly totals for the past N months (for trend chart)
  Future<List<Map<String, dynamic>>> getMonthlyTotals({
    required String userId,
    required int months,
  }) async {
    final db = await database;
    final cutoff = DateTime.now().subtract(Duration(days: months * 31));

    return db.rawQuery('''
      SELECT 
        strftime('%Y', date/1000, 'unixepoch') as year,
        strftime('%m', date/1000, 'unixepoch') as month,
        SUM(amount) as total
      FROM ${AppConstants.expensesTable}
      WHERE user_id = ? AND date >= ?
      GROUP BY year, month
      ORDER BY year ASC, month ASC
    ''', [userId, cutoff.millisecondsSinceEpoch]);
  }

  // ── Budget CRUD ───────────────────────────────────────────────────────────

  Future<BudgetModel?> getBudget({
    required String userId,
    required int month,
    required int year,
  }) async {
    final db = await database;
    final maps = await db.query(
      AppConstants.budgetsTable,
      where: 'user_id = ? AND month = ? AND year = ?',
      whereArgs: [userId, month, year],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return BudgetModel.fromMap(maps.first);
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    final db = await database;
    await db.insert(
      AppConstants.budgetsTable,
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<BudgetModel>> getUnsyncedBudgets(String userId) async {
    final db = await database;
    final maps = await db.query(
      AppConstants.budgetsTable,
      where: 'user_id = ? AND is_synced = 0',
      whereArgs: [userId],
    );
    return maps.map((m) => BudgetModel.fromMap(m)).toList();
  }

  Future<void> markBudgetSynced(String id) async {
    final db = await database;
    await db.update(
      AppConstants.budgetsTable,
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Clear all data for a user (e.g., on sign out)
  Future<void> clearUserData(String userId) async {
    final db = await database;
    await db.delete(AppConstants.expensesTable, where: 'user_id = ?', whereArgs: [userId]);
    await db.delete(AppConstants.budgetsTable, where: 'user_id = ?', whereArgs: [userId]);
  }
}
