import 'package:sqflite/sqflite.dart';
import '../models/currency.dart';
import 'database_helper.dart';

/// Database operations for Currency model
class CurrencyDatabase {
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  /// Insert a new currency
  Future<int> insert(Currency currency) async {
    final db = await _databaseHelper.database;
    return await db.insert(
      DatabaseHelper.tableCurrencies,
      currency.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get all currencies ordered by name
  Future<List<Currency>> getAll() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableCurrencies,
      orderBy: 'name ASC',
    );
    return maps.map((m) => Currency.fromMap(m)).toList();
  }

  /// Get currency by ID
  Future<Currency?> getById(String id) async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableCurrencies,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) return Currency.fromMap(maps.first);
    return null;
  }

  /// Get currency by ISO code
  Future<Currency?> getByIsoCode(String isoCode) async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableCurrencies,
      where: 'iso_code = ?',
      whereArgs: [isoCode.toUpperCase()],
      limit: 1,
    );
    if (maps.isNotEmpty) return Currency.fromMap(maps.first);
    return null;
  }

  /// Get the currently selected base currency
  Future<Currency?> getBaseCurrency() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableCurrencies,
      where: 'is_base = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (maps.isNotEmpty) return Currency.fromMap(maps.first);
    return null;
  }

  /// Check if any base currency already exists
  Future<bool> hasBaseCurrency() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM ${DatabaseHelper.tableCurrencies} WHERE is_base = 1',
    );
    return (result.first['cnt'] as int? ?? 0) > 0;
  }

  /// Set a currency as the base currency (clears previous base)
  Future<void> setBaseCurrency(String id) async {
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      // Clear all base flags
      await txn.update(DatabaseHelper.tableCurrencies, {'is_base': 0});
      // Set the new base currency
      await txn.update(
        DatabaseHelper.tableCurrencies,
        {'is_base': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Update a currency
  Future<int> update(Currency currency) async {
    final db = await _databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableCurrencies,
      currency.toMap(),
      where: 'id = ?',
      whereArgs: [currency.id],
    );
  }

  /// Delete a currency
  Future<int> delete(String id) async {
    final db = await _databaseHelper.database;
    return await db.delete(
      DatabaseHelper.tableCurrencies,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Count total currencies
  Future<int> count() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM ${DatabaseHelper.tableCurrencies}',
    );
    return result.first['cnt'] as int? ?? 0;
  }

  /// Seed default currencies — inserts any currency that doesn't already exist.
  /// Safe to call multiple times; only adds missing currencies.
  /// If a base currency already exists, new currencies are inserted without isBase flag.
  Future<void> seedDefaults() async {
    final hasBase = await hasBaseCurrency();

    final defaults = [
      Currency(
        name: 'Indian Rupee',
        isoCode: 'INR',
        symbol: '₹',
        isBase: !hasBase,
      ),
      Currency(name: 'US Dollar', isoCode: 'USD', symbol: '\$'),
      Currency(name: 'Euro', isoCode: 'EUR', symbol: '€'),
      Currency(name: 'British Pound', isoCode: 'GBP', symbol: '£'),
      Currency(name: 'Japanese Yen', isoCode: 'JPY', symbol: '¥'),
      Currency(name: 'Australian Dollar', isoCode: 'AUD', symbol: 'A\$'),
      Currency(name: 'Canadian Dollar', isoCode: 'CAD', symbol: 'C\$'),
      Currency(name: 'Swiss Franc', isoCode: 'CHF', symbol: 'Fr'),
      Currency(name: 'Chinese Yuan', isoCode: 'CNY', symbol: '¥'),
      Currency(name: 'South Korean Won', isoCode: 'KRW', symbol: '₩'),
      Currency(name: 'Singapore Dollar', isoCode: 'SGD', symbol: 'S\$'),
      Currency(name: 'Hong Kong Dollar', isoCode: 'HKD', symbol: 'HK\$'),
      Currency(name: 'New Zealand Dollar', isoCode: 'NZD', symbol: 'NZ\$'),
      Currency(name: 'Swedish Krona', isoCode: 'SEK', symbol: 'kr'),
      Currency(name: 'Norwegian Krone', isoCode: 'NOK', symbol: 'kr'),
      Currency(name: 'Danish Krone', isoCode: 'DKK', symbol: 'kr'),
    ];

    for (final currency in defaults) {
      // Only insert if this currency doesn't already exist
      final existing = await getByIsoCode(currency.isoCode);
      if (existing == null) {
        await insert(currency);
      }
    }
  }
}
