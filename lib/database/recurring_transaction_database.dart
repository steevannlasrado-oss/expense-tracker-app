import 'package:sqflite/sqflite.dart';
import '../models/recurring_transaction.dart';
import 'database_helper.dart';

/// Database operations for RecurringTransaction model
class RecurringTransactionDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new recurring transaction
  Future<int> insert(RecurringTransaction rt) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableRecurringTransactions,
      rt.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all recurring transactions
  Future<List<RecurringTransaction>> getAll() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableRecurringTransactions,
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => RecurringTransaction.fromMap(m)).toList();
  }

  /// Get active recurring transactions
  Future<List<RecurringTransaction>> getActive() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableRecurringTransactions,
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => RecurringTransaction.fromMap(m)).toList();
  }

  /// Get by ID
  Future<RecurringTransaction?> getById(String id) async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableRecurringTransactions,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) return RecurringTransaction.fromMap(maps.first);
    return null;
  }

  /// Update a recurring transaction
  Future<int> update(RecurringTransaction rt) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableRecurringTransactions,
      rt.toMap(),
      where: 'id = ?',
      whereArgs: [rt.id],
    );
  }

  /// Delete a recurring transaction
  Future<int> delete(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableRecurringTransactions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
