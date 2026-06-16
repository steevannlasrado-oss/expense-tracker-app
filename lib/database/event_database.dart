import 'package:sqflite/sqflite.dart';
import '../models/event.dart';
import 'database_helper.dart';

/// Database operations for Event model
class EventDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new event
  Future<int> insertEvent(Event event) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableEvents,
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all events ordered by start date
  Future<List<Event>> getAllEvents() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableEvents,
      orderBy: 'start_date DESC',
    );

    return List.generate(maps.length, (i) {
      return Event.fromMap(maps[i]);
    });
  }

  /// Get event by ID
  Future<Event?> getEventById(String id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableEvents,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return Event.fromMap(maps.first);
    }
    return null;
  }

  /// Get events by name (for duplicate checking)
  Future<List<Event>> getEventsByName(String name) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableEvents,
      where: 'name = ?',
      whereArgs: [name],
    );

    return List.generate(maps.length, (i) {
      return Event.fromMap(maps[i]);
    });
  }

  /// Get events that overlap with a given date range and name
  Future<List<Event>> getOverlappingEvents(
    String name,
    DateTime startDate,
    DateTime endDate, {
    String? excludeId,
  }) async {
    final db = await _databaseHelper.database;
    String whereClause = 'name = ? AND start_date <= ? AND end_date >= ?';
    List<dynamic> whereArgs = [
      name,
      endDate.millisecondsSinceEpoch,
      startDate.millisecondsSinceEpoch,
    ];

    if (excludeId != null) {
      whereClause += ' AND id != ?';
      whereArgs.add(excludeId);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableEvents,
      where: whereClause,
      whereArgs: whereArgs,
    );

    return List.generate(maps.length, (i) {
      return Event.fromMap(maps[i]);
    });
  }

  /// Get events that contain a specific date
  Future<List<Event>> getEventsContainingDate(DateTime date) async {
    final db = await _databaseHelper.database;
    final dateMillis = date.millisecondsSinceEpoch;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableEvents,
      where: 'start_date <= ? AND end_date >= ?',
      whereArgs: [dateMillis, dateMillis],
      orderBy: 'start_date ASC',
    );

    return List.generate(maps.length, (i) {
      return Event.fromMap(maps[i]);
    });
  }

  /// Update an existing event
  Future<int> updateEvent(Event event) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableEvents,
      event.toMap(),
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  /// Delete an event
  Future<int> deleteEvent(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableEvents,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Count transactions linked to an event
  Future<int> getTransactionCountForEvent(String eventId) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableTransactions} WHERE event_id = ?',
      [eventId],
    );
    return result.first['count'] as int? ?? 0;
  }

  /// Unlink all transactions from an event (set event_id to NULL)
  Future<int> unlinkTransactionsFromEvent(String eventId) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableTransactions,
      {'event_id': null},
      where: 'event_id = ?',
      whereArgs: [eventId],
    );
  }
}
