import 'package:flutter/foundation.dart';
import '../models/recurring_transaction.dart';
import '../models/transaction.dart';
import '../database/recurring_transaction_database.dart';

/// Provider class for managing RecurringTransaction state
class RecurringTransactionProvider with ChangeNotifier {
  final RecurringTransactionDatabase _database = RecurringTransactionDatabase();

  List<RecurringTransaction> _recurringTransactions = [];
  bool _isLoading = false;
  String? _error;

  List<RecurringTransaction> get recurringTransactions =>
      _recurringTransactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<RecurringTransaction> get activeRecurringTransactions =>
      _recurringTransactions.where((rt) => rt.isActive).toList();

  Future<void> loadRecurringTransactions() async {
    _setLoading(true);
    try {
      _recurringTransactions = await _database.getAll();
      debugPrint('[RecurringTx] Loaded ${_recurringTransactions.length}');
      _error = null;
    } catch (e) {
      debugPrint('[RecurringTx] Load error: $e');
      _error = 'Failed to load: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> addRecurringTransaction(RecurringTransaction rt) async {
    try {
      debugPrint('[RecurringTx] Adding: ${rt.title}');
      await _database.insert(rt);
      await loadRecurringTransactions();
      return true;
    } catch (e) {
      debugPrint('[RecurringTx] Add error: $e');
      _error = 'Failed to add: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateRecurringTransaction(RecurringTransaction rt) async {
    try {
      debugPrint('[RecurringTx] Updating: ${rt.id}');
      await _database.update(rt);
      await loadRecurringTransactions();
      return true;
    } catch (e) {
      debugPrint('[RecurringTx] Update error: $e');
      _error = 'Failed to update: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteRecurringTransaction(String id) async {
    try {
      debugPrint('[RecurringTx] Deleting: $id');
      await _database.delete(id);
      await loadRecurringTransactions();
      return true;
    } catch (e) {
      debugPrint('[RecurringTx] Delete error: $e');
      _error = 'Failed to delete: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleActive(String id) async {
    try {
      final rt = _recurringTransactions.firstWhere((r) => r.id == id);
      final updated = rt.copyWith(isActive: !rt.isActive);
      debugPrint('[RecurringTx] Toggle: $id -> ${updated.isActive}');
      await _database.update(updated);
      await loadRecurringTransactions();
      return true;
    } catch (e) {
      debugPrint('[RecurringTx] Toggle error: $e');
      _error = 'Failed to toggle: $e';
      notifyListeners();
      return false;
    }
  }

  /// Auto-deactivate recurring transactions that have passed their end date.
  /// Auto-reactivate recurring transactions whose end date has been extended.
  /// Returns the number of transactions that were deactivated or reactivated.
  Future<int> _autoManageEndDates() async {
    int changed = 0;
    final now = DateTime.now();

    for (final rt in _recurringTransactions) {
      try {
        final hasEnded = rt.endDate != null && now.isAfter(rt.endDate!);

        // Case 1: Active but ended → deactivate
        if (rt.isActive && hasEnded) {
          debugPrint(
            '[RecurringTx] Auto-deactivating: ${rt.title} (ended ${rt.endDate!.toIso8601String().split('T')[0]})',
          );
          final updated = rt.copyWith(isActive: false);
          await _database.update(updated);
          changed++;
        }
        // Case 2: Inactive but end date extended (not ended anymore) → reactivate
        else if (!rt.isActive && !hasEnded && rt.endDate != null) {
          debugPrint(
            '[RecurringTx] Auto-reactivating: ${rt.title} (extended to ${rt.endDate!.toIso8601String().split('T')[0]})',
          );
          final updated = rt.copyWith(isActive: true);
          await _database.update(updated);
          changed++;
        }
        // Case 3: Inactive and no end date (indefinite) → reactivate
        else if (!rt.isActive && rt.endDate == null) {
          debugPrint(
            '[RecurringTx] Auto-reactivating: ${rt.title} (no end date)',
          );
          final updated = rt.copyWith(isActive: true);
          await _database.update(updated);
          changed++;
        }
        // Case 4: Inactive and hasEnded (backdated end date) → no action
      } catch (e) {
        debugPrint('[RecurringTx] Error managing end date for ${rt.title}: $e');
      }
    }

    if (changed > 0) {
      await loadRecurringTransactions();
    }
    return changed;
  }

  /// Generate due transactions. Returns count of created transactions.
  /// Note: Initial balance is NOT auto-modified. Actual balance is computed
  /// dynamically from initialBalance + transactions.
  Future<int> generateDueTransactions({
    required Future<bool> Function(Transaction) addTransaction,
  }) async {
    // First, auto-manage end dates (deactivate ended, reactivate extended)
    await _autoManageEndDates();

    int created = 0;
    debugPrint(
      '[RecurringTx] Checking ${activeRecurringTransactions.length} active',
    );

    for (final rt in activeRecurringTransactions) {
      try {
        if (!rt.isDue) continue;
        if (rt.hasEnded) continue;

        DateTime currentDue = rt.nextDueDate;
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);

        while (currentDue.isBefore(todayDate) ||
            _isSameDay(currentDue, todayDate)) {
          if (rt.endDate != null && currentDue.isAfter(rt.endDate!)) break;

          final transaction = Transaction(
            title: rt.title,
            amount: rt.amount,
            categoryId: rt.categoryId,
            accountId: rt.accountId,
            paymentTypeId: rt.paymentTypeId,
            notes: rt.notes,
            isExpense: rt.isExpense,
            date: currentDue,
          );

          final success = await addTransaction(transaction);
          if (success) {
            // No balance adjustment needed — actual balance is computed dynamically
            created++;
            debugPrint(
              '[RecurringTx] Generated: ${rt.title} for ${currentDue.toIso8601String().split('T')[0]}',
            );
          }

          currentDue = rt.getNextDueDate(currentDue);
        }

        if (created > 0) {
          final updated = rt.copyWith(lastGeneratedDate: currentDue);
          await _database.update(updated);
        }
      } catch (e) {
        debugPrint('[RecurringTx] Error for ${rt.title}: $e');
      }
    }

    if (created > 0) {
      await loadRecurringTransactions();
    }
    debugPrint('[RecurringTx] Total generated: $created');
    return created;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
