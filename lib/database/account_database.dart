import 'package:sqflite/sqflite.dart';
import '../models/account.dart';
import 'database_helper.dart';

/// Database operations for Account model
class AccountDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new account
  Future<int> insertAccount(Account account) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableAccounts,
      account.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Get all accounts
  Future<List<Account>> getAllAccounts() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAccounts,
      orderBy: 'name ASC',
    );
    return List.generate(maps.length, (i) => Account.fromMap(maps[i]));
  }

  /// Get account by name (case-insensitive)
  Future<Account?> getAccountByName(String name) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAccounts,
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [name],
      limit: 1,
    );
    if (maps.isNotEmpty) return Account.fromMap(maps.first);
    return null;
  }

  /// Get account by ID
  Future<Account?> getAccountById(String id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAccounts,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) return Account.fromMap(maps.first);
    return null;
  }

  /// Update an existing account
  Future<int> updateAccount(Account account) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableAccounts,
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  /// Delete an account
  Future<int> deleteAccount(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableAccounts,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete all accounts
  Future<int> deleteAllAccounts() async {
    final db = await _databaseHelper.database;
    return await db.delete(DatabaseHelper.tableAccounts);
  }

  /// Update account balance
  Future<int> updateAccountBalance(String accountId, double newBalance) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableAccounts,
      {
        'balance': newBalance,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [accountId],
    );
  }

  /// Get total balance across all accounts
  Future<double> getTotalBalance() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT SUM(balance) as total FROM ${DatabaseHelper.tableAccounts}',
    );
    return result.first['total'] as double? ?? 0.0;
  }

  /// Search accounts by name
  Future<List<Account>> searchAccounts(String query) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAccounts,
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'name ASC',
    );
    return List.generate(maps.length, (i) => Account.fromMap(maps[i]));
  }

  /// Get accounts count
  Future<int> getAccountsCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableAccounts}',
    );
    return result.first['count'] as int? ?? 0;
  }
}