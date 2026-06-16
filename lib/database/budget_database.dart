import 'package:sqflite/sqflite.dart';
import '../models/budget.dart';
import 'database_helper.dart';

/// Database operations for Budget model
class BudgetDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new budget
  Future<int> insertBudget(Budget budget) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableBudgets,
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all budgets
  Future<List<Budget>> getAllBudgets() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableBudgets,
      orderBy: 'month DESC, amount DESC',
    );
    return List.generate(maps.length, (i) => Budget.fromMap(maps[i]));
  }

  /// Get budgets for a specific month
  Future<List<Budget>> getBudgetsByMonth(DateTime month) async {
    final db = await _databaseHelper.database;
    final monthKey = DateTime(
      month.year,
      month.month,
      1,
    ).millisecondsSinceEpoch;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableBudgets,
      where: 'month = ?',
      whereArgs: [monthKey],
      orderBy: 'amount DESC',
    );
    return List.generate(maps.length, (i) => Budget.fromMap(maps[i]));
  }

  /// Get budget for a specific category and month
  Future<Budget?> getBudgetByCategoryAndMonth(
    String categoryId,
    DateTime month,
  ) async {
    final db = await _databaseHelper.database;
    final monthKey = DateTime(
      month.year,
      month.month,
      1,
    ).millisecondsSinceEpoch;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableBudgets,
      where: 'category_id = ? AND month = ?',
      whereArgs: [categoryId, monthKey],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return Budget.fromMap(maps.first);
    }
    return null;
  }

  /// Update an existing budget
  Future<int> updateBudget(Budget budget) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableBudgets,
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  /// Delete a budget
  Future<int> deleteBudget(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableBudgets,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get budgets count
  Future<int> getBudgetsCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableBudgets}',
    );
    return result.first['count'] as int? ?? 0;
  }
}
