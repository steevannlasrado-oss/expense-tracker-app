import 'package:flutter/foundation.dart' hide Category;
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

  List<Category> get expenseCategories =>
      _categories.where((c) => c.type == CategoryType.expense).toList();

  List<Category> get incomeCategories =>
      _categories.where((c) => c.type == CategoryType.income).toList();

  Category? get transferCategory =>
      _categories.where((c) => c.id == transferCategoryId).firstOrNull;

  /// Seed default categories. Idempotent — only inserts missing entries by name+type.
  /// Safe to call every time the app starts.
  Future<void> seedDefaultCategories() async {
    try {
      final defaults = <Category>[
        // Expense categories
        Category(name: 'Food', type: CategoryType.expense, description: 'Food and dining expenses', icon: 'restaurant', color: '#FF5722'),
        Category(name: 'Transport', type: CategoryType.expense, description: 'Transportation costs', icon: 'directions_car', color: '#2196F3'),
        Category(name: 'Rent', type: CategoryType.expense, description: 'Rent and housing', icon: 'home', color: '#9C27B0'),
        Category(name: 'Utilities', type: CategoryType.expense, description: 'Electricity, water, internet', icon: 'bolt', color: '#FF9800'),
        Category(name: 'Entertainment', type: CategoryType.expense, description: 'Movies, games, hobbies', icon: 'movie', color: '#E91E63'),
        Category(name: 'Shopping', type: CategoryType.expense, description: 'Clothing, electronics, etc.', icon: 'shopping_bag', color: '#00BCD4'),
        Category(name: 'Health', type: CategoryType.expense, description: 'Medical and health expenses', icon: 'local_hospital', color: '#F44336'),
        Category(name: 'Education', type: CategoryType.expense, description: 'Books, courses, tuition', icon: 'school', color: '#3F51B5'),
        // Income categories
        Category(name: 'Salary', type: CategoryType.income, description: 'Monthly salary income', icon: 'payments', color: '#4CAF50'),
        Category(name: 'Cashback', type: CategoryType.income, description: 'Cashback rewards', icon: 'card_giftcard', color: '#8BC34A'),
        Category(name: 'Rewards', type: CategoryType.income, description: 'Loyalty rewards', icon: 'star', color: '#CDDC39'),
        Category(name: 'Interest', type: CategoryType.income, description: 'Bank interest earned', icon: 'savings', color: '#009688'),
        Category(name: 'Bonus', type: CategoryType.income, description: 'Performance bonus', icon: 'emoji_events', color: '#FFC107'),
        Category(name: 'Freelance', type: CategoryType.income, description: 'Freelance income', icon: 'work', color: '#607D8B'),
        // Internal transfer category
        Category(id: transferCategoryId, name: 'Transfer', type: CategoryType.expense, description: 'Internal account transfers', icon: 'swap_horiz', color: '#795548', isInternal: true),
      ];

      int inserted = 0;
      int skipped = 0;
      for (final category in defaults) {
        try {
          final existing = await _categoryDatabase.getCategoryByName(category.name, category.type);
          if (existing != null) {
            skipped++;
            continue;
          }
          await _categoryDatabase.insertCategory(category);
          inserted++;
        } catch (e) {
          debugPrint('[Seed] Failed to insert category "${category.name}": $e');
        }
      }

      debugPrint('[Seed] Categories: $inserted inserted, $skipped already existed');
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
      _error = 'Failed to get categories count: $e';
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