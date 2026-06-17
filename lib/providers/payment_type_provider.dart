import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/payment_type.dart';
import '../database/payment_type_database.dart';
import '../database/transaction_database.dart';

/// Provider class for managing PaymentType state
class PaymentTypeProvider with ChangeNotifier {
  final PaymentTypeDatabase _paymentTypeDatabase = PaymentTypeDatabase();
  final TransactionDatabase _transactionDatabase = TransactionDatabase();

  List<PaymentType> _paymentTypes = [];
  bool _isLoading = false;
  String? _error;

  List<PaymentType> get paymentTypes => _paymentTypes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Seed default payment types on first launch. Safe to call multiple times.
  Future<void> seedDefaultPaymentTypes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const seedKey = 'defaults_seeded_payment_types_v2';
      if (prefs.getBool(seedKey) == true) {
        debugPrint('[Seed] Payment types already seeded, skipping');
        return;
      }

      final existing = await _paymentTypeDatabase.getPaymentTypesCount();
      if (existing > 0) {
        debugPrint('[Seed] Payment types table has $existing rows, marking seeded');
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = [
        PaymentType(name: 'Cash', description: 'Physical cash payment', icon: 'money'),
        PaymentType(name: 'Card', description: 'Debit or credit card payment', icon: 'credit_card'),
        PaymentType(name: 'UPI', description: 'Unified Payments Interface', icon: 'smartphone'),
        PaymentType(name: 'NetBanking', description: 'Internet banking transfer', icon: 'account_balance'),
        PaymentType(name: 'Cheque', description: 'Cheque payment', icon: 'receipt'),
        PaymentType(name: 'Wallet', description: 'Digital wallet (Paytm, GPay, PhonePe)', icon: 'account_balance_wallet'),
      ];

      int inserted = 0;
      for (final pt in defaults) {
        try {
          await _paymentTypeDatabase.insertPaymentType(pt);
          inserted++;
        } catch (e) {
          debugPrint('[Seed] Failed to insert payment type "${pt.name}": $e');
        }
      }

      debugPrint('[Seed] Inserted $inserted/${defaults.length} default payment types');
      await prefs.setBool(seedKey, true);
      await loadPaymentTypes();
    } catch (e) {
      debugPrint('[Seed] Payment type seeding error: $e');
    }
  }

  Future<void> loadPaymentTypes() async {
    _setLoading(true);
    try {
      _paymentTypes = await _paymentTypeDatabase.getAllPaymentTypes();
      _error = null;
    } catch (e) {
      _error = 'Failed to load payment types: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> addPaymentType(PaymentType paymentType) async {
    try {
      await _paymentTypeDatabase.insertPaymentType(paymentType);
      await loadPaymentTypes();
      return true;
    } catch (e) {
      _error = 'Failed to add payment type: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePaymentType(PaymentType paymentType) async {
    try {
      await _paymentTypeDatabase.updatePaymentType(paymentType);
      await loadPaymentTypes();
      return true;
    } catch (e) {
      _error = 'Failed to update payment type: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete payment type safely (checks for linked transactions first)
  Future<bool> deletePaymentTypeSafely(String paymentTypeId) async {
    return deletePaymentType(paymentTypeId);
  }

  Future<bool> deletePaymentType(String paymentTypeId) async {
    try {
      final txCount = await getTransactionCountAsync(paymentTypeId);
      if (txCount > 0) {
        _error = 'Cannot delete payment type with $txCount transaction(s).';
        notifyListeners();
        return false;
      }
      await _paymentTypeDatabase.deletePaymentType(paymentTypeId);
      await loadPaymentTypes();
      return true;
    } catch (e) {
      _error = 'Failed to delete payment type: $e';
      notifyListeners();
      return false;
    }
  }

  PaymentType? getPaymentTypeById(String id) {
    try {
      return _paymentTypes.firstWhere((pt) => pt.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<int> getTransactionCountAsync(String paymentTypeId) async {
    try {
      final transactions = await _transactionDatabase.getAllTransactions();
      return transactions.where((tx) => tx.paymentTypeId == paymentTypeId).length;
    } catch (e) {
      return 0;
    }
  }

  Future<List<PaymentType>> searchPaymentTypes(String query) async {
    try {
      return await _paymentTypeDatabase.searchPaymentTypes(query);
    } catch (e) {
      _error = 'Failed to search payment types: $e';
      notifyListeners();
      return [];
    }
  }

  Future<int> getPaymentTypesCount() async {
    try {
      return await _paymentTypeDatabase.getPaymentTypesCount();
    } catch (e) {
      _error = 'Failed to get payment types count: $e';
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