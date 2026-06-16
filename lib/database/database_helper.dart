import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../models/category.dart';

/// Database helper class for managing SQLite database
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  static const String _databaseName = 'expense_tracker.db';
  static const int _databaseVersion = 9;

  // Table names
  static const String tableAccounts = 'accounts';
  static const String tableCategories = 'categories';
  static const String tablePaymentTypes = 'payment_types';
  static const String tableTransactions = 'transactions';
  static const String tableAttachments = 'attachments';
  static const String tableBudgets = 'budgets';
  static const String tableRecurringTransactions = 'recurring_transactions';
  static const String tablePlaces = 'places';
  static const String tableCurrencies = 'currencies';
  static const String tableEvents = 'events';
  static const String tableModels = 'models';

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  /// Get database instance
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// Initialize database
  Future<Database> _initDatabase() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create database tables
  Future<void> _onCreate(Database db, int version) async {
    // Create accounts table
    await db.execute('''
      CREATE TABLE $tableAccounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        icon TEXT NOT NULL DEFAULT 'account_balance_wallet',
        balance REAL NOT NULL DEFAULT 0.0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // Create categories table
    await db.execute('''
      CREATE TABLE $tableCategories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        type TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT 'category',
        color TEXT NOT NULL DEFAULT '#2196F3',
        parent_id TEXT,
        is_internal INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (parent_id) REFERENCES $tableCategories (id) ON DELETE SET NULL
      )
    ''');

    // Create payment_types table
    await db.execute('''
      CREATE TABLE $tablePaymentTypes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        icon TEXT NOT NULL DEFAULT 'payment',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // Create transactions table
    await db.execute('''
      CREATE TABLE $tableTransactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT NOT NULL,
        account_id TEXT NOT NULL,
        payment_type_id TEXT NOT NULL,
        place_id TEXT,
        event_id TEXT,
        date INTEGER NOT NULL,
        notes TEXT,
        is_expense INTEGER NOT NULL DEFAULT 1,
        transfer_id TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE RESTRICT,
        FOREIGN KEY (account_id) REFERENCES $tableAccounts (id) ON DELETE RESTRICT,
        FOREIGN KEY (payment_type_id) REFERENCES $tablePaymentTypes (id) ON DELETE RESTRICT,
        FOREIGN KEY (place_id) REFERENCES $tablePlaces (id) ON DELETE SET NULL,
        FOREIGN KEY (event_id) REFERENCES $tableEvents (id) ON DELETE SET NULL
      )
    ''');

    // Create indexes for better performance
    await db.execute(
      'CREATE INDEX idx_transactions_date ON $tableTransactions (date)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON $tableTransactions (category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_account ON $tableTransactions (account_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_place ON $tableTransactions (place_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_event ON $tableTransactions (event_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_transfer ON $tableTransactions (transfer_id)',
    );

    // Create attachments table
    await db.execute('''
      CREATE TABLE $tableAttachments (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        file_path TEXT NOT NULL,
        type TEXT NOT NULL,
        file_name TEXT,
        file_size INTEGER,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (transaction_id) REFERENCES $tableTransactions (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_attachments_transaction ON $tableAttachments (transaction_id)',
    );

    // Create budgets table
    await db.execute('''
      CREATE TABLE $tableBudgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        amount REAL NOT NULL,
        month INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE CASCADE,
        UNIQUE(category_id, month)
      )
    ''');

    await db.execute('CREATE INDEX idx_budgets_month ON $tableBudgets (month)');
    await db.execute(
      'CREATE INDEX idx_budgets_category ON $tableBudgets (category_id)',
    );

    // Create recurring_transactions table
    await db.execute('''
      CREATE TABLE $tableRecurringTransactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT NOT NULL,
        account_id TEXT NOT NULL,
        payment_type_id TEXT NOT NULL,
        notes TEXT,
        is_expense INTEGER NOT NULL DEFAULT 1,
        recurrence_type TEXT NOT NULL,
        interval INTEGER NOT NULL DEFAULT 1,
        start_date INTEGER NOT NULL,
        end_date INTEGER,
        last_generated_date INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE CASCADE,
        FOREIGN KEY (account_id) REFERENCES $tableAccounts (id) ON DELETE CASCADE,
        FOREIGN KEY (payment_type_id) REFERENCES $tablePaymentTypes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_recurring_active ON $tableRecurringTransactions (is_active)',
    );
    await db.execute(
      'CREATE INDEX idx_recurring_last_gen ON $tableRecurringTransactions (last_generated_date)',
    );

    // Create places table
    await db.execute('''
      CREATE TABLE $tablePlaces (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        address TEXT,
        latitude REAL,
        longitude REAL,
        notes TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_places_name ON $tablePlaces (name)');

    // Create currencies table
    await db.execute('''
      CREATE TABLE $tableCurrencies (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        iso_code TEXT NOT NULL UNIQUE,
        symbol TEXT NOT NULL,
        is_base INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_currencies_iso ON $tableCurrencies (iso_code)',
    );
    await db.execute(
      'CREATE INDEX idx_currencies_base ON $tableCurrencies (is_base)',
    );

    // Create events table
    await db.execute('''
      CREATE TABLE $tableEvents (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        start_date INTEGER NOT NULL,
        end_date INTEGER NOT NULL,
        note TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_events_name ON $tableEvents (name)');
    await db.execute(
      'CREATE INDEX idx_events_dates ON $tableEvents (start_date, end_date)',
    );

    // Create models table (transaction templates)
    await db.execute('''
      CREATE TABLE $tableModels (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        default_amount REAL,
        account_id TEXT,
        category_id TEXT,
        payment_type_id TEXT,
        place_id TEXT,
        notes TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (account_id) REFERENCES $tableAccounts (id) ON DELETE SET NULL,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE SET NULL,
        FOREIGN KEY (payment_type_id) REFERENCES $tablePaymentTypes (id) ON DELETE SET NULL,
        FOREIGN KEY (place_id) REFERENCES $tablePlaces (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_models_name ON $tableModels (name)');

    // Insert default data
    await _insertDefaultData(db);
  }

  /// Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE $tableBudgets (
          id TEXT PRIMARY KEY,
          category_id TEXT NOT NULL,
          amount REAL NOT NULL,
          month INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE CASCADE,
          UNIQUE(category_id, month)
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_budgets_month ON $tableBudgets (month)',
      );
      await db.execute(
        'CREATE INDEX idx_budgets_category ON $tableBudgets (category_id)',
      );
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE $tableRecurringTransactions (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          amount REAL NOT NULL,
          category_id TEXT NOT NULL,
          account_id TEXT NOT NULL,
          payment_type_id TEXT NOT NULL,
          notes TEXT,
          is_expense INTEGER NOT NULL DEFAULT 1,
          recurrence_type TEXT NOT NULL,
          interval INTEGER NOT NULL DEFAULT 1,
          start_date INTEGER NOT NULL,
          end_date INTEGER,
          last_generated_date INTEGER,
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE CASCADE,
          FOREIGN KEY (account_id) REFERENCES $tableAccounts (id) ON DELETE CASCADE,
          FOREIGN KEY (payment_type_id) REFERENCES $tablePaymentTypes (id) ON DELETE CASCADE
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_recurring_active ON $tableRecurringTransactions (is_active)',
      );
      await db.execute(
        'CREATE INDEX idx_recurring_last_gen ON $tableRecurringTransactions (last_generated_date)',
      );
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE $tablePlaces (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          address TEXT,
          latitude REAL,
          longitude REAL,
          notes TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_places_name ON $tablePlaces (name)');
      await db.execute(
        'ALTER TABLE $tableTransactions ADD COLUMN place_id TEXT',
      );
      await db.execute(
        'CREATE INDEX idx_transactions_place ON $tableTransactions (place_id)',
      );
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE $tableCurrencies (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          iso_code TEXT NOT NULL UNIQUE,
          symbol TEXT NOT NULL,
          is_base INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_currencies_iso ON $tableCurrencies (iso_code)',
      );
      await db.execute(
        'CREATE INDEX idx_currencies_base ON $tableCurrencies (is_base)',
      );
    }
    if (oldVersion < 6) {
      await db.execute(
        'ALTER TABLE $tableTransactions ADD COLUMN transfer_id TEXT',
      );
      await db.execute(
        'CREATE INDEX idx_transactions_transfer ON $tableTransactions (transfer_id)',
      );
    }
    if (oldVersion < 7) {
      await db.execute('''
        CREATE TABLE $tableEvents (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          start_date INTEGER NOT NULL,
          end_date INTEGER NOT NULL,
          note TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_events_name ON $tableEvents (name)');
      await db.execute(
        'CREATE INDEX idx_events_dates ON $tableEvents (start_date, end_date)',
      );
      await db.execute(
        'ALTER TABLE $tableTransactions ADD COLUMN event_id TEXT',
      );
      await db.execute(
        'CREATE INDEX idx_transactions_event ON $tableTransactions (event_id)',
      );
    }
    if (oldVersion < 8) {
      await db.execute('''
        CREATE TABLE $tableModels (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL UNIQUE,
          default_amount REAL,
          account_id TEXT,
          category_id TEXT,
          payment_type_id TEXT,
          place_id TEXT,
          notes TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (account_id) REFERENCES $tableAccounts (id) ON DELETE SET NULL,
          FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE SET NULL,
          FOREIGN KEY (payment_type_id) REFERENCES $tablePaymentTypes (id) ON DELETE SET NULL,
          FOREIGN KEY (place_id) REFERENCES $tablePlaces (id) ON DELETE SET NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_models_name ON $tableModels (name)');
    }
    if (oldVersion < 9) {
      // Add is_internal column to categories table
      await db.execute(
        'ALTER TABLE $tableCategories ADD COLUMN is_internal INTEGER NOT NULL DEFAULT 0',
      );
      // Insert the internal Transfer category
      await db.insert(tableCategories, {
        'id': transferCategoryId,
        'name': 'Transfer',
        'description': 'Internal category for transfers between accounts',
        'type': 'expense',
        'icon': 'swap_horiz',
        'color': '#2196F3',
        'parent_id': null,
        'is_internal': 1,
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  /// Insert default data
  Future<void> _insertDefaultData(Database db) async {
    // Default accounts
    await db.insert(tableAccounts, {
      'id': 'default_cash',
      'name': 'Cash',
      'description': 'Physical cash wallet',
      'icon': 'account_balance_wallet',
      'balance': 0.0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await db.insert(tableAccounts, {
      'id': 'default_bank',
      'name': 'Bank Account',
      'description': 'Primary bank account',
      'icon': 'account_balance',
      'balance': 0.0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    // Default categories
    await db.insert(tableCategories, {
      'id': 'default_food',
      'name': 'Food & Dining',
      'description': 'Restaurants, groceries, and food expenses',
      'type': 'expense',
      'icon': 'restaurant',
      'color': '#FF5722',
      'parent_id': null,
      'is_internal': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await db.insert(tableCategories, {
      'id': 'default_transport',
      'name': 'Transportation',
      'description': 'Public transport, fuel, and vehicle expenses',
      'type': 'expense',
      'icon': 'directions_car',
      'color': '#2196F3',
      'parent_id': null,
      'is_internal': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await db.insert(tableCategories, {
      'id': 'default_salary',
      'name': 'Salary',
      'description': 'Monthly salary and wages',
      'type': 'income',
      'icon': 'work',
      'color': '#4CAF50',
      'parent_id': null,
      'is_internal': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    // Internal Transfer category
    await db.insert(tableCategories, {
      'id': transferCategoryId,
      'name': 'Transfer',
      'description': 'Internal category for transfers between accounts',
      'type': 'expense',
      'icon': 'swap_horiz',
      'color': '#2196F3',
      'parent_id': null,
      'is_internal': 1,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    // Default payment types
    await db.insert(tablePaymentTypes, {
      'id': 'default_cash_payment',
      'name': 'Cash',
      'description': 'Payment made with physical cash',
      'icon': 'money',
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await db.insert(tablePaymentTypes, {
      'id': 'default_card_payment',
      'name': 'Card',
      'description': 'Payment made with debit or credit card',
      'icon': 'credit_card',
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await db.insert(tablePaymentTypes, {
      'id': 'default_upi_payment',
      'name': 'UPI',
      'description': 'Payment made through UPI',
      'icon': 'smartphone',
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Close database connection
  Future<void> close() async {
    final db = await database;
    db.close();
  }

  /// Delete database (for testing/reset purposes)
  Future<void> deleteDatabase() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, _databaseName);
    await File(path).delete();
    _database = null;
  }
}
