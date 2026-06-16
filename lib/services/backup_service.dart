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
import '../models/account.dart';
import '../models/category.dart';
import '../models/payment_type.dart';
import '../models/transaction.dart';
import '../models/budget.dart';
import '../models/recurring_transaction.dart';
import '../models/place.dart';
import '../models/currency.dart';
import '../models/attachment.dart';

/// Service for creating and restoring backups of all app data.
///
/// Backup format: ZIP file containing:
/// - data.json (all records as JSON)
/// - expense_tracker.db (raw SQLite database)
/// - attachments/ (image files)
///
/// File naming: expense_tracker_backup_YYYY-MM-DD_HH-MM.zip
class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  static const String _dbName = 'expense_tracker.db';
  static const int _schemaVersion = 6;

  final TransactionDatabase _transactionDb = TransactionDatabase();
  final AccountDatabase _accountDb = AccountDatabase();
  final CategoryDatabase _categoryDb = CategoryDatabase();
  final PaymentTypeDatabase _paymentTypeDb = PaymentTypeDatabase();
  final BudgetDatabase _budgetDb = BudgetDatabase();
  final RecurringTransactionDatabase _recurringDb = RecurringTransactionDatabase();
  final PlaceDatabase _placeDb = PlaceDatabase();
  final CurrencyDatabase _currencyDb = CurrencyDatabase();

  /// Request storage permission — delegates to shared PermissionService.
  Future<bool> _requestStoragePermission() async {
    return await PermissionService.requestStoragePermission();
  }

  /// Get the backup directory (app documents/backups/)
  Future<Directory> _getBackupDirectory() async {
    final publicDir = Directory('/storage/emulated/0/Documents/ExpenseTracker');
    final backupDir = Directory(p.join(publicDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Get the database file
  Future<File> _getDatabaseFile() async {
    final appDir = await getApplicationDocumentsDirectory();
    return File(p.join(appDir.path, _dbName));
  }

  /// Get the attachments directory
  Future<Directory?> _getAttachmentsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(appDir.path, 'attachments'));
    if (await attachmentsDir.exists()) {
      return attachmentsDir;
    }
    return null;
  }

  /// Create a full backup of all app data.
  Future<File> createBackup({int keepCount = 5}) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied. Please grant storage access in settings.');
      }

      final backupDir = await getBackupDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
      final fileName = 'expense_tracker_backup_$timestamp.zip';
      final backupFile = File(p.join(backupDir.path, fileName));

      final backupData = await _gatherAllData();

      final archive = Archive();

      final jsonData = jsonEncode(backupData);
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
  Future<File> createJsonBackup() async {
    try {
      final backupDir = await _getBackupDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
      final fileName = 'expense_tracker_backup_$timestamp.json';
      final backupFile = File(p.join(backupDir.path, fileName));

      final backupData = await _gatherAllData();
      final jsonData = const JsonEncoder.withIndent('  ').convert(backupData);

      await backupFile.writeAsString(jsonData);
      return backupFile;
    } catch (e) {
      rethrow;
    }
  }

  /// Gather all data from all databases into a single map
  Future<Map<String, dynamic>> _gatherAllData() async {
    final accounts = await _accountDb.getAllAccounts();
    final categories = await _categoryDb.getAllCategories();
    final paymentTypes = await _paymentTypeDb.getAllPaymentTypes();
    final transactions = await _transactionDb.getAllTransactions();
    final budgets = await _budgetDb.getAllBudgets();
    final recurringTransactions = await _recurringDb.getAll();
    final places = await _placeDb.getAll();
    final currencies = await _currencyDb.getAll();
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

    return {
      'version': _schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'appVersion': '1.0.0',
      'accounts': accounts.map((a) => a.toMap()).toList(),
      'categories': categories.map((c) => c.toMap()).toList(),
      'paymentTypes': paymentTypes.map((pt) => pt.toMap()).toList(),
      'transactions': transactions.map((t) => t.toMap()).toList(),
      'budgets': budgets.map((b) => b.toMap()).toList(),
      'recurringTransactions': recurringTransactions.map((r) => r.toMap()).toList(),
      'places': places.map((pl) => pl.toMap()).toList(),
      'currencies': currencies.map((c) => c.toMap()).toList(),
      'attachments': attachments.map((a) => a.toMap()).toList(),
      'attachmentFiles': attachmentPaths,
    };
  }

  /// Add attachment files to the ZIP archive
  Future<void> _addAttachmentsToArchive(Archive archive, Directory attachmentsDir) async {
    await for (final entity in attachmentsDir.list()) {
      if (entity is File) {
        final bytes = await entity.readAsBytes();
        final relativePath = p.join('attachments', p.basename(entity.path));
        archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
      }
    }
  }

  /// Restore data from a backup file.
  Future<bool> restoreBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found');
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
      rethrow;
    }
  }

  /// Restore from a ZIP backup file
  Future<bool> _restoreFromZip(File zipFile) async {
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final dataFile = archive.findFile('data.json');
    if (dataFile == null) {
      throw Exception('Invalid backup: data.json not found in archive');
    }

    final jsonString = utf8.decode(dataFile.content as List<int>);
    final backupData = jsonDecode(jsonString) as Map<String, dynamic>;

    _validateBackupData(backupData);
    await _restoreDataToDatabases(backupData);
    await _restoreAttachmentsFromArchive(archive);

    return true;
  }

  /// Restore from a JSON backup file
  Future<bool> _restoreFromJson(File jsonFile) async {
    final jsonString = await jsonFile.readAsString();
    final backupData = jsonDecode(jsonString) as Map<String, dynamic>;

    _validateBackupData(backupData);
    await _restoreDataToDatabases(backupData);

    return true;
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
    // Delete in order to respect foreign key constraints
    await db.delete(DatabaseHelper.tableAttachments);
    await db.delete(DatabaseHelper.tableTransactions);
    await db.delete(DatabaseHelper.tableBudgets);
    await db.delete(DatabaseHelper.tableRecurringTransactions);
    await db.delete(DatabaseHelper.tableEvents);
    await db.delete(DatabaseHelper.tablePlaces);
    await db.delete(DatabaseHelper.tableCurrencies);
    await db.delete(DatabaseHelper.tableAccounts);
    await db.delete(DatabaseHelper.tableCategories);
    await db.delete(DatabaseHelper.tablePaymentTypes);
  }

  /// Restore data from backup map to all databases.
  Future<void> _restoreDataToDatabases(Map<String, dynamic> data) async {
    await _clearAllData();

    final accounts = data['accounts'] as List<dynamic>? ?? [];
    for (final accountData in accounts) {
      try {
        final account = Account.fromMap(accountData as Map<String, dynamic>);
        await _accountDb.insertAccount(account);
      } catch (_) {}
    }

    final categories = data['categories'] as List<dynamic>? ?? [];
    for (final categoryData in categories) {
      try {
        final category = Category.fromMap(categoryData as Map<String, dynamic>);
        await _categoryDb.insertCategory(category);
      } catch (_) {}
    }

    final paymentTypes = data['paymentTypes'] as List<dynamic>? ?? [];
    for (final ptData in paymentTypes) {
      try {
        final pt = PaymentType.fromMap(ptData as Map<String, dynamic>);
        await _paymentTypeDb.insertPaymentType(pt);
      } catch (_) {}
    }

    final transactions = data['transactions'] as List<dynamic>? ?? [];
    for (final txData in transactions) {
      try {
        final tx = Transaction.fromMap(txData as Map<String, dynamic>);
        await _transactionDb.insertTransaction(tx);
      } catch (_) {}
    }

    final budgets = data['budgets'] as List<dynamic>? ?? [];
    for (final budgetData in budgets) {
      try {
        final budget = Budget.fromMap(budgetData as Map<String, dynamic>);
        await _budgetDb.insertBudget(budget);
      } catch (_) {}
    }

    final recurring = data['recurringTransactions'] as List<dynamic>? ?? [];
    for (final rtData in recurring) {
      try {
        final rt = RecurringTransaction.fromMap(rtData as Map<String, dynamic>);
        await _recurringDb.insert(rt);
      } catch (_) {}
    }

    final places = data['places'] as List<dynamic>? ?? [];
    for (final placeData in places) {
      try {
        final place = Place.fromMap(placeData as Map<String, dynamic>);
        await _placeDb.insert(place);
      } catch (_) {}
    }

    final currencies = data['currencies'] as List<dynamic>? ?? [];
    for (final currencyData in currencies) {
      try {
        final currency = Currency.fromMap(currencyData as Map<String, dynamic>);
        await _currencyDb.insert(currency);
      } catch (_) {}
    }

    // Restore attachment database records
    final attachments = data['attachments'] as List<dynamic>? ?? [];
    final attachmentDb = AttachmentDatabase();
    for (final attData in attachments) {
      try {
        final att = Attachment.fromMap(attData as Map<String, dynamic>);
        await attachmentDb.insertAttachment(att);
      } catch (_) {}
    }
  }

  /// Restore attachment files from ZIP archive
  Future<void> _restoreAttachmentsFromArchive(Archive archive) async {
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(appDir.path, 'attachments'));
    if (!await attachmentsDir.exists()) {
      await attachmentsDir.create(recursive: true);
    }

    for (final file in archive) {
      if (file.name.startsWith('attachments/') && file.isFile) {
        final fileName = p.basename(file.name);
        final outputFile = File(p.join(attachmentsDir.path, fileName));
        await outputFile.writeAsBytes(file.content as List<int>);
      }
    }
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
    return await _getBackupDirectory();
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