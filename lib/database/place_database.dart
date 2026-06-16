import 'package:sqflite/sqflite.dart';
import '../models/place.dart';
import 'database_helper.dart';

/// Database operations for Place model
class PlaceDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new place
  Future<int> insert(Place place) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tablePlaces,
      place.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all places ordered by name
  Future<List<Place>> getAll() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tablePlaces,
      orderBy: 'name ASC',
    );
    return maps.map((m) => Place.fromMap(m)).toList();
  }

  /// Get place by ID
  Future<Place?> getById(String id) async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tablePlaces,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) return Place.fromMap(maps.first);
    return null;
  }

  /// Update a place
  Future<int> update(Place place) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tablePlaces,
      place.toMap(),
      where: 'id = ?',
      whereArgs: [place.id],
    );
  }

  /// Delete a place
  Future<int> delete(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tablePlaces,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Count transactions linked to a place
  Future<int> countTransactionsWithPlace(String placeId) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM ${DatabaseHelper.tableTransactions} WHERE place_id = ?',
      [placeId],
    );
    return result.first['cnt'] as int? ?? 0;
  }
}
