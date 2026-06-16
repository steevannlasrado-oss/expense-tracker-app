import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account.dart';
import '../database/account_database.dart';
import '../database/transaction_database.dart';

/// Provider class for managing Account state
///
/// Balance logic:
/// - initialBalance: The base amount set by the user (NEVER auto-modified)
/// - actualBalance: initialBalance + Sum(Income) - Sum(Expense)
/// - Total Balance: Sum of all account actual balances
///
/// IMPORTANT: Initial balance is ONLY changed by the user explicitly.
/// Transactions do NOT modify the stored initial balance.
class AccountProvider with ChangeNotifier {
  final AccountDatabase _accountDatabase = AccountDatabase();
  final TransactionDatabase _transactionDatabase = TransactionDatabase();

  List<Account> _accounts = [];
  bool _isLoading = false;
  String? _error;

  /// Get all accounts
  List<Account> get accounts => _accounts;

  /// Get loading state
  bool get isLoading => _isLoading;

  /// Get error message
  String? get error => _error;

  /// Get total initial balance (sum of all initial balances)
  double get totalBalance {
    return _accounts.fold(0.0, (sum, account) => sum + account.initialBalance);
  }

  /// Calculate actual balance for an account (synchronous fallback)
  double calculateActualBalance(String accountId) {
    final account = getAccountById(accountId);
    if (account == null) return 0.0;
    return account.initialBalance;
  }

  /// Calculate actual balance asynchronously
  Future<double> calculateActualBalanceAsync(String accountId) async {
    final account = getAccountById(accountId);
    if (account == null) return 0.0;
    try {
      final transactions = await _transactionDatabase.getTransactionsByAccount(accountId);
      double income = 0;
      double expenses = 0;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 23, 59, 59);
      for (final tx in transactions) {
        if (tx.date.isAfter(today)) continue;
        if (tx.isExpense) { expenses += tx.amount; } else { income += tx.amount; }
      }
      return account.initialBalance + income - expenses;
    } catch (e) {
      return account.initialBalance;
    }
  }

  /// Preview what the balance would be if initial balance is changed
  double previewUpdatedBalance(String accountId, double newInitialBalance) {
    return newInitialBalance;
  }

  /// Preview updated balance asynchronously
  Future<double> previewUpdatedBalanceAsync(String accountId, double newInitialBalance) async {
    try {
      final transactions = await _transactionDatabase.getTransactionsByAccount(accountId);
      double income = 0;
      double expenses = 0;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 23, 59, 59);
      for (final tx in transactions) {
        if (tx.date.isAfter(today)) continue;
        if (tx.isExpense) { expenses += tx.amount; } else { income += tx.amount; }
      }
      return newInitialBalance + income - expenses;
    } catch (e) {
      return newInitialBalance;
    }
  }

  /// Get transaction count asynchronously
  Future<int> getTransactionCountAsync(String accountId) async {
    try {
      final transactions = await _transactionDatabase.getTransactionsByAccount(accountId);
      return transactions.length;
    } catch (e) {
      return 0;
    }
  }

  /// Get total income for an account
  Future<double> getTotalIncome(String accountId) async {
    try {
      final transactions = await _transactionDatabase.getTransactionsByAccount(accountId);
      double total = 0.0;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 23, 59, 59);
      for (final tx in transactions) {
        if (tx.date.isAfter(today)) continue;
        if (!tx.isExpense) total += tx.amount;
      }
      return total;
    } catch (e) {
      return 0.0;
    }
  }

  /// Get total expenses for an account
  Future<double> getTotalExpenses(String accountId) async {
    try {
      final transactions = await _transactionDatabase.getTransactionsByAccount(accountId);
      double total = 0.0;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 23, 59, 59);
      for (final tx in transactions) {
        if (tx.date.isAfter(today)) continue;
        if (tx.isExpense) total += tx.amount;
      }
      return total;
    } catch (e) {
      return 0.0;
    }
  }

  /// Get total income across ALL accounts
  Future<double> getTotalIncomeAllAccounts() async {
    double total = 0.0;
    for (final account in _accounts) {
      total += await getTotalIncome(account.id);
    }
    return total;
  }

  /// Get total expenses across ALL accounts
  Future<double> getTotalExpensesAllAccounts() async {
    double total = 0.0;
    for (final account in _accounts) {
      total += await getTotalExpenses(account.id);
    }
    return total;
  }

  /// Seed default accounts on first launch. Safe to call multiple times — skips if already seeded.
  Future<void> seedDefaultAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const seedKey = 'defaults_seeded_accounts';
      if (prefs.getBool(seedKey) == true) return;

      final existing = await _accountDatabase.getAccountsCount();
      if (existing > 0) {
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = [
        Account(name: 'Cash', description: 'Physical cash on hand', icon: 'money', initialBalance: 0.0),
        Account(name: 'Salary Account', description: 'Primary salary account', icon: 'account_balance', initialBalance: 0.0),
        Account(name: 'Savings Account', description: 'Long-term savings', icon: 'savings', initialBalance: 0.0),
        Account(name: 'Credit Card', description: 'Credit card account', icon: 'credit_card', initialBalance: 0.0),
        Account(name: 'Digital Wallet', description: 'Digital wallet (Paytm, GPay, etc.)', icon: 'account_balance_wallet', initialBalance: 0.0),
        Account(name: 'Business Account', description: 'Business transactions', icon: 'business', initialBalance: 0.0),
      ];

      for (final account in defaults) {
        await _accountDatabase.insertAccount(account);
      }

      await prefs.setBool(seedKey, true);
      await loadAccounts();
    } catch (_) {
      // Silent fail — don't block app launch
    }
  }

  /// Load all accounts from database
  Future<void> loadAccounts() async {
    _setLoading(true);
    try {
      _accounts = await _accountDatabase.getAllAccounts();
      _error = null;
    } catch (e) {
      _error = 'Failed to load accounts: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Add a new account
  Future<bool> addAccount(Account account) async {
    try {
      await _accountDatabase.insertAccount(account);
      await loadAccounts();
      return true;
    } catch (e) {
      _error = 'Failed to add account: $e';
      notifyListeners();
      return false;
    }
  }

  /// Update an existing account
  Future<bool> updateAccount(Account account) async {
    try {
      await _accountDatabase.updateAccount(account);
      await loadAccounts();
      return true;
    } catch (e) {
      _error = 'Failed to update account: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete an account
  Future<bool> deleteAccount(String accountId) async {
    try {
      final txCount = await getTransactionCountAsync(accountId);
      if (txCount > 0) {
        _error = 'Cannot delete account with $txCount transaction(s). Delete or move transactions first.';
        notifyListeners();
        return false;
      }
      await _accountDatabase.deleteAccount(accountId);
      await loadAccounts();
      return true;
    } catch (e) {
      _error = 'Failed to delete account: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get account by ID
  Account? getAccountById(String id) {
    try {
      return _accounts.firstWhere((account) => account.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Update account balance
  Future<bool> updateAccountBalance(String accountId, double newBalance) async {
    try {
      await _accountDatabase.updateAccountBalance(accountId, newBalance);
      await loadAccounts();
      return true;
    } catch (e) {
      _error = 'Failed to update account balance: $e';
      notifyListeners();
      return false;
    }
  }

  /// Search accounts by name
  Future<List<Account>> searchAccounts(String query) async {
    try {
      return await _accountDatabase.searchAccounts(query);
    } catch (e) {
      _error = 'Failed to search accounts: $e';
      notifyListeners();
      return [];
    }
  }

  /// Get accounts count
  Future<int> getAccountsCount() async {
    try {
      return await _accountDatabase.getAccountsCount();
    } catch (e) {
      _error = 'Failed to get accounts count: $e';
      notifyListeners();
      return 0;
    }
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