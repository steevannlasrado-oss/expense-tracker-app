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

  /// Get all payment types
  List<PaymentType> get paymentTypes => _paymentTypes;

  /// Get loading state
  bool get isLoading => _isLoading;

  /// Get error message
  String? get error => _error;

  /// Seed default payment types on first launch. Safe to call multiple times — skips if already seeded.
  Future<void> seedDefaultPaymentTypes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const seedKey = 'defaults_seeded_payment_types';
      if (prefs.getBool(seedKey) == true) return;

      final existing = await _paymentTypeDatabase.getPaymentTypesCount();
      if (existing > 0) {
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = [
        PaymentType(name: 'Cash', description: 'Physical cash payment', icon: 'money'),
        PaymentType(name: 'Debit Card', description: 'Debit card payment', icon: 'credit_card'),
        PaymentType(name: 'Credit Card', description: 'Credit card payment', icon: 'credit_card'),
        PaymentType(name: 'UPI', description: 'Unified Payments Interface', icon: 'smartphone'),
        PaymentType(name: 'Net Banking', description: 'Internet banking transfer', icon: 'account_balance'),
        PaymentType(name: 'Cheque', description: 'Cheque payment', icon: 'receipt'),
        PaymentType(name: 'Mobile Wallet', description: 'Mobile wallet (Paytm, GPay, PhonePe)', icon: 'account_balance_wallet'),
        PaymentType(name: 'UPI Credit', description: 'UPI credit line', icon: 'credit_score'),
      ];

      for (final pt in defaults) {
        await _paymentTypeDatabase.insertPaymentType(pt);
      }

      await prefs.setBool(seedKey, true);
      await loadPaymentTypes();
    } catch (_) {
      // Silent fail — don't block app launch
    }
  }

  /// Load all payment types from database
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

  /// Add a new payment type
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

  /// Update an existing payment type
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

  /// Delete a payment type
  Future<bool> deletePaymentType(String paymentTypeId) async {
    try {
      await _paymentTypeDatabase.deletePaymentType(paymentTypeId);
      await loadPaymentTypes();
      return true;
    } catch (e) {
      _error = 'Failed to delete payment type: $e';
      notifyListeners();
      return false;
    }
  }

  /// Check if payment type is linked to any transactions
  Future<bool> isPaymentTypeInUse(String paymentTypeId) async {
    try {
      final count = await _transactionDatabase.getTransactionCountByPaymentType(
        paymentTypeId,
      );
      return count > 0;
    } catch (e) {
      return false;
    }
  }

  /// Delete payment type only if not linked to transactions
  Future<bool> deletePaymentTypeSafely(String paymentTypeId) async {
    try {
      final inUse = await isPaymentTypeInUse(paymentTypeId);
      if (inUse) {
        _error =
            'Cannot delete: this payment type is linked to existing transactions.';
        notifyListeners();
        return false;
      }
      return await deletePaymentType(paymentTypeId);
    } catch (e) {
      _error = 'Failed to delete payment type: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get payment type by ID
  PaymentType? getPaymentTypeById(String id) {
    try {
      return _paymentTypes.firstWhere((paymentType) => paymentType.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Search payment types by name
  Future<List<PaymentType>> searchPaymentTypes(String query) async {
    try {
      return await _paymentTypeDatabase.searchPaymentTypes(query);
    } catch (e) {
      _error = 'Failed to search payment types: $e';
      notifyListeners();
      return [];
    }
  }

  /// Get payment types count
  Future<int> getPaymentTypesCount() async {
    try {
      return await _paymentTypeDatabase.getPaymentTypesCount();
    } catch (e) {
      _error = 'Failed to get payment types count: $e';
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