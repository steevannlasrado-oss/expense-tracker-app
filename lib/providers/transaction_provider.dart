import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../database/transaction_database.dart';
import '../database/attachment_database.dart';
import '../models/attachment.dart';

/// Provider class for managing Transaction state
class TransactionProvider with ChangeNotifier {
  final TransactionDatabase _transactionDatabase = TransactionDatabase();

  List<Transaction> _transactions = [];
  bool _isLoading = false;
  String? _error;

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Transaction> get expenseTransactions =>
      _transactions.where((t) => t.isExpense).toList();

  List<Transaction> get incomeTransactions =>
      _transactions.where((t) => !t.isExpense).toList();

  Future<void> loadTransactions() async {
    _setLoading(true);
    try {
      _transactions = await _transactionDatabase.getAllTransactions();
      _error = null;
    } catch (e) {
      _error = 'Failed to load transactions: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> addTransaction(Transaction transaction) async {
    try {
      await _transactionDatabase.insertTransaction(transaction);
      await loadTransactions();
      return true;
    } catch (e) {
      _error = 'Failed to add transaction: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTransaction(Transaction transaction) async {
    try {
      await _transactionDatabase.updateTransaction(transaction);
      await loadTransactions();
      return true;
    } catch (e) {
      _error = 'Failed to update transaction: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTransaction(String transactionId) async {
    try {
      final transaction = getTransactionById(transactionId);
      final attachmentDb = AttachmentDatabase();

      if (transaction != null &&
          transaction.isTransfer &&
          transaction.transferId != null) {
        final bothSides = await _transactionDatabase
            .getTransactionsByTransferId(transaction.transferId!);
        for (final t in bothSides) {
          await attachmentDb.deleteAttachmentsByTransaction(t.id);
        }
        await _transactionDatabase.deleteTransactionsByTransferId(
          transaction.transferId!,
        );
      } else {
        await attachmentDb.deleteAttachmentsByTransaction(transactionId);
        await _transactionDatabase.deleteTransaction(transactionId);
      }

      await loadTransactions();
      return true;
    } catch (e) {
      _error = 'Failed to delete transaction: $e';
      notifyListeners();
      return false;
    }
  }

  // Backward compatibility: delete transaction with balance update
  Future<bool> deleteTransactionWithBalance(
    Transaction transaction,
    dynamic accountProvider,
  ) async {
    return deleteTransaction(transaction.id);
  }

  // Backward compatibility: update transaction with balance update
  Future<bool> updateTransactionWithBalance(
    Transaction transaction,
    dynamic accountProvider,
  ) async {
    return updateTransaction(transaction);
  }

  Transaction? getTransactionById(String id) {
    try {
      return _transactions.firstWhere((t) => t.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<List<Attachment>> getAttachments(String transactionId) async {
    try {
      final db = AttachmentDatabase();
      return await db.getAttachmentsByTransaction(transactionId);
    } catch (e) {
      _error = 'Failed to load attachments: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Transaction>> getTransactionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      return await _transactionDatabase.getTransactionsByDateRange(
        startDate,
        endDate,
      );
    } catch (e) {
      _error = 'Failed to get transactions by date range: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Transaction>> getTodayTransactions() async {
    try {
      return await _transactionDatabase.getTodayTransactions();
    } catch (e) {
      _error = 'Failed to get today\'s transactions: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Transaction>> getThisWeekTransactions() async {
    try {
      return await _transactionDatabase.getThisWeekTransactions();
    } catch (e) {
      _error = 'Failed to get this week\'s transactions: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Transaction>> getThisMonthTransactions() async {
    try {
      return await _transactionDatabase.getThisMonthTransactions();
    } catch (e) {
      _error = 'Failed to get this month\'s transactions: $e';
      notifyListeners();
      return [];
    }
  }

  Future<double> getTotalExpenses(DateTime startDate, DateTime endDate) async {
    try {
      return await _transactionDatabase.getTotalExpenses(startDate, endDate);
    } catch (e) {
      _error = 'Failed to get total expenses: $e';
      notifyListeners();
      return 0.0;
    }
  }

  Future<double> getTotalIncome(DateTime startDate, DateTime endDate) async {
    try {
      return await _transactionDatabase.getTotalIncome(startDate, endDate);
    } catch (e) {
      _error = 'Failed to get total income: $e';
      notifyListeners();
      return 0.0;
    }
  }

  Future<double> getTodayExpenses() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getTotalExpenses(startOfDay, endOfDay);
  }

  Future<double> getTodayIncome() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getTotalIncome(startOfDay, endOfDay);
  }

  Future<double> getThisWeekExpenses() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    return getTotalExpenses(
      DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day),
    );
  }

  Future<double> getThisWeekIncome() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    return getTotalIncome(
      DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day),
    );
  }

  Future<double> getThisMonthExpenses() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    return getTotalExpenses(startOfMonth, endOfMonth);
  }

  Future<double> getThisMonthIncome() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    return getTotalIncome(startOfMonth, endOfMonth);
  }

  Future<List<Transaction>> searchTransactions(String query) async {
    try {
      return await _transactionDatabase.searchTransactions(query);
    } catch (e) {
      _error = 'Failed to search transactions: $e';
      notifyListeners();
      return [];
    }
  }

  Future<int> getTransactionsCount() async {
    try {
      return await _transactionDatabase.getTransactionsCount();
    } catch (e) {
      _error = 'Failed to get transactions count: $e';
      notifyListeners();
      return 0;
    }
  }

  Future<List<Transaction>> getFilteredTransactions({
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    String? paymentTypeId,
    String? eventId,
    String? placeId,
    bool? isExpense,
    int? limit,
    int? offset,
  }) async {
    try {
      return await _transactionDatabase.getFilteredTransactions(
        searchQuery: searchQuery,
        startDate: startDate,
        endDate: endDate,
        categoryId: categoryId,
        accountId: accountId,
        paymentTypeId: paymentTypeId,
        eventId: eventId,
        placeId: placeId,
        isExpense: isExpense,
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      _error = 'Failed to get filtered transactions: $e';
      notifyListeners();
      return [];
    }
  }

  Future<int> getFilteredTransactionsCount({
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    String? paymentTypeId,
    String? eventId,
    String? placeId,
    bool? isExpense,
  }) async {
    try {
      return await _transactionDatabase.getFilteredTransactionsCount(
        searchQuery: searchQuery,
        startDate: startDate,
        endDate: endDate,
        categoryId: categoryId,
        accountId: accountId,
        paymentTypeId: paymentTypeId,
        eventId: eventId,
        placeId: placeId,
        isExpense: isExpense,
      );
    } catch (e) {
      _error = 'Failed to get filtered count: $e';
      notifyListeners();
      return 0;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Map<String, double> getExpensesByCategory() {
    final Map<String, double> result = {};
    for (final t in _transactions.where((t) => t.isExpense)) {
      result[t.categoryId] = (result[t.categoryId] ?? 0) + t.amount;
    }
    return result;
  }

  List<Map<String, dynamic>> getMonthlyTotals({int months = 6}) {
    final List<Map<String, dynamic>> result = [];
    final now = DateTime.now();
    for (int i = months - 1; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      final nextMonth = DateTime(monthDate.year, monthDate.month + 1, 1);
      double income = 0;
      double expense = 0;
      for (final t in _transactions) {
        if (t.date.isAfter(monthDate) && t.date.isBefore(nextMonth)) {
          if (t.isExpense) {
            expense += t.amount;
          } else {
            income += t.amount;
          }
        }
      }
      result.add({'month': monthDate, 'income': income, 'expense': expense});
    }
    return result;
  }

  List<Map<String, dynamic>> getDailyTrends({int days = 30}) {
    final List<Map<String, dynamic>> result = [];
    final now = DateTime.now();
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day - i);
      final nextDate = date.add(const Duration(days: 1));
      double income = 0;
      double expense = 0;
      for (final t in _transactions) {
        if (t.date.isAfter(date) && t.date.isBefore(nextDate)) {
          if (t.isExpense) {
            expense += t.amount;
          } else {
            income += t.amount;
          }
        }
      }
      result.add({'date': date, 'income': income, 'expense': expense});
    }
    return result;
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
