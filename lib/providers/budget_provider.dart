import 'package:flutter/foundation.dart';
import '../models/budget.dart';
import '../database/budget_database.dart';

void _log(String message) {
  debugPrint('[BudgetProvider] $message');
}

/// Provider class for managing Budget state
class BudgetProvider with ChangeNotifier {
  final BudgetDatabase _budgetDatabase = BudgetDatabase();

  List<Budget> _budgets = [];
  bool _isLoading = false;
  String? _error;

  /// Get all budgets
  List<Budget> get budgets => _budgets;

  /// Get loading state
  bool get isLoading => _isLoading;

  /// Get error message
  String? get error => _error;

  /// Load budgets for a specific month (defaults to current month)
  Future<void> loadBudgets([DateTime? month]) async {
    _setLoading(true);
    try {
      final targetMonth = month ?? DateTime.now();
      _log('loadBudgets — month: ${targetMonth.year}-${targetMonth.month}');
      _budgets = await _budgetDatabase.getBudgetsByMonth(targetMonth);
      _log('loadBudgets — loaded ${_budgets.length} budgets');
      _error = null;
    } catch (e) {
      _log('loadBudgets ERROR: $e');
      _error = 'Failed to load budgets: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Set or update a budget for a category in a specific month
  Future<bool> setBudget({
    required String categoryId,
    required double amount,
    DateTime? month,
  }) async {
    if (amount <= 0) {
      _error = 'Budget amount must be greater than 0';
      notifyListeners();
      return false;
    }

    try {
      final targetMonth = month ?? DateTime.now();
      final monthStart = DateTime(targetMonth.year, targetMonth.month, 1);
      _log(
        'setBudget — category: $categoryId, amount: $amount, month: ${monthStart.year}-${monthStart.month}',
      );

      // Check if budget already exists for this category + month
      final existing = await _budgetDatabase.getBudgetByCategoryAndMonth(
        categoryId,
        monthStart,
      );

      if (existing != null) {
        _log('setBudget — updating existing budget: ${existing.id}');
        final updated = existing.copyWith(amount: amount);
        await _budgetDatabase.updateBudget(updated);
      } else {
        _log('setBudget — creating new budget');
        final budget = Budget(
          categoryId: categoryId,
          amount: amount,
          month: monthStart,
        );
        await _budgetDatabase.insertBudget(budget);
      }

      await loadBudgets(monthStart);
      _log('setBudget — success, budgets count: ${_budgets.length}');
      return true;
    } catch (e) {
      _log('setBudget ERROR: $e');
      _error = 'Failed to save budget: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a budget
  Future<bool> deleteBudget(String budgetId, DateTime month) async {
    _log('deleteBudget — id: $budgetId');
    try {
      await _budgetDatabase.deleteBudget(budgetId);
      await loadBudgets(month);
      _log('deleteBudget — success, remaining: ${_budgets.length}');
      return true;
    } catch (e) {
      _log('deleteBudget ERROR: $e');
      _error = 'Failed to delete budget: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get budget for a specific category in a specific month
  Budget? getBudgetForCategory(String categoryId, DateTime month) {
    final monthStart = DateTime(month.year, month.month, 1);
    try {
      return _budgets.firstWhere(
        (b) =>
            b.categoryId == categoryId &&
            b.month.year == monthStart.year &&
            b.month.month == monthStart.month,
      );
    } catch (e) {
      return null;
    }
  }

  /// Get spending progress for a category (0.0 to 1.0+)
  /// spending is the total expenses for the category in the given month
  double getBudgetProgress(String categoryId, double spending) {
    final budget = getBudgetForCategory(categoryId, DateTime.now());
    if (budget == null || budget.amount <= 0) return 0;
    return spending / budget.amount;
  }

  /// Check if spending is near budget limit (>= 80%)
  bool isNearLimit(String categoryId, double spending) {
    final progress = getBudgetProgress(categoryId, spending);
    return progress >= 0.8;
  }

  /// Check if spending exceeds budget (>= 100%)
  bool isOverLimit(String categoryId, double spending) {
    final progress = getBudgetProgress(categoryId, spending);
    return progress >= 1.0;
  }

  /// Clear error message
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
