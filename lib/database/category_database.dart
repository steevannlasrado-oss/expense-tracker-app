import 'package:sqflite/sqflite.dart';
import '../models/category.dart';
import 'database_helper.dart';

/// Database operations for Category model
class CategoryDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new category
  Future<int> insertCategory(Category category) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableCategories,
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all categories
  Future<List<Category>> getAllCategories() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableCategories,
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return Category.fromMap(maps[i]);
    });
  }

  /// Get categories by type (income/expense)
  Future<List<Category>> getCategoriesByType(CategoryType type) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableCategories,
      where: 'type = ?',
      whereArgs: [type.name],
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return Category.fromMap(maps[i]);
    });
  }

  /// Get category by ID
  Future<Category?> getCategoryById(String id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableCategories,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return Category.fromMap(maps.first);
    }
    return null;
  }

  /// Get child categories for a parent category
  Future<List<Category>> getChildCategories(String parentId) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableCategories,
      where: 'parent_id = ?',
      whereArgs: [parentId],
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return Category.fromMap(maps[i]);
    });
  }

  /// Get root categories (categories without parent)
  Future<List<Category>> getRootCategories() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableCategories,
      where: 'parent_id IS NULL',
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return Category.fromMap(maps[i]);
    });
  }

  /// Update an existing category
  Future<int> updateCategory(Category category) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableCategories,
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  /// Delete a category
  Future<int> deleteCategory(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableCategories,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete all categories
  Future<int> deleteAllCategories() async {
    final db = await _databaseHelper.database;
    return await db.delete(DatabaseHelper.tableCategories);
  }

  /// Search categories by name
  Future<List<Category>> searchCategories(String query) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableCategories,
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return Category.fromMap(maps[i]);
    });
  }

  /// Get categories count by type
  Future<int> getCategoriesCountByType(CategoryType type) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableCategories} WHERE type = ?',
      [type.name],
    );

    return result.first['count'] as int? ?? 0;
  }

  /// Get total categories count
  Future<int> getCategoriesCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableCategories}',
    );

    return result.first['count'] as int? ?? 0;
  }
}
