import 'package:sqflite/sqflite.dart';
import '../models/payment_type.dart';
import 'database_helper.dart';

/// Database operations for PaymentType model
class PaymentTypeDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new payment type
  Future<int> insertPaymentType(PaymentType paymentType) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tablePaymentTypes,
      paymentType.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all payment types
  Future<List<PaymentType>> getAllPaymentTypes() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tablePaymentTypes,
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return PaymentType.fromMap(maps[i]);
    });
  }

  /// Get payment type by ID
  Future<PaymentType?> getPaymentTypeById(String id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tablePaymentTypes,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return PaymentType.fromMap(maps.first);
    }
    return null;
  }

  /// Update an existing payment type
  Future<int> updatePaymentType(PaymentType paymentType) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tablePaymentTypes,
      paymentType.toMap(),
      where: 'id = ?',
      whereArgs: [paymentType.id],
    );
  }

  /// Delete a payment type
  Future<int> deletePaymentType(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tablePaymentTypes,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Search payment types by name
  Future<List<PaymentType>> searchPaymentTypes(String query) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tablePaymentTypes,
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return PaymentType.fromMap(maps[i]);
    });
  }

  /// Get payment types count
  Future<int> getPaymentTypesCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tablePaymentTypes}',
    );

    return result.first['count'] as int? ?? 0;
  }
}
