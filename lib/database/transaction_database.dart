import 'package:sqflite/sqflite.dart' hide Transaction;
import '../models/transaction.dart';
import 'database_helper.dart';

/// Database operations for Transaction model
class TransactionDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  Future<int> insertTransaction(Transaction transaction) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableTransactions,
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<Transaction?> getTransactionById(String id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) return Transaction.fromMap(maps.first);
    return null;
  }

  Future<List<Transaction>> getTransactionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'date >= ? AND date <= ?',
      whereArgs: [
        startDate.millisecondsSinceEpoch,
        endDate.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<List<Transaction>> getTransactionsByCategory(String categoryId) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'category_id = ?',
      whereArgs: [categoryId],
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<List<Transaction>> getTransactionsByAccount(String accountId) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'account_id = ?',
      whereArgs: [accountId],
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<List<Transaction>> getTransactionsByType(bool isExpense) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'is_expense = ?',
      whereArgs: [isExpense ? 1 : 0],
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<List<Transaction>> getTodayTransactions() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getTransactionsByDateRange(startOfDay, endOfDay);
  }

  Future<List<Transaction>> getThisWeekTransactions() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    return getTransactionsByDateRange(
      DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day),
    );
  }

  Future<List<Transaction>> getThisMonthTransactions() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    return getTransactionsByDateRange(startOfMonth, endOfMonth);
  }

  Future<int> updateTransaction(Transaction transaction) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableTransactions,
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableTransactions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Transaction>> getTransactionsByTransferId(
    String transferId,
  ) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'transfer_id = ?',
      whereArgs: [transferId],
      orderBy: 'is_expense DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<int> deleteTransactionsByTransferId(String transferId) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableTransactions,
      where: 'transfer_id = ?',
      whereArgs: [transferId],
    );
  }

  Future<double> getTotalExpenses(DateTime startDate, DateTime endDate) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM ${DatabaseHelper.tableTransactions} '
      'WHERE is_expense = 1 AND date >= ? AND date <= ?',
      [startDate.millisecondsSinceEpoch, endDate.millisecondsSinceEpoch],
    );
    return result.first['total'] as double? ?? 0.0;
  }

  Future<double> getTotalIncome(DateTime startDate, DateTime endDate) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM ${DatabaseHelper.tableTransactions} '
      'WHERE is_expense = 0 AND date >= ? AND date <= ?',
      [startDate.millisecondsSinceEpoch, endDate.millisecondsSinceEpoch],
    );
    return result.first['total'] as double? ?? 0.0;
  }

  Future<int> getTransactionsCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableTransactions}',
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<List<Transaction>> getTransactionsByPaymentType(
    String paymentTypeId,
  ) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'payment_type_id = ?',
      whereArgs: [paymentTypeId],
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<List<Transaction>> getFilteredTransactions({
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    String? paymentTypeId,
    String? eventId,
    String? placeId,
    bool? isExpense,
    int? limit,
    int? offset,
  }) async {
    final db = await _databaseHelper.database;
    final List<String> whereConditions = [];
    final List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereConditions.add('(title LIKE ? OR notes LIKE ? OR amount LIKE ?)');
      whereArgs.addAll(['%$searchQuery%', '%$searchQuery%', '%$searchQuery%']);
    }
    if (startDate != null) {
      whereConditions.add('date >= ?');
      whereArgs.add(startDate.millisecondsSinceEpoch);
    }
    if (endDate != null) {
      whereConditions.add('date <= ?');
      whereArgs.add(endDate.millisecondsSinceEpoch);
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      whereConditions.add('category_id = ?');
      whereArgs.add(categoryId);
    }
    if (accountId != null && accountId.isNotEmpty) {
      whereConditions.add('account_id = ?');
      whereArgs.add(accountId);
    }
    if (paymentTypeId != null && paymentTypeId.isNotEmpty) {
      whereConditions.add('payment_type_id = ?');
      whereArgs.add(paymentTypeId);
    }
    if (eventId != null && eventId.isNotEmpty) {
      whereConditions.add('event_id = ?');
      whereArgs.add(eventId);
    }
    if (placeId != null && placeId.isNotEmpty) {
      whereConditions.add('place_id = ?');
      whereArgs.add(placeId);
    }
    if (isExpense != null) {
      whereConditions.add('is_expense = ?');
      whereArgs.add(isExpense ? 1 : 0);
    }

    String whereClause = whereConditions.isNotEmpty
        ? whereConditions.join(' AND ')
        : '';

    String query = 'SELECT * FROM ${DatabaseHelper.tableTransactions}';
    if (whereClause.isNotEmpty) {
      query += ' WHERE $whereClause';
    }
    query += ' ORDER BY date DESC, created_at DESC';

    if (limit != null) {
      query += ' LIMIT $limit';
      if (offset != null) {
        query += ' OFFSET $offset';
      }
    }

    final List<Map<String, dynamic>> maps = await db.rawQuery(query, whereArgs);
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<int> getTransactionCountByPaymentType(String paymentTypeId) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableTransactions} WHERE payment_type_id = ?',
      [paymentTypeId],
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<int> getFilteredTransactionsCount({
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    String? paymentTypeId,
    String? eventId,
    String? placeId,
    bool? isExpense,
  }) async {
    final db = await _databaseHelper.database;
    final List<String> whereConditions = [];
    final List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereConditions.add('(title LIKE ? OR notes LIKE ? OR amount LIKE ?)');
      whereArgs.addAll(['%$searchQuery%', '%$searchQuery%', '%$searchQuery%']);
    }
    if (startDate != null) {
      whereConditions.add('date >= ?');
      whereArgs.add(startDate.millisecondsSinceEpoch);
    }
    if (endDate != null) {
      whereConditions.add('date <= ?');
      whereArgs.add(endDate.millisecondsSinceEpoch);
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      whereConditions.add('category_id = ?');
      whereArgs.add(categoryId);
    }
    if (accountId != null && accountId.isNotEmpty) {
      whereConditions.add('account_id = ?');
      whereArgs.add(accountId);
    }
    if (paymentTypeId != null && paymentTypeId.isNotEmpty) {
      whereConditions.add('payment_type_id = ?');
      whereArgs.add(paymentTypeId);
    }
    if (eventId != null && eventId.isNotEmpty) {
      whereConditions.add('event_id = ?');
      whereArgs.add(eventId);
    }
    if (placeId != null && placeId.isNotEmpty) {
      whereConditions.add('place_id = ?');
      whereArgs.add(placeId);
    }
    if (isExpense != null) {
      whereConditions.add('is_expense = ?');
      whereArgs.add(isExpense ? 1 : 0);
    }

    String whereClause = whereConditions.isNotEmpty
        ? whereConditions.join(' AND ')
        : '';

    String query =
        'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableTransactions}';
    if (whereClause.isNotEmpty) {
      query += ' WHERE $whereClause';
    }

    final result = await db.rawQuery(query, whereArgs);
    return result.first['count'] as int? ?? 0;
  }

  Future<List<Transaction>> searchTransactions(String query) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableTransactions,
      where: 'title LIKE ? OR notes LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'date DESC, created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }
}
