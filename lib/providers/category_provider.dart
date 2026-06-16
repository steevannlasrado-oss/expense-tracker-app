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
      const seedKey = 'defaults_seeded_categories';
      if (prefs.getBool(seedKey) == true) return;

      final existing = await _categoryDatabase.getCategoriesCount();
      if (existing > 0) {
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = <Category>[];

      // === INCOME CATEGORIES ===
      final incomeNames = [
        'Salary',
        'Bonus',
        'Business Income',
        'Freelance',
        'Interest',
        'Dividends',
        'Rental Income',
        'Cashbacks',
        'Rewards',
        'Other Income',
        'Cash Deposit',
        'Borrowed Money',
        'Loan Repayment Received',
        'Loan Received',
      ];
      for (final name in incomeNames) {
        defaults.add(Category(
          name: name,
          description: 'Income: $name',
          type: CategoryType.income,
          icon: 'arrow_downward',
          color: '#4CAF50',
          isInternal: false,
        ));
      }

      // === EXPENSE CATEGORIES ===
      final expenseNames = [
        'Food & Dining',
        'Groceries',
        'Restaurants',
        'Coffee/Tea',
        'Online Food Orders',
        'Snacks & Fast Food',
        'Bakery',
        'Transport',
        'Fuel',
        'Public Transport',
        'Train Tickets',
        'Car Expenses',
        'Cab/Taxi Booking',
        'Auto Rickshaw Booking',
        'Bus Tickets',
        'Flight Tickets',
        'Utilities',
        'Electricity',
        'Gas',
        'Water',
        'Internet',
        'Mobile Recharge',
        'Cable/DTH',
        'Housing',
        'Rent',
        'Maintenance',
        'Repairs',
        'Property Tax',
        'Insurance',
        'Health Insurance',
        'Life Insurance',
        'Term Insurance',
        'Vehicle Insurance',
        'Property Insurance',
        'Travel Insurance',
        'Accident Insurance',
        'Other Insurance',
        'Entertainment',
        'Movies',
        'Subscriptions',
        'Games',
        'Concerts',
        'Events',
        'Sports',
        'Memberships',
        'Other Entertainment',
        'Education',
        'Tuition Fees',
        'Books',
        'Courses',
        'Stationery',
        'Travel',
        'Flights',
        'Hotels',
        'Tours',
        'Visa/Passport Fees',
        'Personal Care',
        'Salon',
        'Gym',
        'Spa',
        'Cosmetics',
        'Miscellaneous',
        'Gifts',
        'Donations',
        'Pet Care',
        'Other Miscellaneous',
        'Cash Withdrawal',
        'Debt Repayment',
        'Loan Given',
      ];
      for (final name in expenseNames) {
        defaults.add(Category(
          name: name,
          description: 'Expense: $name',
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