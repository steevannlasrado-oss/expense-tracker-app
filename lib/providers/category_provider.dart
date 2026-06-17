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

  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Category> get incomeCategories => _categories
      .where((c) => c.type == CategoryType.income && !c.isInternal)
      .toList();

  List<Category> get expenseCategories => _categories
      .where((c) => c.type == CategoryType.expense && !c.isInternal)
      .toList();

  Category? get transferCategory => _categories
      .where((c) => c.id == transferCategoryId)
      .firstOrNull;

  /// Seed default categories on first launch. Safe to call multiple times.
  Future<void> seedDefaultCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const seedKey = 'defaults_seeded_categories_v3';
      if (prefs.getBool(seedKey) == true) {
        debugPrint('[Seed] Categories already seeded, skipping');
        return;
      }

      final existing = await _categoryDatabase.getCategoriesCount();
      if (existing > 0) {
        debugPrint('[Seed] Categories table has $existing rows, marking seeded');
        await prefs.setBool(seedKey, true);
        return;
      }

      final defaults = <Category>[];

      // === INCOME CATEGORIES ===
      final incomeData = <Map<String, String>>[
        {'name': 'Salary', 'desc': 'Regular employment income'},
        {'name': 'Cashback', 'desc': 'Cashback rewards from cards or apps'},
        {'name': 'Rewards', 'desc': 'Loyalty or reward points redeemed'},
        {'name': 'Interest', 'desc': 'Interest from savings or deposits'},
        {'name': 'Bonus', 'desc': 'Performance or annual bonus'},
        {'name': 'Freelance', 'desc': 'Freelance project income'},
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
        {'name': 'Food', 'desc': 'Food and dining expenses'},
        {'name': 'Transport', 'desc': 'Transport and travel expenses'},
        {'name': 'Rent', 'desc': 'Rent and housing expenses'},
        {'name': 'Utilities', 'desc': 'Utility bills and services'},
        {'name': 'Entertainment', 'desc': 'Entertainment and leisure'},
        {'name': 'Shopping', 'desc': 'Shopping and purchases'},
        {'name': 'Health', 'desc': 'Health and medical expenses'},
        {'name': 'Education', 'desc': 'Education and learning expenses'},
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

      // === TRANSFER CATEGORY (internal) ===
      defaults.add(Category(
        id: transferCategoryId,
        name: 'Transfer',
        description: 'Internal transfer between accounts',
        type: CategoryType.expense,
        icon: 'swap_horiz',
        color: '#2196F3',
        isInternal: true,
      ));

      int inserted = 0;
      for (final category in defaults) {
        try {
          await _categoryDatabase.insertCategory(category);
          inserted++;
        } catch (e) {
          debugPrint('[Seed] Failed to insert category "${category.name}": $e');
        }
      }

      debugPrint('[Seed] Inserted $inserted/${defaults.length} default categories');
      await prefs.setBool(seedKey, true);
      await loadCategories();
    } catch (e) {
      debugPrint('[Seed] Category seeding error: $e');
    }
  }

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

  Category? getCategoryById(String id) {
    try {
      return _categories.firstWhere((category) => category.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<List<Category>> getCategoriesByType(CategoryType type) async {
    try {
      return await _categoryDatabase.getCategoriesByType(type);
    } catch (e) {
      _error = 'Failed to get categories by type: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Category>> getChildCategories(String parentId) async {
    try {
      return await _categoryDatabase.getChildCategories(parentId);
    } catch (e) {
      _error = 'Failed to get child categories: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Category>> getRootCategories() async {
    try {
      return await _categoryDatabase.getRootCategories();
    } catch (e) {
      _error = 'Failed to get root categories: $e';
      notifyListeners();
      return [];
    }
  }

  Future<List<Category>> searchCategories(String query) async {
    try {
      return await _categoryDatabase.searchCategories(query);
    } catch (e) {
      _error = 'Failed to search categories: $e';
      notifyListeners();
      return [];
    }
  }

  Future<int> getCategoriesCountByType(CategoryType type) async {
    try {
      return await _categoryDatabase.getCategoriesCountByType(type);
    } catch (e) {
      _error = 'Failed to get categories count by type: $e';
      notifyListeners();
      return 0;
    }
  }

  Future<int> getCategoriesCount() async {
    try {
      return await _categoryDatabase.getCategoriesCount();
    } catch (e) {
      _error = 'Failed to get categories count: $e';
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