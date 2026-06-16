import 'package:sqflite/sqflite.dart';
import '../models/model.dart';
import 'database_helper.dart';

/// Database operations for Models (transaction templates)
class ModelDatabase {
  static final ModelDatabase _instance = ModelDatabase._internal();
  factory ModelDatabase() => _instance;
  ModelDatabase._internal();

  Future<Database> get _db => DatabaseHelper().database;

  /// Get all models
  Future<List<TransactionModel>> getModels() async {
    final db = await _db;
    final maps = await db.query(
      DatabaseHelper.tableModels,
      orderBy: 'name ASC',
    );
    return maps.map((map) => TransactionModel.fromMap(map)).toList();
  }

  /// Get a single model by ID
  Future<TransactionModel?> getModelById(String id) async {
    final db = await _db;
    final maps = await db.query(
      DatabaseHelper.tableModels,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return TransactionModel.fromMap(maps.first);
  }

  /// Check if a model name already exists (for duplicate prevention)
  Future<bool> modelNameExists(String name, {String? excludeId}) async {
    final db = await _db;
    String where = 'name = ?';
    List<dynamic> whereArgs = [name];
    if (excludeId != null) {
      where += ' AND id != ?';
      whereArgs.add(excludeId);
    }
    final maps = await db.query(
      DatabaseHelper.tableModels,
      where: where,
      whereArgs: whereArgs,
    );
    return maps.isNotEmpty;
  }

  /// Insert a new model
  Future<bool> insertModel(TransactionModel model) async {
    try {
      final db = await _db;
      await db.insert(
        DatabaseHelper.tableModels,
        model.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Update an existing model
  Future<bool> updateModel(TransactionModel model) async {
    try {
      final db = await _db;
      final rows = await db.update(
        DatabaseHelper.tableModels,
        model.toMap(),
        where: 'id = ?',
        whereArgs: [model.id],
      );
      return rows > 0;
    } catch (e) {
      return false;
    }
  }

  /// Delete a model
  Future<bool> deleteModel(String id) async {
    try {
      final db = await _db;
      final rows = await db.delete(
        DatabaseHelper.tableModels,
        where: 'id = ?',
        whereArgs: [id],
      );
      return rows > 0;
    } catch (e) {
      return false;
    }
  }
}
