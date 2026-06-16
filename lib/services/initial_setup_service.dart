import 'package:shared_preferences/shared_preferences.dart';
import '../database/currency_database.dart';
import '../models/currency.dart';

/// Service to manage initial setup and first-launch detection.
/// Currency is stored in BOTH SharedPreferences (quick access) and SQLite (source of truth).
class InitialSetupService {
  static const String _keyFirstLaunch = 'first_launch';
  static const String _keySetupCompleted = 'setup_completed';
  static const String _keyCurrency = 'base_currency';
  static const String _keyAutoBackup = 'auto_backup_enabled';
  static const String _keyNotifications = 'notifications_enabled';
  static const String _keyDefaultAccount = 'default_account';

  static SharedPreferences? _prefs;
  static final CurrencyDatabase _currencyDb = CurrencyDatabase();

  /// Initialize the service (call once at app startup).
  static Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Check if this is the first app launch.
  static bool isFirstLaunch() {
    return _prefs?.getBool(_keyFirstLaunch) ?? true;
  }

  /// Check if the user completed the startup guide.
  static bool isSetupCompleted() {
    return _prefs?.getBool(_keySetupCompleted) ?? false;
  }

  /// Mark the startup guide as completed.
  static Future<void> completeSetup() async {
    await _prefs?.setBool(_keyFirstLaunch, false);
    await _prefs?.setBool(_keySetupCompleted, true);
  }

  /// Reset setup (for revisiting the guide).
  static Future<void> resetSetup() async {
    await _prefs?.setBool(_keyFirstLaunch, true);
    await _prefs?.setBool(_keySetupCompleted, false);
  }

  /// Get the base currency code.
  /// Reads from SQLite (source of truth), falls back to SharedPreferences, then INR.
  static Future<String> getBaseCurrency() async {
    try {
      final baseCurrency = await _currencyDb.getBaseCurrency();
      if (baseCurrency != null) {
        return baseCurrency.isoCode;
      }
    } catch (_) {}
    return _prefs?.getString(_keyCurrency) ?? 'INR';
  }

  /// Set the base currency code.
  /// Writes to BOTH SharedPreferences (for quick access) and SQLite (source of truth).
  /// Returns true on success, false on failure.
  static Future<bool> setBaseCurrency(String currencyCode) async {
    if (!_isValidCurrencyCode(currencyCode)) return false;
    try {
      // 1. Save to SharedPreferences for quick access
      await _prefs?.setString(_keyCurrency, currencyCode.toUpperCase());

      // 2. Also update SQLite currency_table
      final currency = await _currencyDb.getByIsoCode(currencyCode);
      if (currency != null) {
        await _currencyDb.setBaseCurrency(currency.id);
      } else {
        final newCurrency = Currency(
          name: _getCurrencyName(currencyCode),
          isoCode: currencyCode.toUpperCase(),
          symbol: getCurrencySymbol(currencyCode),
          isBase: true,
        );
        await _currencyDb.insert(newCurrency);
        await _currencyDb.setBaseCurrency(newCurrency.id);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Check if auto-backup is enabled.
  static bool isAutoBackupEnabled() {
    return _prefs?.getBool(_keyAutoBackup) ?? false;
  }

  /// Enable/disable auto-backup.
  static Future<void> setAutoBackup(bool enabled) async {
    await _prefs?.setBool(_keyAutoBackup, enabled);
  }

  /// Check if notifications are enabled.
  static bool isNotificationsEnabled() {
    return _prefs?.getBool(_keyNotifications) ?? false;
  }

  /// Enable/disable notifications.
  static Future<void> setNotifications(bool enabled) async {
    await _prefs?.setBool(_keyNotifications, enabled);
  }

  /// Get the default account ID.
  static String? getDefaultAccount() {
    return _prefs?.getString(_keyDefaultAccount);
  }

  /// Set the default account ID.
  static Future<void> setDefaultAccount(String accountId) async {
    await _prefs?.setString(_keyDefaultAccount, accountId);
  }

  /// Validate currency code (ISO 4217) - must be 3 letters and in supported list.
  static bool _isValidCurrencyCode(String code) {
    if (code.length != 3) return false;
    return _validCurrencies.contains(code.toUpperCase());
  }

  /// Get currency name for a code (used when seeding new currencies).
  static String _getCurrencyName(String code) {
    final names = {
      'INR': 'Indian Rupee',
      'USD': 'US Dollar',
      'EUR': 'Euro',
      'GBP': 'British Pound',
      'JPY': 'Japanese Yen',
      'AUD': 'Australian Dollar',
      'CAD': 'Canadian Dollar',
      'CHF': 'Swiss Franc',
      'CNY': 'Chinese Yuan',
      'KRW': 'South Korean Won',
      'SGD': 'Singapore Dollar',
      'HKD': 'Hong Kong Dollar',
      'NZD': 'New Zealand Dollar',
      'SEK': 'Swedish Krona',
      'NOK': 'Norwegian Krone',
      'DKK': 'Danish Krone',
      'ZAR': 'South African Rand',
      'BRL': 'Brazilian Real',
      'MXN': 'Mexican Peso',
      'RUB': 'Russian Ruble',
      'TRY': 'Turkish Lira',
      'AED': 'UAE Dirham',
      'SAR': 'Saudi Riyal',
      'THB': 'Thai Baht',
      'MYR': 'Malaysian Ringgit',
      'IDR': 'Indonesian Rupiah',
      'PHP': 'Philippine Peso',
      'VND': 'Vietnamese Dong',
      'BDT': 'Bangladeshi Taka',
      'PKR': 'Pakistani Rupee',
      'LKR': 'Sri Lankan Rupee',
      'NPR': 'Nepalese Rupee',
    };
    return names[code.toUpperCase()] ?? code.toUpperCase();
  }

  /// List of supported currency codes (ISO 4217).
  static const List<String> supportedCurrencies = [
    'INR',
    'USD',
    'EUR',
    'GBP',
    'JPY',
    'AUD',
    'CAD',
    'CHF',
    'CNY',
    'KRW',
    'SGD',
    'HKD',
    'NZD',
    'SEK',
    'NOK',
    'DKK',
    'ZAR',
    'BRL',
    'MXN',
    'RUB',
    'TRY',
    'AED',
    'SAR',
    'THB',
    'MYR',
    'IDR',
    'PHP',
    'VND',
    'BDT',
    'PKR',
    'LKR',
    'NPR',
  ];

  /// Currency symbols map.
  static const Map<String, String> currencySymbols = {
    'INR': '₹',
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
    'JPY': '¥',
    'AUD': 'A\$',
    'CAD': 'C\$',
    'CHF': 'Fr',
    'CNY': '¥',
    'KRW': '₩',
    'SGD': 'S\$',
    'HKD': 'HK\$',
    'NZD': 'NZ\$',
    'SEK': 'kr',
    'NOK': 'kr',
    'DKK': 'kr',
    'ZAR': 'R',
    'BRL': 'R\$',
    'MXN': '\$',
    'RUB': '₽',
    'TRY': '₺',
    'AED': 'د.إ',
    'SAR': '﷼',
    'THB': '฿',
    'MYR': 'RM',
    'IDR': 'Rp',
    'PHP': '₱',
    'VND': '₫',
    'BDT': '৳',
    'PKR': '₨',
    'LKR': 'Rs',
    'NPR': '₨',
  };

  static final Set<String> _validCurrencies = supportedCurrencies.toSet();

  /// Get currency symbol for a code.
  static String getCurrencySymbol(String code) {
    return currencySymbols[code.toUpperCase()] ?? code;
  }
}
