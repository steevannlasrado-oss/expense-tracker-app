import 'package:flutter/foundation.dart' hide Category;
import '../models/category.dart';
import '../database/category_database.dart';

/// Provider class for managing Category state
class CategoryProvider with ChangeNotifier {
  final CategoryDatabase _categoryDatabase = CategoryDatabase();

  List<Category> _categories = [];
  bool _isLoading = false;
  String? _error;

  /// All categories including internal (for admin/debug views)
  List<Category> get allCategories => _categories;

  /// Expense categories excluding internal (for normal UI)
  List<Category> get expenseCategories =>
      _categories.where((c) => c.type == CategoryType.expense && !c.isInternal).toList();

  /// Income categories excluding internal (for normal UI)
  List<Category> get incomeCategories =>
      _categories.where((c) => c.type == CategoryType.income && !c.isInternal).toList();

  /// All categories excluding internal (for general lists)
  List<Category> get categories =>
      _categories.where((c) => !c.isInternal).toList();

  /// Transfer category (internal, hidden from normal lists)
  Category? get transferCategory =>
      _categories.where((c) => c.id == transferCategoryId).firstOrNull;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Seed default categories. Idempotent — only inserts missing entries by name+type.
  Future<void> seedDefaultCategories() async {
    try {
      final defaults = <Category>[
        // ===== INCOME CATEGORIES =====
        Category(name: 'Salary', type: CategoryType.income, description: 'Monthly salary income', icon: 'payments', color: '#4CAF50'),
        Category(name: 'Bonus', type: CategoryType.income, description: 'Performance or annual bonus', icon: 'emoji_events', color: '#8BC34A'),
        Category(name: 'Business Income', type: CategoryType.income, description: 'Income from business activities', icon: 'business', color: '#009688'),
        Category(name: 'Freelance', type: CategoryType.income, description: 'Freelance project income', icon: 'work', color: '#607D8B'),
        Category(name: 'Interest', type: CategoryType.income, description: 'Bank interest earned', icon: 'savings', color: '#00BCD4'),
        Category(name: 'Dividends', type: CategoryType.income, description: 'Stock dividend income', icon: 'trending_up', color: '#3F51B5'),
        Category(name: 'Rental Income', type: CategoryType.income, description: 'Income from rental property', icon: 'home_work', color: '#795548'),
        Category(name: 'Cashbacks', type: CategoryType.income, description: 'Cashback from cards or apps', icon: 'card_giftcard', color: '#FF9800'),
        Category(name: 'Rewards', type: CategoryType.income, description: 'Loyalty program rewards', icon: 'star', color: '#FFC107'),
        Category(name: 'Other Income', type: CategoryType.income, description: 'Miscellaneous income', icon: 'add_circle', color: '#9E9E9E'),
        Category(name: 'Cash Deposit', type: CategoryType.income, description: 'Cash deposited into account', icon: 'account_balance_wallet', color: '#4CAF50'),
        Category(name: 'Borrowed Money', type: CategoryType.income, description: 'Money borrowed from others', icon: 'handshake', color: '#FF5722'),
        Category(name: 'Loan Repayment Received', type: CategoryType.income, description: 'Repayment received for loan given', icon: 'receipt_long', color: '#00BCD4'),
        Category(name: 'Loan Received', type: CategoryType.income, description: 'Loan amount received', icon: 'real_estate_agent', color: '#673AB7'),

        // ===== EXPENSE CATEGORIES =====
        // Food & Dining
        Category(name: 'Food & Dining', type: CategoryType.expense, description: 'General food and dining', icon: 'restaurant', color: '#FF5722'),
        Category(name: 'Groceries', type: CategoryType.expense, description: 'Grocery shopping', icon: 'shopping_cart', color: '#4CAF50'),
        Category(name: 'Restaurants', type: CategoryType.expense, description: 'Restaurant meals', icon: 'local_dining', color: '#FF9800'),
        Category(name: 'Coffee/Tea', type: CategoryType.expense, description: 'Coffee and tea purchases', icon: 'coffee', color: '#795548'),
        Category(name: 'Online Food Orders', type: CategoryType.expense, description: 'Food delivery apps', icon: 'delivery_dining', color: '#F44336'),
        Category(name: 'Snacks & Fast Food', type: CategoryType.expense, description: 'Snacks and fast food', icon: 'fastfood', color: '#FF5722'),
        Category(name: 'Bakery', type: CategoryType.expense, description: 'Bakery items', icon: 'bakery_dining', color: '#FF9800'),

        // Transport
        Category(name: 'Transport', type: CategoryType.expense, description: 'General transport expenses', icon: 'directions_car', color: '#2196F3'),
        Category(name: 'Fuel', type: CategoryType.expense, description: 'Vehicle fuel', icon: 'local_gas_station', color: '#F44336'),
        Category(name: 'Public Transport', type: CategoryType.expense, description: 'Public transportation', icon: 'train', color: '#3F51B5'),
        Category(name: 'Train Tickets', type: CategoryType.expense, description: 'Train travel tickets', icon: 'directions_railway', color: '#009688'),
        Category(name: 'Car Expenses', type: CategoryType.expense, description: 'Car maintenance and repairs', icon: 'car_repair', color: '#FF5722'),
        Category(name: 'Cab/Taxi Booking', type: CategoryType.expense, description: 'Cab and taxi rides', icon: 'local_taxi', color: '#FFC107'),
        Category(name: 'Auto Rickshaw Booking', type: CategoryType.expense, description: 'Auto rickshaw rides', icon: 'electric_rickshaw', color: '#8BC34A'),
        Category(name: 'Bus Tickets', type: CategoryType.expense, description: 'Bus travel tickets', icon: 'directions_bus', color: '#00BCD4'),
        Category(name: 'Flight Tickets', type: CategoryType.expense, description: 'Air travel tickets', icon: 'flight', color: '#9C27B0'),

        // Utilities
        Category(name: 'Utilities', type: CategoryType.expense, description: 'General utilities', icon: 'bolt', color: '#FF9800'),
        Category(name: 'Housing', type: CategoryType.expense, description: 'Housing and rent', icon: 'home', color: '#9C27B0'),
        Category(name: 'Insurance', type: CategoryType.expense, description: 'Insurance premiums', icon: 'shield', color: '#3F51B5'),

        // Entertainment
        Category(name: 'Entertainment', type: CategoryType.expense, description: 'General entertainment', icon: 'movie', color: '#E91E63'),

        // Education
        Category(name: 'Education', type: CategoryType.expense, description: 'Education expenses', icon: 'school', color: '#3F51B5'),

        // Travel
        Category(name: 'Travel', type: CategoryType.expense, description: 'Travel expenses', icon: 'flight_takeoff', color: '#00BCD4'),

        // Personal Care
        Category(name: 'Personal Care', type: CategoryType.expense, description: 'Personal care and grooming', icon: 'spa', color: '#E91E63'),

        // Miscellaneous
        Category(name: 'Miscellaneous', type: CategoryType.expense, description: 'Miscellaneous expenses', icon: 'more_horiz', color: '#607D8B'),
        Category(name: 'Cash Withdrawal', type: CategoryType.expense, description: 'ATM cash withdrawal', icon: 'atm', color: '#795548'),
        Category(name: 'Debt Repayment', type: CategoryType.expense, description: 'Debt or EMI repayment', icon: 'receipt', color: '#F44336'),
        Category(name: 'Loan Given', type: CategoryType.expense, description: 'Money lent to others', icon: 'handshake', color: '#FF5722'),

        // ===== TRANSFER (INTERNAL) =====
        Category(id: transferCategoryId, name: 'Transfer', type: CategoryType.expense, description: 'Internal account transfers', icon: 'swap_horiz', color: '#795548', isInternal: true),
      ];

      int inserted = 0;
      int skipped = 0;
      for (final category in defaults) {
        try {
          final existing = await _categoryDatabase.getCategoryByName(category.name, category.type);
          if (existing != null) { skipped++; continue; }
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
    try { return _categories.firstWhere((c) => c.id == id); }
    catch (e) { return null; }
  }

  Future<List<Category>> getCategoriesByType(CategoryType type) async {
    try { return await _categoryDatabase.getCategoriesByType(type); }
    catch (e) { _error = 'Failed to get categories by type: $e'; notifyListeners(); return []; }
  }

  Future<List<Category>> getChildCategories(String parentId) async {
    try { return await _categoryDatabase.getChildCategories(parentId); }
    catch (e) { _error = 'Failed to get child categories: $e'; notifyListeners(); return []; }
  }

  Future<List<Category>> getRootCategories() async {
    try { return await _categoryDatabase.getRootCategories(); }
    catch (e) { _error = 'Failed to get root categories: $e'; notifyListeners(); return []; }
  }

  Future<List<Category>> searchCategories(String query) async {
    try { return await _categoryDatabase.searchCategories(query); }
    catch (e) { _error = 'Failed to search categories: $e'; notifyListeners(); return []; }
  }

  Future<int> getCategoriesCountByType(CategoryType type) async {
    try { return await _categoryDatabase.getCategoriesCountByType(type); }
    catch (e) { _error = 'Failed to get categories count: $e'; notifyListeners(); return 0; }
  }

  Future<int> getCategoriesCount() async {
    try { return await _categoryDatabase.getCategoriesCount(); }
    catch (e) { _error = 'Failed to get categories count: $e'; notifyListeners(); return 0; }
  }

  void clearError() { _error = null; notifyListeners(); }
  void _setLoading(bool loading) { _isLoading = loading; notifyListeners(); }
}