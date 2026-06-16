import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/currency.dart';
import '../database/currency_database.dart';

/// Provider for managing app-wide currency settings.
/// Syncs between SQLite (source of truth) and SharedPreferences (quick access).
class CurrencyProvider with ChangeNotifier {
  final CurrencyDatabase _database = CurrencyDatabase();

  List<Currency> _currencies = [];
  Currency? _baseCurrency;
  bool _isLoading = false;
  String? _error;

  List<Currency> get currencies => _currencies;
  Currency? get baseCurrency => _baseCurrency;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Get the current currency symbol (falls back to system locale, then $)
  String get symbol {
    if (_baseCurrency != null) return _baseCurrency!.symbol;
    try {
      final format = NumberFormat.simpleCurrency();
      final code = format.currencyName;
      if (code != null && code.isNotEmpty) {
        final match = _currencies.where((c) => c.isoCode == code).firstOrNull;
        if (match != null) return match.symbol;
        return format.currencySymbol;
      }
    } catch (_) {}
    return '\$';
  }

  /// Load currencies and seed defaults if empty.
  Future<void> loadCurrencies() async {
    _setLoading(true);
    try {
      await _database.seedDefaults();
      _currencies = await _database.getAll();
      _baseCurrency = await _database.getBaseCurrency();

      if (_baseCurrency == null) {
        final prefs = await SharedPreferences.getInstance();
        final savedCode = prefs.getString('base_currency');
        if (savedCode != null && savedCode.isNotEmpty) {
          final saved = _currencies
              .where((c) => c.isoCode == savedCode.toUpperCase())
              .firstOrNull;
          if (saved != null) {
            await _database.setBaseCurrency(saved.id);
            _baseCurrency = await _database.getBaseCurrency();
          }
        }
      }

      _error = null;
    } catch (e) {
      _error = 'Failed to load currencies: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Set a new base currency by ID.
  Future<bool> setBaseCurrency(String id) async {
    try {
      await _database.setBaseCurrency(id);
      _baseCurrency = await _database.getBaseCurrency();
      _currencies = await _database.getAll();

      if (_baseCurrency != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('base_currency', _baseCurrency!.isoCode);
      }

      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to set currency: $e';
      notifyListeners();
      return false;
    }
  }

  /// Format amount with current currency symbol
  String formatAmount(double amount) {
    final sym = symbol;
    final formatted = NumberFormat('#,##0.00').format(amount);
    return '$sym$formatted';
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
