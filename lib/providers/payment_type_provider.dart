import 'package:flutter/foundation.dart';
import '../models/payment_type.dart';
import '../database/payment_type_database.dart';

/// Provider class for managing PaymentType state
class PaymentTypeProvider with ChangeNotifier {
  final PaymentTypeDatabase _paymentTypeDatabase = PaymentTypeDatabase();

  List<PaymentType> _paymentTypes = [];
  bool _isLoading = false;
  String? _error;

  List<PaymentType> get paymentTypes => _paymentTypes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Seed default payment types. Idempotent — only inserts missing entries by name.
  Future<void> seedDefaultPaymentTypes() async {
    try {
      final defaults = [
        PaymentType(name: 'Cash', description: 'Physical cash payment', icon: 'money'),
        PaymentType(name: 'Debit Card', description: 'Debit card payment', icon: 'credit_card'),
        PaymentType(name: 'Credit Card', description: 'Credit card payment', icon: 'credit_score'),
        PaymentType(name: 'UPI', description: 'Unified Payments Interface', icon: 'qr_code'),
        PaymentType(name: 'Net Banking', description: 'Internet banking transfer', icon: 'account_balance'),
        PaymentType(name: 'Cheque', description: 'Cheque payment', icon: 'receipt_long'),
        PaymentType(name: 'Mobile Wallet', description: 'Mobile wallet payment', icon: 'account_balance_wallet'),
        PaymentType(name: 'UPI Credit', description: 'UPI credit line payment', icon: 'currency_rupee'),
      ];

      int inserted = 0;
      int skipped = 0;
      for (final pt in defaults) {
        try {
          final existing = await _paymentTypeDatabase.getPaymentTypeByName(pt.name);
          if (existing != null) { skipped++; continue; }
          await _paymentTypeDatabase.insertPaymentType(pt);
          inserted++;
        } catch (e) {
          debugPrint('[Seed] Failed to insert payment type "${pt.name}": $e');
        }
      }
      debugPrint('[Seed] PaymentTypes: $inserted inserted, $skipped already existed');
      await loadPaymentTypes();
    } catch (e) {
      debugPrint('[Seed] PaymentType seeding error: $e');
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

  Future<bool> deletePaymentTypeSafely(String paymentTypeId) async {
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

  Future<bool> deletePaymentType(String paymentTypeId) async {
    return deletePaymentTypeSafely(paymentTypeId);
  }

  PaymentType? getPaymentTypeById(String id) {
    try { return _paymentTypes.firstWhere((pt) => pt.id == id); }
    catch (e) { return null; }
  }

  Future<List<PaymentType>> searchPaymentTypes(String query) async {
    try { return await _paymentTypeDatabase.searchPaymentTypes(query); }
    catch (e) { _error = 'Failed to search payment types: $e'; notifyListeners(); return []; }
  }

  Future<int> getPaymentTypesCount() async {
    try { return await _paymentTypeDatabase.getPaymentTypesCount(); }
    catch (e) { _error = 'Failed to get payment types count: $e'; notifyListeners(); return 0; }
  }

  void clearError() { _error = null; notifyListeners(); }
  void _setLoading(bool loading) { _isLoading = loading; notifyListeners(); }
}