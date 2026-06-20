import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'permission_service.dart';
import '../database/transaction_database.dart';
import '../database/account_database.dart';
import '../database/category_database.dart';
import '../database/payment_type_database.dart';
import '../database/budget_database.dart';
import '../database/recurring_transaction_database.dart';
import '../database/place_database.dart';
import '../database/currency_database.dart';
import '../database/database_helper.dart';
import '../database/attachment_database.dart';
import '../database/event_database.dart';
import '../database/model_database.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/payment_type.dart';
import '../models/transaction.dart';
import '../models/budget.dart';
import '../models/recurring_transaction.dart';
import '../models/place.dart';
import '../models/currency.dart';
import '../models/attachment.dart';
import '../models/event.dart';
import '../models/model.dart';
import '../models/backup_model.dart';

/// Result of a restore operation with detailed per-item results.
class RestoreResult {
  final bool success;
  final int accountsRestored;
  final int categoriesRestored;
  final int paymentTypesRestored;
  final int eventsRestored;
  final int placesRestored;
  final int currenciesRestored;
  final int transactionsRestored;
  final int budgetsRestored;
  final int recurringRestored;
  final int modelsRestored;
  final int attachmentsRestored;
  final int attachmentFilesRestored;
  final List<String> errors;
  final List<String> warnings;

  RestoreResult({
    required this.success,
    this.accountsRestored = 0,
    this.categoriesRestored = 0,
    this.paymentTypesRestored = 0,
    this.eventsRestored = 0,
    this.placesRestored = 0,
    this.currenciesRestored = 0,
    this.transactionsRestored = 0,
    this.budgetsRestored = 0,
    this.recurringRestored = 0,
    this.modelsRestored = 0,
    this.attachmentsRestored = 0,
    this.attachmentFilesRestored = 0,
    this.errors = const [],
    this.warnings = const [],
  });

  int get totalRestored =>
      accountsRestored +
      categoriesRestored +
      paymentTypesRestored +
      eventsRestored +
      placesRestored +
      currenciesRestored +
      transactionsRestored +
      budgetsRestored +
      recurringRestored +
      modelsRestored +
      attachmentsRestored;

  bool get hasErrors => errors.isNotEmpty;
  bool get hasWarnings => warnings.isNotEmpty;
}

/// Service for creating and restoring backups of all app data.
///
/// Backup format: ZIP file containing:
/// - data.json (all records as JSON with metadata)
/// - expense_tracker.db (raw SQLite database)
/// - attachments/ (image and file attachments)
///
/// File naming: expense_tracker_backup_YYYY-MM-DD_HH-MM.zip
class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  static const String _dbName = 'expense_tracker.db';
  static const int _schemaVersion = 7;

  final TransactionDatabase _transactionDb = TransactionDatabase();
  final AccountDatabase _accountDb = AccountDatabase();
  final CategoryDatabase _categoryDb = CategoryDatabase();
  final PaymentTypeDatabase _paymentTypeDb = PaymentTypeDatabase();
  final BudgetDatabase _budgetDb = BudgetDatabase();
  final RecurringTransactionDatabase _recurringDb = RecurringTransactionDatabase();
  final PlaceDatabase _placeDb = PlaceDatabase();
  final CurrencyDatabase _currencyDb = CurrencyDatabase();
  final EventDatabase _eventDb = EventDatabase();
  final ModelDatabase _modelDb = ModelDatabase();

  Future<bool> _requestStoragePermission() async {
    return await PermissionService.requestStoragePermission();
  }

  Future<Directory> _getDefaultBackupDirectory() async {
    final publicDir = Directory('/storage/emulated/0/Documents/ExpenseTracker');
    final backupDir = Directory(p.join(publicDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  Future<File> _getDatabaseFile() async {
    final appDir = await getApplicationDocumentsDirectory();
    return File(p.join(appDir.path, _dbName));
  }

  Future<Directory?> _getAttachmentsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(appDir.path, 'attachments'));
    if (await attachmentsDir.exists()) {
      return attachmentsDir;
    }
    return null;
  }

  /// Create a full backup of all app data.
  Future<File> createBackup({
    int keepCount = 5,
    String? title,
    String? notes,
  }) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied. Please grant storage access in settings.');
      }

      final backupDir = await getBackupDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
      final fileName = 'expense_tracker_backup_$timestamp.zip';
      final backupFile = File(p.join(backupDir.path, fileName));

      final backupModel = await _gatherAllData(
        title: title,
        notes: notes,
      );

      final archive = Archive();

      final jsonData = jsonEncode(backupModel.toMap());
      final jsonBytes = utf8.encode(jsonData);
      archive.addFile(ArchiveFile('data.json', jsonBytes.length, jsonBytes));

      final dbFile = await _getDatabaseFile();
      if (await dbFile.exists()) {
        final dbBytes = await dbFile.readAsBytes();
        archive.addFile(ArchiveFile(_dbName, dbBytes.length, dbBytes));
      }

      final attachmentsDir = await _getAttachmentsDirectory();
      if (attachmentsDir != null) {
        await _addAttachmentsToArchive(archive, attachmentsDir);
      }

      final zipData = ZipEncoder().encode(archive);
      if (zipData == null) {
        throw Exception('Failed to create ZIP archive');
      }

      await backupFile.writeAsBytes(zipData);
      await deleteOldBackups(keepCount: keepCount);

      return backupFile;
    } catch (e) {
      rethrow;
    }
  }

  /// Create a JSON-only backup (fallback if ZIP fails)
  Future<File> createJsonBackup({String? title, String? notes}) async {
    try {
      final backupDir = await getBackupDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
      final fileName = 'expense_tracker_backup_$timestamp.json';
      final backupFile = File(p.join(backupDir.path, fileName));

      final backupModel = await _gatherAllData(title: title, notes: notes);
      final jsonData = const JsonEncoder.withIndent('  ').convert(backupModel.toMap());

      await backupFile.writeAsString(jsonData);
      return backupFile;
    } catch (e) {
      rethrow;
    }
  }

  /// Gather all data from all databases into a typed BackupModel
  Future<BackupModel> _gatherAllData({String? title, String? notes}) async {
    final accounts = await _accountDb.getAllAccounts();
    final categories = await _categoryDb.getAllCategories();
    final paymentTypes = await _paymentTypeDb.getAllPaymentTypes();
    final events = await _eventDb.getAllEvents();
    final places = await _placeDb.getAll();
    final currencies = await _currencyDb.getAll();
    final transactions = await _transactionDb.getAllTransactions();
    final budgets = await _budgetDb.getAllBudgets();
    final recurringTransactions = await _recurringDb.getAll();
    final models = await _modelDb.getModels();
    final attachmentDb = AttachmentDatabase();
    final attachments = await attachmentDb.getAllAttachments();

    final attachmentsDir = await _getAttachmentsDirectory();
    final attachmentPaths = <String>[];
    if (attachmentsDir != null) {
      await for (final entity in attachmentsDir.list()) {
        if (entity is File) {
          attachmentPaths.add(p.basename(entity.path));
        }
      }
    }

    final recordCounts = <String, int>{
      'accounts': accounts.length,
      'categories': categories.length,
      'paymentTypes': paymentTypes.length,
      'events': events.length,
      'places': places.length,
      'currencies': currencies.length,
      'transactions': transactions.length,
      'budgets': budgets.length,
      'recurringTransactions': recurringTransactions.length,
      'models': models.length,
      'attachments': attachments.length,
    };

    return BackupModel(
      version: _schemaVersion,
      appVersion: '1.0.0',
      exportedAt: DateTime.now().toIso8601String(),
      title: title,
      notes: notes,
      deviceInfo: Platform.operatingSystem,
      recordCounts: recordCounts,
      accounts: accounts.map((a) => a.toMap()).toList(),
      categories: categories.map((c) => c.toMap()).toList(),
      paymentTypes: paymentTypes.map((pt) => pt.toMap()).toList(),
      events: events.map((e) => e.toMap()).toList(),
      places: places.map((pl) => pl.toMap()).toList(),
      currencies: currencies.map((c) => c.toMap()).toList(),
      transactions: transactions.map((t) => t.toMap()).toList(),
      budgets: budgets.map((b) => b.toMap()).toList(),
      recurringTransactions: recurringTransactions.map((r) => r.toMap()).toList(),
      models: models.map((m) => m.toMap()).toList(),
      attachments: attachments.map((a) => a.toMap()).toList(),
      attachmentFiles: attachmentPaths,
    );
  }

  /// Add attachment files to the ZIP archive
  Future<void> _addAttachmentsToArchive(Archive archive, Directory attachmentsDir) async {
    await for (final entity in attachmentsDir.list()) {
      if (entity is File) {
        try {
          final bytes = await entity.readAsBytes();
          final relativePath = p.join('attachments', p.basename(entity.path));
          archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
        } catch (_) {
          // Skip files that can't be read
        }
      }
    }
  }

  /// Restore data from a backup file.
  Future<RestoreResult> restoreBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found: $filePath');
      }

      final extension = p.extension(filePath).toLowerCase();

      if (extension == '.zip') {
        return await _restoreFromZip(file);
      } else if (extension == '.json') {
        return await _restoreFromJson(file);
      } else {
        throw Exception('Unsupported backup format: $extension');
      }
    } catch (e) {
      return RestoreResult(
        success: false,
        errors: ['Restore failed: ${e.toString()}'],
      );
    }
  }

  /// Restore from a ZIP backup file
  Future<RestoreResult> _restoreFromZip(File zipFile) async {
    try {
      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      final dataFile = archive.findFile('data.json');
      if (dataFile == null) {
        return RestoreResult(
          success: false,
          errors: ['Invalid backup: data.json not found in archive'],
        );
      }

      final jsonString = utf8.decode(dataFile.content as List<int>);
      final backupData = jsonDecode(jsonString) as Map<String, dynamic>;
      final backupModel = BackupModel.fromMap(backupData);

      _validateBackupData(backupData);

      final result = await _restoreDataToDatabases(backupModel);
      final filesRestored = await _restoreAttachmentsFromArchive(archive);

      return RestoreResult(
        success: true,
        accountsRestored: result.accountsRestored,
        categoriesRestored: result.categoriesRestored,
        paymentTypesRestored: result.paymentTypesRestored,
        eventsRestored: result.eventsRestored,
        placesRestored: result.placesRestored,
        currenciesRestored: result.currenciesRestored,
        transactionsRestored: result.transactionsRestored,
        budgetsRestored: result.budgetsRestored,
        recurringRestored: result.recurringRestored,
        modelsRestored: result.modelsRestored,
        attachmentsRestored: result.attachmentsRestored,
        attachmentFilesRestored: filesRestored,
        errors: result.errors,
        warnings: result.warnings,
      );
    } catch (e) {
      return RestoreResult(
        success: false,
        errors: ['ZIP restore failed: ${e.toString()}'],
      );
    }
  }

  /// Restore from a JSON backup file
  Future<RestoreResult> _restoreFromJson(File jsonFile) async {
    try {
      final jsonString = await jsonFile.readAsString();
      final backupData = jsonDecode(jsonString) as Map<String, dynamic>;
      final backupModel = BackupModel.fromMap(backupData);

      _validateBackupData(backupData);

      final result = await _restoreDataToDatabases(backupModel);

      return RestoreResult(
        success: true,
        accountsRestored: result.accountsRestored,
        categoriesRestored: result.categoriesRestored,
        paymentTypesRestored: result.paymentTypesRestored,
        eventsRestored: result.eventsRestored,
        placesRestored: result.placesRestored,
        currenciesRestored: result.currenciesRestored,
        transactionsRestored: result.transactionsRestored,
        budgetsRestored: result.budgetsRestored,
        recurringRestored: result.recurringRestored,
        modelsRestored: result.modelsRestored,
        attachmentsRestored: result.attachmentsRestored,
        errors: result.errors,
        warnings: result.warnings,
      );
    } catch (e) {
      return RestoreResult(
        success: false,
        errors: ['JSON restore failed: ${e.toString()}'],
      );
    }
  }

  /// Validate backup data format and version
  void _validateBackupData(Map<String, dynamic> data) {
    if (!data.containsKey('version')) {
      throw Exception('Invalid backup: missing version field');
    }

    final version = data['version'] as int?;
    if (version == null || version < 1) {
      throw Exception('Invalid backup: unsupported version $version');
    }

    final requiredFields = ['accounts', 'categories', 'paymentTypes', 'transactions'];
    for (final field in requiredFields) {
      if (!data.containsKey(field)) {
        throw Exception('Invalid backup: missing $field data');
      }
    }
  }

  /// Clear all data from all databases before restore.
  Future<void> _clearAllData() async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    // Delete in reverse dependency order
    await db.delete(DatabaseHelper.tableAttachments);
    await db.delete(DatabaseHelper.tableTransactions);
    await db.delete(DatabaseHelper.tableRecurringTransactions);
    await db.delete(DatabaseHelper.tableBudgets);
    await db.delete(DatabaseHelper.tableModels);
    await db.delete(DatabaseHelper.tableEvents);
    await db.delete(DatabaseHelper.tablePlaces);
    await db.delete(DatabaseHelper.tableCurrencies);
    await db.delete(DatabaseHelper.tablePaymentTypes);
    await db.delete(DatabaseHelper.tableCategories);
    await db.delete(DatabaseHelper.tableAccounts);
  }

  /// Restore data from BackupModel to all databases in correct dependency order:
  /// Accounts → Categories → PaymentTypes → Events → Places → Currencies → Transactions → Budgets → Recurring → Attachments
  Future<RestoreResult> _restoreDataToDatabases(BackupModel backup) async {
    final errors = <String>[];
    final warnings = <String>[];

    await _clearAllData();

    int accountsRestored = 0;
    int categoriesRestored = 0;
    int paymentTypesRestored = 0;
    int eventsRestored = 0;
    int placesRestored = 0;
    int currenciesRestored = 0;
    int transactionsRestored = 0;
    int budgetsRestored = 0;
    int recurringRestored = 0;
    int modelsRestored = 0;
    int attachmentsRestored = 0;

    // 1. Accounts (no dependencies)
    for (final data in backup.accounts) {
      try {
        final account = Account.fromMap(data);
        await _accountDb.insertAccount(account);
        accountsRestored++;
      } catch (e) {
        errors.add('Account "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 2. Categories (may reference parent categories)
    for (final data in backup.categories) {
      try {
        final category = Category.fromMap(data);
        await _categoryDb.insertCategory(category);
        categoriesRestored++;
      } catch (e) {
        errors.add('Category "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 3. PaymentTypes (no dependencies)
    for (final data in backup.paymentTypes) {
      try {
        final pt = PaymentType.fromMap(data);
        await _paymentTypeDb.insertPaymentType(pt);
        paymentTypesRestored++;
      } catch (e) {
        errors.add('PaymentType "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 4. Events (no dependencies, but transactions reference them)
    for (final data in backup.events) {
      try {
        final event = Event.fromMap(data);
        await _eventDb.insertEvent(event);
        eventsRestored++;
      } catch (e) {
        errors.add('Event "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 5. Places (no dependencies, but transactions reference them)
    for (final data in backup.places) {
      try {
        final place = Place.fromMap(data);
        await _placeDb.insert(place);
        placesRestored++;
      } catch (e) {
        errors.add('Place "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 6. Currencies (no dependencies)
    for (final data in backup.currencies) {
      try {
        final currency = Currency.fromMap(data);
        await _currencyDb.insert(currency);
        currenciesRestored++;
      } catch (e) {
        errors.add('Currency "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 7. Transactions (depend on accounts, categories, paymentTypes, events, places)
    for (final data in backup.transactions) {
      try {
        final tx = Transaction.fromMap(data);
        await _transactionDb.insertTransaction(tx);
        transactionsRestored++;
      } catch (e) {
        errors.add('Transaction "${data['title'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 8. Budgets (depend on categories)
    for (final data in backup.budgets) {
      try {
        final budget = Budget.fromMap(data);
        await _budgetDb.insertBudget(budget);
        budgetsRestored++;
      } catch (e) {
        errors.add('Budget "${data['id']}": ${e.toString()}');
      }
    }

    // 9. Recurring Transactions (depend on accounts, categories, paymentTypes)
    for (final data in backup.recurringTransactions) {
      try {
        final rt = RecurringTransaction.fromMap(data);
        await _recurringDb.insert(rt);
        recurringRestored++;
      } catch (e) {
        errors.add('RecurringTransaction "${data['id']}": ${e.toString()}');
      }
    }

    // 10. Models (transaction templates, no dependencies)
    for (final data in backup.models) {
      try {
        final model = TransactionModel.fromMap(data);
        await _modelDb.insertModel(model);
        modelsRestored++;
      } catch (e) {
        errors.add('Model "${data['name'] ?? data['id']}": ${e.toString()}');
      }
    }

    // 11. Attachments (depend on transactions)
    final attachmentDb = AttachmentDatabase();
    for (final data in backup.attachments) {
      try {
        final att = Attachment.fromMap(data);
        await attachmentDb.insertAttachment(att);
        attachmentsRestored++;
      } catch (e) {
        errors.add('Attachment "${data['id']}": ${e.toString()}');
      }
    }

    // Warnings for missing references
    if (eventsRestored < backup.events.length) {
      warnings.add('${backup.events.length - eventsRestored} events failed to restore');
    }
    if (modelsRestored < backup.models.length) {
      warnings.add('${backup.models.length - modelsRestored} models failed to restore');
    }

    return RestoreResult(
      success: errors.isEmpty,
      accountsRestored: accountsRestored,
      categoriesRestored: categoriesRestored,
      paymentTypesRestored: paymentTypesRestored,
      eventsRestored: eventsRestored,
      placesRestored: placesRestored,
      currenciesRestored: currenciesRestored,
      transactionsRestored: transactionsRestored,
      budgetsRestored: budgetsRestored,
      recurringRestored: recurringRestored,
      modelsRestored: modelsRestored,
      attachmentsRestored: attachmentsRestored,
      errors: errors,
      warnings: warnings,
    );
  }

  /// Restore attachment files from ZIP archive
  Future<int> _restoreAttachmentsFromArchive(Archive archive) async {
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(appDir.path, 'attachments'));
    if (!await attachmentsDir.exists()) {
      await attachmentsDir.create(recursive: true);
    }

    int restored = 0;
    for (final file in archive) {
      if (file.name.startsWith('attachments/') && file.isFile) {
        try {
          final fileName = p.basename(file.name);
          final outputFile = File(p.join(attachmentsDir.path, fileName));
          await outputFile.writeAsBytes(file.content as List<int>);
          restored++;
        } catch (_) {
          // Skip files that can't be written
        }
      }
    }
    return restored;
  }

  /// Get list of available backup files with metadata
  Future<List<BackupInfo>> getBackupList() async {
    try {
      final backupDir = await getBackupDirectory();
      final backups = <BackupInfo>[];

      await for (final entity in backupDir.list()) {
        if (entity is File) {
          final stat = await entity.stat();
          backups.add(BackupInfo(
            filePath: entity.path,
            fileName: p.basename(entity.path),
            sizeBytes: stat.size,
            createdAt: stat.modified,
          ));
        }
      }

      backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return backups;
    } catch (e) {
      return [];
    }
  }

  static Future<String?> getCustomBackupPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('custom_backup_path');
  }

  static Future<void> setCustomBackupPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('custom_backup_path', path);
  }

  static Future<void> clearCustomBackupPath() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('custom_backup_path');
  }

  Future<Directory> getBackupDirectory() async {
    final customPath = await getCustomBackupPath();
    if (customPath != null) {
      final customDir = Directory(customPath);
      if (await customDir.exists()) {
        final backupDir = Directory(p.join(customPath, 'backups'));
        if (!await backupDir.exists()) {
          await backupDir.create(recursive: true);
        }
        return backupDir;
      }
    }
    return await _getDefaultBackupDirectory();
  }

  Future<int> deleteOldBackups({int keepCount = 5}) async {
    final backups = await getBackupList();
    if (backups.length <= keepCount) return 0;

    int deleted = 0;
    for (final backup in backups.skip(keepCount)) {
      try {
        await File(backup.filePath).delete();
        deleted++;
      } catch (_) {}
    }
    return deleted;
  }
}

class BackupInfo {
  final String filePath;
  final String fileName;
  final int sizeBytes;
  final DateTime createdAt;

  BackupInfo({
    required this.filePath,
    required this.fileName,
    required this.sizeBytes,
    required this.createdAt,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}