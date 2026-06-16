import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../database/transaction_database.dart';
import '../database/category_database.dart';
import '../database/account_database.dart';
import '../database/payment_type_database.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/payment_type.dart';

/// Result of a CSV import operation
class CsvImportResult {
  final int totalRows;
  final int imported;
  final int skipped;
  final int duplicates;
  final int errors;
  final List<String> errorMessages;
  final List<String> createdCategories;
  final List<String> createdAccounts;
  final List<String> createdPaymentTypes;

  CsvImportResult({
    required this.totalRows,
    required this.imported,
    required this.skipped,
    required this.duplicates,
    required this.errors,
    required this.errorMessages,
    required this.createdCategories,
    required this.createdAccounts,
    required this.createdPaymentTypes,
  });

  bool get hasErrors => errors > 0;
  bool get hasNewCategories => createdCategories.isNotEmpty;
  bool get hasNewAccounts => createdAccounts.isNotEmpty;
  bool get hasNewPaymentTypes => createdPaymentTypes.isNotEmpty;
}

/// Service for importing transactions from CSV files
class CsvImportService {
  static final CsvImportService _instance = CsvImportService._internal();
  factory CsvImportService() => _instance;
  CsvImportService._internal();

  final TransactionDatabase _transactionDb = TransactionDatabase();
  final CategoryDatabase _categoryDb = CategoryDatabase();
  final AccountDatabase _accountDb = AccountDatabase();
  final PaymentTypeDatabase _paymentTypeDb = PaymentTypeDatabase();

  // Track "Imported" entries across rows to avoid duplicates
  String? _importedCategoryId;
  String? _importedAccountId;
  String? _importedPaymentTypeId;

  static const List<String> expectedHeaders = [
    'Date',
    'Title',
    'Type',
    'Amount',
    'Category',
    'Account',
    'Payment Method',
    'Notes',
  ];

  /// Import transactions from a CSV file
  Future<CsvImportResult> importFromCsv(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('CSV file not found');
    }

    final csvString = await file.readAsString();
    final rows = const CsvToListConverter().convert(csvString);

    if (rows.isEmpty) {
      throw Exception('CSV file is empty');
    }

    final headers = rows.first.map((h) => h.toString().trim()).toList();
    final headerError = _validateHeaders(headers);
    if (headerError != null) {
      throw Exception(headerError);
    }

    final existingCategories = await _categoryDb.getAllCategories();
    final existingAccounts = await _accountDb.getAllAccounts();
    final existingPaymentTypes = await _paymentTypeDb.getAllPaymentTypes();
    final existingTransactions = await _transactionDb.getAllTransactions();

    // Reset cached "Imported" IDs for this import session
    _importedCategoryId = null;
    _importedAccountId = null;
    _importedPaymentTypeId = null;

    int imported = 0;
    int skipped = 0;
    int duplicates = 0;
    int errors = 0;
    final errorMessages = <String>[];
    final createdCategories = <String>[];
    final createdAccounts = <String>[];
    final createdPaymentTypes = <String>[];

    for (int i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty || _isSummaryRow(row)) {
        skipped++;
        continue;
      }

      try {
        final rowData = _parseRow(row, headers);

        final isDuplicate = _checkDuplicate(rowData, existingTransactions);
        if (isDuplicate) {
          duplicates++;
          continue;
        }

        final typeStr = (rowData['Type'] ?? '').toLowerCase();
        final isExpense = typeStr != 'income';

        final categoryId = await _resolveOrCreateCategory(
          rowData['Category'] ?? '',
          existingCategories,
          createdCategories,
          isExpense,
        );

        final accountId = await _resolveOrCreateAccount(
          rowData['Account'] ?? '',
          existingAccounts,
          createdAccounts,
        );

        final paymentTypeId = await _resolveOrCreatePaymentType(
          rowData['Payment Method'] ?? '',
          existingPaymentTypes,
          createdPaymentTypes,
        );

        final amountStr =
            rowData['Amount']?.replaceAll(RegExp(r'[^0-9.\-]'), '') ?? '0';
        final amount = double.tryParse(amountStr);
        if (amount == null || amount <= 0) {
          errors++;
          errorMessages.add(
            'Row ${i + 1}: Invalid amount "${rowData['Amount']}"',
          );
          continue;
        }

        final date = _parseDate(rowData['Date'] ?? '');
        if (date == null) {
          errors++;
          errorMessages.add('Row ${i + 1}: Invalid date "${rowData['Date']}"');
          continue;
        }

        final transaction = Transaction(
          id: const Uuid().v4(),
          title: rowData['Title']?.trim() ?? 'Untitled',
          amount: amount,
          categoryId: categoryId,
          accountId: accountId,
          paymentTypeId: paymentTypeId,
          date: date,
          notes: rowData['Notes']?.trim().isEmpty == true
              ? null
              : rowData['Notes']?.trim(),
          isExpense: isExpense,
        );

        await _transactionDb.insertTransaction(transaction);
        imported++;
      } catch (e) {
        errors++;
        errorMessages.add('Row ${i + 1}: ${e.toString()}');
      }
    }

    return CsvImportResult(
      totalRows: rows.length - 1,
      imported: imported,
      skipped: skipped,
      duplicates: duplicates,
      errors: errors,
      errorMessages: errorMessages,
      createdCategories: createdCategories,
      createdAccounts: createdAccounts,
      createdPaymentTypes: createdPaymentTypes,
    );
  }

  String? _validateHeaders(List<String> headers) {
    if (headers.length < expectedHeaders.length) {
      return 'CSV has ${headers.length} columns, expected at least ${expectedHeaders.length}.\n'
          'Expected headers: ${expectedHeaders.join(", ")}';
    }
    for (int i = 0; i < expectedHeaders.length; i++) {
      final expected = expectedHeaders[i].toLowerCase();
      final actual = i < headers.length ? headers[i].toLowerCase() : '';
      if (actual != expected) {
        return 'Column ${i + 1} should be "${expectedHeaders[i]}" but found "${headers[i]}".\n'
            'Expected headers: ${expectedHeaders.join(", ")}';
      }
    }
    return null;
  }

  Map<String, String> _parseRow(List<dynamic> row, List<String> headers) {
    final map = <String, String>{};
    for (int i = 0; i < headers.length && i < row.length; i++) {
      map[headers[i]] = row[i]?.toString() ?? '';
    }
    return map;
  }

  bool _isSummaryRow(List<dynamic> row) {
    if (row.isEmpty) return true;
    final firstCell = row.first.toString().toLowerCase();
    return firstCell.contains('summary') ||
        firstCell.contains('total') ||
        firstCell.contains('date range') ||
        firstCell.contains('account filter') ||
        firstCell == '';
  }

  bool _checkDuplicate(
    Map<String, String> rowData,
    List<Transaction> existingTransactions,
  ) {
    final title = rowData['Title']?.trim().toLowerCase() ?? '';
    final amountStr =
        rowData['Amount']?.replaceAll(RegExp(r'[^0-9.\-]'), '') ?? '0';
    final amount = double.tryParse(amountStr) ?? 0;
    final date = _parseDate(rowData['Date'] ?? '');
    if (date == null) return false;
    for (final tx in existingTransactions) {
      final sameTitle = tx.title.trim().toLowerCase() == title;
      final sameAmount = (tx.amount - amount).abs() < 0.01;
      final sameDate =
          tx.date.year == date.year &&
          tx.date.month == date.month &&
          tx.date.day == date.day;
      if (sameTitle && sameAmount && sameDate) return true;
    }
    return false;
  }

  Future<String> _resolveOrCreateCategory(
    String name,
    List<Category> existing,
    List<String> created,
    bool isExpense,
  ) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      // Reuse cached "Imported" category ID
      if (_importedCategoryId != null) return _importedCategoryId!;
      // Check if "Imported" already exists in database
      final importedCat = existing.where((c) => c.name == 'Imported').firstOrNull;
      if (importedCat != null) {
        _importedCategoryId = importedCat.id;
        return importedCat.id;
      }
      // Fall back to first expense category
      final defaultCat = existing.where((c) => c.isExpense).firstOrNull;
      if (defaultCat != null) return defaultCat.id;
      // Last resort: create "Imported" category
      final id = await _createDefaultCategory(created);
      _importedCategoryId = id;
      return id;
    }
    final match = existing.firstWhere(
      (c) => c.name.toLowerCase() == trimmedName.toLowerCase(),
      orElse: () => Category(name: '', type: CategoryType.expense),
    );
    if (match.name.isNotEmpty) return match.id;
    final catType = isExpense ? CategoryType.expense : CategoryType.income;
    final newCategory = Category(name: trimmedName, type: catType);
    await _categoryDb.insertCategory(newCategory);
    existing.add(newCategory);
    created.add(trimmedName);
    return newCategory.id;
  }

  Future<String> _resolveOrCreateAccount(
    String name,
    List<Account> existing,
    List<String> created,
  ) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      // Reuse cached "Imported" account ID
      if (_importedAccountId != null) return _importedAccountId!;
      final importedAcc = existing.where((a) => a.name == 'Imported').firstOrNull;
      if (importedAcc != null) {
        _importedAccountId = importedAcc.id;
        return importedAcc.id;
      }
      final defaultAcc = existing.firstOrNull;
      if (defaultAcc != null) return defaultAcc.id;
      final id = await _createDefaultAccount(created);
      _importedAccountId = id;
      return id;
    }
    final match = existing.firstWhere(
      (a) => a.name.toLowerCase() == trimmedName.toLowerCase(),
      orElse: () => Account(name: ''),
    );
    if (match.name.isNotEmpty) return match.id;
    final newAccount = Account(name: trimmedName);
    await _accountDb.insertAccount(newAccount);
    existing.add(newAccount);
    created.add(trimmedName);
    return newAccount.id;
  }

  Future<String> _resolveOrCreatePaymentType(
    String name,
    List<PaymentType> existing,
    List<String> created,
  ) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      // Reuse cached "Imported" payment type ID
      if (_importedPaymentTypeId != null) return _importedPaymentTypeId!;
      final importedPt = existing.where((p) => p.name == 'Imported').firstOrNull;
      if (importedPt != null) {
        _importedPaymentTypeId = importedPt.id;
        return importedPt.id;
      }
      final defaultPt = existing.firstOrNull;
      if (defaultPt != null) return defaultPt.id;
      final id = await _createDefaultPaymentType(created);
      _importedPaymentTypeId = id;
      return id;
    }
    final match = existing.firstWhere(
      (p) => p.name.toLowerCase() == trimmedName.toLowerCase(),
      orElse: () => PaymentType(name: ''),
    );
    if (match.name.isNotEmpty) return match.id;
    final newPaymentType = PaymentType(name: trimmedName);
    await _paymentTypeDb.insertPaymentType(newPaymentType);
    existing.add(newPaymentType);
    created.add(trimmedName);
    return newPaymentType.id;
  }

  Future<String> _createDefaultCategory(List<String> created) async {
    final category = Category(name: 'Imported', type: CategoryType.expense);
    await _categoryDb.insertCategory(category);
    created.add('Imported');
    return category.id;
  }

  Future<String> _createDefaultAccount(List<String> created) async {
    final account = Account(name: 'Imported');
    await _accountDb.insertAccount(account);
    created.add('Imported');
    return account.id;
  }

  Future<String> _createDefaultPaymentType(List<String> created) async {
    final paymentType = PaymentType(name: 'Imported');
    await _paymentTypeDb.insertPaymentType(paymentType);
    created.add('Imported');
    return paymentType.id;
  }

  DateTime? _parseDate(String dateStr) {
    final trimmed = dateStr.trim();
    if (trimmed.isEmpty) return null;

    final formats = [
      DateFormat('yyyy-MM-dd HH:mm'),
      DateFormat('yyyy-MM-dd'),
      DateFormat('MM/dd/yyyy'),
      DateFormat('dd/MM/yyyy'),
      DateFormat('dd-MM-yyyy'),
      DateFormat('MM-dd-yyyy'),
      DateFormat('yyyy/MM/dd'),
      DateFormat('dd MMM yyyy'),
      DateFormat('MMM dd, yyyy'),
      DateFormat('dd MMMM yyyy'),
      DateFormat('MMMM dd, yyyy'),
    ];

    for (final format in formats) {
      try {
        return format.parseStrict(trimmed);
      } catch (_) {}
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) return parsed;

    final millis = int.tryParse(trimmed);
    if (millis != null && millis > 1000000000) {
      try {
        return DateTime.fromMillisecondsSinceEpoch(millis);
      } catch (_) {}
    }

    return null;
  }
}