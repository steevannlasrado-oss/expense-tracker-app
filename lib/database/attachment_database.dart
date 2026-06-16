import 'package:sqflite/sqflite.dart';
import '../models/attachment.dart';
import 'database_helper.dart';

/// Database operations for Attachment model
class AttachmentDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new attachment
  Future<int> insertAttachment(Attachment attachment) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableAttachments,
      attachment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all attachments for a transaction
  Future<List<Attachment>> getAttachmentsByTransaction(
    String transactionId,
  ) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAttachments,
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'created_at ASC',
    );

    return List.generate(maps.length, (i) {
      return Attachment.fromMap(maps[i]);
    });
  }

  /// Get attachment by ID
  Future<Attachment?> getAttachmentById(String id) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAttachments,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return Attachment.fromMap(maps.first);
    }
    return null;
  }

  /// Get all attachments
  Future<List<Attachment>> getAllAttachments() async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAttachments,
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return Attachment.fromMap(maps[i]);
    });
  }

  /// Get attachments by type string (e.g., 'image', 'file')
  Future<List<Attachment>> getAttachmentsByType(String type) async {
    final db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableAttachments,
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return Attachment.fromMap(maps[i]);
    });
  }

  /// Update an existing attachment
  Future<int> updateAttachment(Attachment attachment) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableAttachments,
      attachment.toMap(),
      where: 'id = ?',
      whereArgs: [attachment.id],
    );
  }

  /// Delete an attachment by ID
  Future<int> deleteAttachment(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableAttachments,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete all attachments for a transaction
  Future<int> deleteAttachmentsByTransaction(String transactionId) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableAttachments,
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
    );
  }

  /// Get attachments count for a transaction
  Future<int> getAttachmentsCountByTransaction(String transactionId) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableAttachments} WHERE transaction_id = ?',
      [transactionId],
    );

    return result.first['count'] as int? ?? 0;
  }

  /// Get total attachments count
  Future<int> getAttachmentsCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM ${DatabaseHelper.tableAttachments}',
    );

    return result.first['count'] as int? ?? 0;
  }

  /// Get total file size for a transaction
  Future<int> getTotalFileSizeByTransaction(String transactionId) async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT SUM(file_size) as total_size FROM ${DatabaseHelper.tableAttachments} WHERE transaction_id = ?',
      [transactionId],
    );

    return result.first['total_size'] as int? ?? 0;
  }
}
