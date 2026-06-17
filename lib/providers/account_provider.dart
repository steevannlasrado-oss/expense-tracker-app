import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account.dart';
import '../database/account_database.dart';
import '../database/transaction_database.dart';

/// Provider class for managing Account state
class AccountProvider with ChangeNotifier {
  final AccountDatabase _accountDatabase = AccountDatabase();
  final TransactionDatabase _transactionDatabase = TransactionDatabase();

  List<Account> _accounts = [];
  bool _isLoading = false;
  String? _error;

  List<Account> get accounts => _accounts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  double get totalBalance {
    return _accounts.fold(0.0, (sum, account) => sum + account.initialBalance);
  }

  double calculateActualBalance(String accountId) {
    final account = getAccountById(accountId);
    if (account == null) return 0.0;
    return account.initialBalance;
  }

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

  double previewUpdatedBalance(String accountId, double newInitialBalance) {
    return newInitialBalance;
  }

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

  Future<int> getTransactionCountAsync(String accountId) async {
    try {
      final transactions = await _transactionDatabase.getTransactionsByAccount(accountId);
      return transactions.length;
    } catch (e) {
      return 0;
    }
  }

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

  Future<double> getTotalIncomeAllAccounts() async {
    double total = 0.0;
    for (final account in _accounts) {
      total += await getTotalIncome(account.id);
    }
    return total;
  }

  Future<double> getTotalExpensesAllAccounts() async {
    double total = 0.0;
    for (final account in _accounts) {
      total += await getTotalExpenses(account.id);
    }
    return total;
  }

  /// Seed default accounts on first launch. Safe to call multiple times.
  Future<void> seedDefaultAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const seedKey = 'defaults_seeded_accounts_v2';
      if (prefs.getBool(seedKey) == true) {
        debugPrint('[Seed] Accounts already seeded, skipping');
        return;
      }

      final existing = await _accountDatabase.getAccountsCount();
      if (existing > 0) {
        debugPrint('[Seed] Accounts table has $existing rows, marking seeded');
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = [
        Account(name: 'Bank', description: 'Primary bank account', icon: 'account_balance', initialBalance: 0.0),
        Account(name: 'Cash', description: 'Physical cash on hand', icon: 'money', initialBalance: 0.0),
        Account(name: 'Credit Card', description: 'Credit card account', icon: 'credit_card', initialBalance: 0.0),
        Account(name: 'Salary Account', description: 'Salary deposit account', icon: 'account_balance_wallet', initialBalance: 0.0),
        Account(name: 'Wallet', description: 'Digital wallet', icon: 'account_balance_wallet', initialBalance: 0.0),
        Account(name: 'Paytm', description: 'Paytm wallet', icon: 'smartphone', initialBalance: 0.0),
        Account(name: 'Google Pay', description: 'Google Pay account', icon: 'smartphone', initialBalance: 0.0),
      ];

      int inserted = 0;
      for (final account in defaults) {
        try {
          await _accountDatabase.insertAccount(account);
          inserted++;
        } catch (e) {
          debugPrint('[Seed] Failed to insert account "${account.name}": $e');
        }
      }

      debugPrint('[Seed] Inserted $inserted/${defaults.length} default accounts');
      await prefs.setBool(seedKey, true);
      await loadAccounts();
    } catch (e) {
      debugPrint('[Seed] Account seeding error: $e');
    }
  }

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

  Account? getAccountById(String id) {
    try {
      return _accounts.firstWhere((account) => account.id == id);
    } catch (e) {
      return null;
    }
  }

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

  Future<List<Account>> searchAccounts(String query) async {
    try {
      return await _accountDatabase.searchAccounts(query);
    } catch (e) {
      _error = 'Failed to search accounts: $e';
      notifyListeners();
      return [];
    }
  }

  Future<int> getAccountsCount() async {
    try {
      return await _accountDatabase.getAccountsCount();
    } catch (e) {
      _error = 'Failed to get accounts count: $e';
      notifyListeners();
      return 0;
    }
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