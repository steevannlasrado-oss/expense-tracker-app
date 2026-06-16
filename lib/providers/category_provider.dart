import 'package:flutter/foundation.dart' hide Category;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/category.dart';
import '../database/category_database.dart';

/// Provider class for managing Category state
class CategoryProvider with ChangeNotifier {
  final CategoryDatabase _categoryDatabase = CategoryDatabase();

  List<Category> _categories = [];
  bool _isLoading = false;
  String? _error;

  /// Get all categories (including internal)
  List<Category> get categories => _categories;

  /// Get loading state
  bool get isLoading => _isLoading;

  /// Get error message
  String? get error => _error;

  /// Get income categories (excluding internal)
  List<Category> get incomeCategories => _categories
      .where((c) => c.type == CategoryType.income && !c.isInternal)
      .toList();

  /// Get expense categories (excluding internal)
  List<Category> get expenseCategories => _categories
      .where((c) => c.type == CategoryType.expense && !c.isInternal)
      .toList();

  /// Get the internal Transfer category
  Category? get transferCategory =>
      _categories.where((c) => c.id == transferCategoryId).firstOrNull;

  /// Seed default categories on first launch. Safe to call multiple times — skips if already seeded.
  Future<void> seedDefaultCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const seedKey = 'defaults_seeded_categories_v2';
      if (prefs.getBool(seedKey) == true) return;

      final existing = await _categoryDatabase.getCategoriesCount();
      if (existing > 0) {
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = <Category>[];

      // === INCOME CATEGORIES ===
      final incomeData = <Map<String, String>>[
        {'name': 'Salary', 'desc': 'Regular employment income'},
        {'name': 'Bonus', 'desc': 'Performance or annual bonus'},
        {'name': 'Business Income', 'desc': 'Revenue from business activities'},
        {'name': 'Freelance', 'desc': 'Freelance project income'},
        {'name': 'Interest', 'desc': 'Interest from savings or deposits'},
        {'name': 'Dividends', 'desc': 'Dividend income from investments'},
        {'name': 'Rental Income', 'desc': 'Income from property rental'},
        {'name': 'Cashbacks', 'desc': 'Cashback rewards from cards or apps'},
        {'name': 'Rewards', 'desc': 'Loyalty or reward points redeemed'},
        {'name': 'Other Income', 'desc': 'Miscellaneous income'},
        {'name': 'Cash Deposit', 'desc': 'Cash deposited into account'},
        {'name': 'Borrowed Money', 'desc': 'Money borrowed from others'},
        {'name': 'Loan Repayment Received', 'desc': 'Loan repayment received from borrower'},
        {'name': 'Loan Received', 'desc': 'Loan amount received'},
      ];
      for (final item in incomeData) {
        defaults.add(Category(
          name: item['name']!,
          description: item['desc'],
          type: CategoryType.income,
          icon: 'arrow_downward',
          color: '#4CAF50',
          isInternal: false,
        ));
      }

      // === EXPENSE CATEGORIES ===
      final expenseData = <Map<String, String>>[
        {'name': 'Food & Dining', 'desc': 'All food and dining expenses'},
        {'name': 'Groceries', 'desc': 'Grocery shopping'},
        {'name': 'Restaurants', 'desc': 'Restaurant meals'},
        {'name': 'Coffee/Tea', 'desc': 'Coffee and tea purchases'},
        {'name': 'Online Food Orders', 'desc': 'Food delivery orders'},
        {'name': 'Snacks & Fast Food', 'desc': 'Snacks and fast food'},
        {'name': 'Bakery', 'desc': 'Bakery items'},
        {'name': 'Transport', 'desc': 'All transport expenses'},
        {'name': 'Fuel', 'desc': 'Fuel for vehicles'},
        {'name': 'Public Transport', 'desc': 'Public transport fares'},
        {'name': 'Train Tickets', 'desc': 'Train ticket bookings'},
        {'name': 'Car Expenses', 'desc': 'Car maintenance and expenses'},
        {'name': 'Cab/Taxi Booking', 'desc': 'Cab and taxi bookings'},
        {'name': 'Auto Rickshaw Booking', 'desc': 'Auto rickshaw fares'},
        {'name': 'Bus Tickets', 'desc': 'Bus ticket bookings'},
        {'name': 'Flight Tickets', 'desc': 'Flight ticket bookings'},
        {'name': 'Utilities', 'desc': 'All utility bills'},
        {'name': 'Electricity', 'desc': 'Electricity bill'},
        {'name': 'Gas', 'desc': 'Gas bill'},
        {'name': 'Water', 'desc': 'Water bill'},
        {'name': 'Internet', 'desc': 'Internet service bill'},
        {'name': 'Mobile Recharge', 'desc': 'Mobile phone recharge'},
        {'name': 'Cable/DTH', 'desc': 'Cable or DTH subscription'},
        {'name': 'Housing', 'desc': 'All housing expenses'},
        {'name': 'Rent', 'desc': 'Rent payments'},
        {'name': 'Maintenance', 'desc': 'Home maintenance'},
        {'name': 'Repairs', 'desc': 'Home repairs'},
        {'name': 'Property Tax', 'desc': 'Property tax payments'},
        {'name': 'Insurance', 'desc': 'All insurance premiums'},
        {'name': 'Health Insurance', 'desc': 'Health insurance premium'},
        {'name': 'Life Insurance', 'desc': 'Life insurance premium'},
        {'name': 'Term Insurance', 'desc': 'Term insurance premium'},
        {'name': 'Vehicle Insurance', 'desc': 'Vehicle insurance premium'},
        {'name': 'Property Insurance', 'desc': 'Property insurance premium'},
        {'name': 'Travel Insurance', 'desc': 'Travel insurance premium'},
        {'name': 'Accident Insurance', 'desc': 'Accident insurance premium'},
        {'name': 'Other Insurance', 'desc': 'Other insurance premiums'},
        {'name': 'Entertainment', 'desc': 'All entertainment expenses'},
        {'name': 'Movies', 'desc': 'Movie tickets'},
        {'name': 'Subscriptions', 'desc': 'Subscription services'},
        {'name': 'Games', 'desc': 'Gaming expenses'},
        {'name': 'Concerts', 'desc': 'Concert tickets'},
        {'name': 'Events', 'desc': 'Event tickets'},
        {'name': 'Sports', 'desc': 'Sports activities'},
        {'name': 'Memberships', 'desc': 'Membership fees'},
        {'name': 'Other Entertainment', 'desc': 'Other entertainment'},
        {'name': 'Education', 'desc': 'All education expenses'},
        {'name': 'Tuition Fees', 'desc': 'Tuition fees'},
        {'name': 'Books', 'desc': 'Books and study materials'},
        {'name': 'Courses', 'desc': 'Online or offline courses'},
        {'name': 'Stationery', 'desc': 'Stationery and supplies'},
        {'name': 'Travel', 'desc': 'All travel expenses'},
        {'name': 'Flights', 'desc': 'Flight bookings'},
        {'name': 'Hotels', 'desc': 'Hotel bookings'},
        {'name': 'Tours', 'desc': 'Tour packages'},
        {'name': 'Visa/Passport Fees', 'desc': 'Visa and passport fees'},
        {'name': 'Personal Care', 'desc': 'Personal care expenses'},
        {'name': 'Salon', 'desc': 'Salon services'},
        {'name': 'Gym', 'desc': 'Gym membership'},
        {'name': 'Spa', 'desc': 'Spa services'},
        {'name': 'Cosmetics', 'desc': 'Cosmetics and beauty products'},
        {'name': 'Miscellaneous', 'desc': 'Miscellaneous expenses'},
        {'name': 'Gifts', 'desc': 'Gift purchases'},
        {'name': 'Donations', 'desc': 'Charitable donations'},
        {'name': 'Pet Care', 'desc': 'Pet care expenses'},
        {'name': 'Other Miscellaneous', 'desc': 'Other miscellaneous'},
        {'name': 'Cash Withdrawal', 'desc': 'ATM cash withdrawal'},
        {'name': 'Debt Repayment', 'desc': 'Debt repayment'},
        {'name': 'Loan Given', 'desc': 'Money lent to others'},
      ];
      for (final item in expenseData) {
        defaults.add(Category(
          name: item['name']!,
          description: item['desc'],
          type: CategoryType.expense,
          icon: 'arrow_upward',
          color: '#F44336',
          isInternal: false,
        ));
      }

      for (final category in defaults) {
        await _categoryDatabase.insertCategory(category);
      }

      await prefs.setBool(seedKey, true);
      await loadCategories();
    } catch (_) {
      // Silent fail — don't block app launch
    }
  }

  /// Load all categories from database
  Future<void> loadCategories() async {
    _setLoading(true);
    try {
      _categories = await _categoryDatabase.getAllCategories();
      _error = null;
    } catch (e) {
      _error = 'Failed to load categories: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Add a new category
  Future<bool> addCategory(Category category) async {
    try {
      await _categoryDatabase.insertCategory(category);
      await loadCategories();
      return true;
    } catch (e) {
      _error = 'Failed to add category: $e';
      notifyListeners();
      return false;
    }
  }

  /// Update an existing category
  Future<bool> updateCategory(Category category) async {
    try {
      await _categoryDatabase.updateCategory(category);
      await loadCategories();
      return true;
    } catch (e) {
      _error = 'Failed to update category: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a category (cannot delete internal categories)
  Future<bool> deleteCategory(String categoryId) async {
    try {
      final category = getCategoryById(categoryId);
      if (category != null && category.isInternal) {
        _error = 'Cannot delete internal system categories';
        notifyListeners();
        return false;
      }
      await _categoryDatabase.deleteCategory(categoryId);
      await loadCategories();
      return true;
    } catch (e) {
      _error = 'Failed to delete category: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get category by ID
  Category? getCategoryById(String id) {
    try {
      return _categories.firstWhere((category) => category.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get categories by type
  Future<List<Category>> getCategoriesByType(CategoryType type) async {
    try {
      return await _categoryDatabase.getCategoriesByType(type);
    } catch (e) {
      _error = 'Failed to get categories by type: $e';
      notifyListeners();
      return [];
    }
  }

  /// Get child categories for a parent category
  Future<List<Category>> getChildCategories(String parentId) async {
    try {
      return await _categoryDatabase.getChildCategories(parentId);
    } catch (e) {
      _error = 'Failed to get child categories: $e';
      notifyListeners();
      return [];
    }
  }

  /// Get root categories (categories without parent)
  Future<List<Category>> getRootCategories() async {
    try {
      return await _categoryDatabase.getRootCategories();
    } catch (e) {
      _error = 'Failed to get root categories: $e';
      notifyListeners();
      return [];
    }
  }

  /// Search categories by name
  Future<List<Category>> searchCategories(String query) async {
    try {
      return await _categoryDatabase.searchCategories(query);
    } catch (e) {
      _error = 'Failed to search categories: $e';
      notifyListeners();
      return [];
    }
  }

  /// Get categories count by type
  Future<int> getCategoriesCountByType(CategoryType type) async {
    try {
      return await _categoryDatabase.getCategoriesCountByType(type);
    } catch (e) {
      _error = 'Failed to get categories count by type: $e';
      notifyListeners();
      return 0;
    }
  }

  /// Get total categories count
  Future<int> getCategoriesCount() async {
    try {
      return await _categoryDatabase.getCategoriesCount();
    } catch (e) {
      _error = 'Failed to get categories count: $e';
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