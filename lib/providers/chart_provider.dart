import 'package:flutter/foundation.dart';

/// Filter state for Charts screen
class ChartProvider with ChangeNotifier {
  DateTime? _startDate;
  DateTime? _endDate;
  String? _accountId;
  String? _categoryId;
  String? _eventId;
  String? _placeId;
  String? _paymentTypeId;
  bool? _isExpense;
  String? _currencyCode;

  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String? get accountId => _accountId;
  String? get categoryId => _categoryId;
  String? get eventId => _eventId;
  String? get placeId => _placeId;
  String? get paymentTypeId => _paymentTypeId;
  bool? get isExpense => _isExpense;
  String? get currencyCode => _currencyCode;

  bool get hasActiveFilters =>
      _startDate != null ||
      _endDate != null ||
      _accountId != null ||
      _categoryId != null ||
      _eventId != null ||
      _placeId != null ||
      _paymentTypeId != null ||
      _isExpense != null;

  int get activeFilterCount {
    int count = 0;
    if (_startDate != null || _endDate != null) count++;
    if (_accountId != null) count++;
    if (_categoryId != null) count++;
    if (_eventId != null) count++;
    if (_placeId != null) count++;
    if (_paymentTypeId != null) count++;
    if (_isExpense != null) count++;
    return count;
  }

  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  void setAccount(String? id) {
    _accountId = id;
    notifyListeners();
  }

  void setCategory(String? id) {
    _categoryId = id;
    notifyListeners();
  }

  void setEvent(String? id) {
    _eventId = id;
    notifyListeners();
  }

  void setPlace(String? id) {
    _placeId = id;
    notifyListeners();
  }

  void setPaymentType(String? id) {
    _paymentTypeId = id;
    notifyListeners();
  }

  void setTransactionType(bool? isExpense) {
    _isExpense = isExpense;
    notifyListeners();
  }

  void setCurrency(String? code) {
    _currencyCode = code;
    notifyListeners();
  }

  void clearAll() {
    _startDate = null;
    _endDate = null;
    _accountId = null;
    _categoryId = null;
    _eventId = null;
    _placeId = null;
    _paymentTypeId = null;
    _isExpense = null;
    _currencyCode = null;
    notifyListeners();
  }

  void clearFilter(String filterKey) {
    switch (filterKey) {
      case 'date':
        _startDate = null;
        _endDate = null;
        break;
      case 'account':
        _accountId = null;
        break;
      case 'category':
        _categoryId = null;
        break;
      case 'event':
        _eventId = null;
        break;
      case 'place':
        _placeId = null;
        break;
      case 'paymentType':
        _paymentTypeId = null;
        break;
      case 'transactionType':
        _isExpense = null;
        break;
      case 'currency':
        _currencyCode = null;
        break;
    }
    notifyListeners();
  }
}
