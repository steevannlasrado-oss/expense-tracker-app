import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/payment_type.dart';
import '../models/event.dart';
import '../models/place.dart';

/// Service for exporting transactions to CSV and PDF formats
class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  /// Sanitize a cell value to prevent CSV injection attacks.
  /// Prefixes a single-quote to neutralize formula-triggering characters.
  static String _sanitizeCsvCell(String value) {
    if (value.isNotEmpty && const ['=', '+', '-', '@', '|'].contains(value[0])) {
      return "'$value";
    }
    return value;
  }

  static const String _keyExportFolder = 'export_folder_path';

  /// Set custom export folder path
  static Future<void> setExportFolderPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyExportFolder, path);
  }

  /// Get custom export folder path (null = use default)
  static Future<String?> getExportFolderPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyExportFolder);
  }

  /// Clear custom export folder (revert to default)
  static Future<void> clearExportFolderPath() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyExportFolder);
  }

  /// Request storage permission
  Future<bool> _requestStoragePermission() async {
    final status = await Permission.manageExternalStorage.status;
    if (status.isGranted) return true;
    final result = await Permission.manageExternalStorage.request();
    if (result.isGranted) return true;
    final storageStatus = await Permission.storage.status;
    if (storageStatus.isGranted) return true;
    final storageResult = await Permission.storage.request();
    return storageResult.isGranted;
  }

  /// Get the export directory (custom folder or default app documents/exports)
  Future<Directory> getExportDirectory() async {
    final customPath = await getExportFolderPath();
    if (customPath != null && customPath.isNotEmpty) {
      final dir = Directory(customPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final exportDir = Directory('${appDir.path}/exports');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }

  /// Export transactions to CSV file
  Future<File?> exportToCSV({
    required List<Transaction> transactions,
    required Map<String, Category> categories,
    required Map<String, Account> accounts,
    required Map<String, PaymentType> paymentTypes,
    required Map<String, Event> events,
    required Map<String, Place> places,
    String? accountFilter,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception(
          'Storage permission denied. Please grant storage access in settings.',
        );
      }

      final dir = await getExportDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'expense_report_$timestamp.csv';
      final file = File('${dir.path}/$fileName');

      final List<List<String>> rows = [];

      rows.add([
        'Date',
        'Title',
        'Type',
        'Amount',
        'Category',
        'Account',
        'Payment Method',
        'Event',
        'Place',
        'Notes',
      ]);

      for (final t in transactions) {
        final categoryName = categories[t.categoryId]?.name ?? 'Unknown';
        final accountName = accounts[t.accountId]?.name ?? 'Unknown';
        final paymentName = paymentTypes[t.paymentTypeId]?.name ?? 'Unknown';
        final eventName = t.eventId != null ? (events[t.eventId]?.name ?? '') : '';
        final placeName = t.placeId != null ? (places[t.placeId]?.name ?? '') : '';

        rows.add([
          DateFormat('yyyy-MM-dd HH:mm').format(t.date),
          _sanitizeCsvCell(t.title),
          t.isExpense ? 'Expense' : 'Income',
          t.amount.toStringAsFixed(2),
          _sanitizeCsvCell(categoryName),
          _sanitizeCsvCell(accountName),
          _sanitizeCsvCell(paymentName),
          _sanitizeCsvCell(eventName),
          _sanitizeCsvCell(placeName),
          _sanitizeCsvCell(t.notes ?? ''),
        ]);
      }

      rows.add([]);
      rows.add(['Summary']);
      rows.add(['Total Transactions', '${transactions.length}']);

      final totalExpense = transactions
          .where((t) => t.isExpense)
          .fold(0.0, (sum, t) => sum + t.amount);
      final totalIncome = transactions
          .where((t) => !t.isExpense)
          .fold(0.0, (sum, t) => sum + t.amount);

      rows.add(['Total Expenses', totalExpense.toStringAsFixed(2)]);
      rows.add(['Total Income', totalIncome.toStringAsFixed(2)]);
      rows.add(['Net', (totalIncome - totalExpense).toStringAsFixed(2)]);

      if (startDate != null && endDate != null) {
        rows.add([]);
        rows.add(['Date Range']);
        rows.add(['From', DateFormat('yyyy-MM-dd').format(startDate)]);
        rows.add(['To', DateFormat('yyyy-MM-dd').format(endDate)]);
      }

      if (accountFilter != null) {
        rows.add([]);
        rows.add([
          'Account Filter',
          _sanitizeCsvCell(accounts[accountFilter]?.name ?? 'Unknown'),
        ]);
      }

      final csvString = const ListToCsvConverter().convert(rows);
      await file.writeAsString(csvString);
      return file;
    } catch (e) {
      rethrow;
    }
  }

  /// Export transactions to PDF file
  Future<File?> exportToPDF({
    required List<Transaction> transactions,
    required Map<String, Category> categories,
    required Map<String, Account> accounts,
    required Map<String, PaymentType> paymentTypes,
    required Map<String, Event> events,
    required Map<String, Place> places,
    String? accountFilter,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception(
          'Storage permission denied. Please grant storage access in settings.',
        );
      }

      final dir = await getExportDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'expense_report_$timestamp.pdf';
      final file = File('${dir.path}/$fileName');

      final totalExpense = transactions
          .where((t) => t.isExpense)
          .fold(0.0, (sum, t) => sum + t.amount);
      final totalIncome = transactions
          .where((t) => !t.isExpense)
          .fold(0.0, (sum, t) => sum + t.amount);
      final net = totalIncome - totalExpense;

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              pw.Header(
                level: 0,
                child: pw.Text(
                  'Expense Report',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Total: ${transactions.length} transactions',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.SizedBox(height: 4),
              if (startDate != null && endDate != null)
                pw.Text(
                  'Period: ${DateFormat('yyyy-MM-dd').format(startDate)} to ${DateFormat('yyyy-MM-dd').format(endDate)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              if (accountFilter != null)
                pw.Text(
                  'Account: ${accounts[accountFilter]?.name ?? "Unknown"}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryItem(
                      'Total Income',
                      totalIncome,
                      PdfColors.green,
                    ),
                    _buildSummaryItem(
                      'Total Expenses',
                      totalExpense,
                      PdfColors.red,
                    ),
                    _buildSummaryItem(
                      'Net',
                      net,
                      net >= 0 ? PdfColors.green : PdfColors.red,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                  4: const pw.FlexColumnWidth(2),
                  5: const pw.FlexColumnWidth(2),
                  6: const pw.FlexColumnWidth(1.5),
                  7: const pw.FlexColumnWidth(2),
                  8: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    children: [
                      _buildTableHeader('Date'),
                      _buildTableHeader('Title'),
                      _buildTableHeader('Type'),
                      _buildTableHeader('Amount'),
                      _buildTableHeader('Category'),
                      _buildTableHeader('Account'),
                      _buildTableHeader('Payment'),
                      _buildTableHeader('Event'),
                      _buildTableHeader('Place'),
                    ],
                  ),
                  ...transactions.map((t) {
                    final categoryName =
                        categories[t.categoryId]?.name ?? 'Unknown';
                    final accountName =
                        accounts[t.accountId]?.name ?? 'Unknown';
                    final paymentName =
                        paymentTypes[t.paymentTypeId]?.name ?? 'Unknown';
                    final eventName = t.eventId != null ? (events[t.eventId]?.name ?? '') : '';
                    final placeName = t.placeId != null ? (places[t.placeId]?.name ?? '') : '';
                    final sign = t.isExpense ? '-' : '';
                    final amountStr = t.amount.toStringAsFixed(2);
                    return pw.TableRow(
                      children: [
                        _buildTableCell(DateFormat('MM/dd/yy').format(t.date)),
                        _buildTableCell(t.title),
                        _buildTableCell(t.isExpense ? 'Exp' : 'Inc'),
                        _buildTableCell('$sign$amountStr'),
                        _buildTableCell(categoryName),
                        _buildTableCell(accountName),
                        _buildTableCell(paymentName),
                        _buildTableCell(eventName),
                        _buildTableCell(placeName),
                      ],
                    );
                  }),
                ],
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      await file.writeAsBytes(bytes);
      return file;
    } catch (e) {
      rethrow;
    }
  }

  pw.Widget _buildSummaryItem(String label, double value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          value.toStringAsFixed(2),
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildTableCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 8),
        overflow: pw.TextOverflow.clip,
      ),
    );
  }
}
