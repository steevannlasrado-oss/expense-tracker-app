import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/payment_type.dart';
import '../models/event.dart';
import '../models/place.dart';
import '../providers/transaction_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/event_provider.dart';
import '../providers/place_provider.dart';
import 'transaction_form_screen.dart';

/// Screen to display all transactions with search, filters, and pagination
class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  static const int _pageSize = 20;
  int _currentPage = 0;
  bool _isLoadingMore = false;
  bool _hasMoreData = true;

  String _searchQuery = '';
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedPaymentTypeId;
  String? _selectedEventId;
  String? _selectedPlaceId;
  bool? _selectedTransactionType;

  List<Transaction> _transactions = [];
  bool _isLoading = false;
  String? _error;

  List<Category> _categories = [];
  List<Account> _accounts = [];
  List<PaymentType> _paymentTypes = [];
  List<Event> _events = [];
  List<Place> _places = [];

  static const String _groupByKey = 'group_transactions_by';
  String _groupBy = 'day';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadGroupBy();
    _loadFilterOptions();
    _loadTransactions();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGroupBy() async {
    final prefs = await SharedPreferences.getInstance();
    _groupBy = prefs.getString(_groupByKey) ?? 'day';
  }

  String _getGroupKey(DateTime date) {
    switch (_groupBy) {
      case 'month':
        return DateFormat('MMM yyyy').format(date);
      case 'year':
        return DateFormat('yyyy').format(date);
      default:
        return DateFormat('dd MMM yyyy').format(date);
    }
  }

  List<Map<String, dynamic>> _buildGroupedItems() {
    final List<Map<String, dynamic>> items = [];
    final Map<String, List<Transaction>> groups = {};

    for (final t in _transactions) {
      final key = _getGroupKey(t.date);
      groups.putIfAbsent(key, () => []);
      groups[key]!.add(t);
    }

    for (final entry in groups.entries) {
      double totalExpense = 0;
      for (final t in entry.value) {
        if (t.isExpense) {
          totalExpense += t.amount;
        }
      }
      items.add({'type': 'header', 'label': entry.key, 'total': totalExpense});
      for (final t in entry.value) {
        items.add({'type': 'transaction', 'transaction': t});
      }
    }

    return items;
  }

  Future<void> _loadFilterOptions() async {
    final categoryProvider = Provider.of<CategoryProvider>(
      context,
      listen: false,
    );
    final accountProvider = Provider.of<AccountProvider>(
      context,
      listen: false,
    );
    final paymentTypeProvider = Provider.of<PaymentTypeProvider>(
      context,
      listen: false,
    );
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final placeProvider = Provider.of<PlaceProvider>(context, listen: false);

    await Future.wait([
      categoryProvider.loadCategories(),
      accountProvider.loadAccounts(),
      paymentTypeProvider.loadPaymentTypes(),
      eventProvider.loadEvents(),
      placeProvider.loadPlaces(),
    ]);

    setState(() {
      _categories = categoryProvider.allCategories;
      _accounts = accountProvider.accounts;
      _paymentTypes = paymentTypeProvider.paymentTypes;
      _events = eventProvider.events;
      _places = placeProvider.places;
    });
  }

  Future<void> _loadTransactions({bool reset = false}) async {
    if (reset) {
      _currentPage = 0;
      _hasMoreData = true;
      _transactions = [];
    }

    setState(() {
      _isLoading = reset;
      _isLoadingMore = !reset;
      _error = null;
    });

    try {
      final transactionProvider = Provider.of<TransactionProvider>(
        context,
        listen: false,
      );

      final newTransactions = await transactionProvider.getFilteredTransactions(
        searchQuery: _searchQuery.isNotEmpty ? _searchQuery : null,
        startDate: _startDate,
        endDate: _endDate,
        categoryId: _selectedCategoryId,
        accountId: _selectedAccountId,
        paymentTypeId: _selectedPaymentTypeId,
        eventId: _selectedEventId,
        placeId: _selectedPlaceId,
        isExpense: _selectedTransactionType,
        limit: _pageSize,
        offset: _currentPage * _pageSize,
      );

      setState(() {
        if (reset) {
          _transactions = newTransactions;
        } else {
          _transactions.addAll(newTransactions);
        }
        _hasMoreData = newTransactions.length == _pageSize;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load transactions: $e';
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMoreData) {
        _currentPage++;
        _loadTransactions();
      }
    }
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
    });
    _loadTransactions(reset: true);
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _FilterBottomSheet(
        categories: _categories,
        accounts: _accounts,
        paymentTypes: _paymentTypes,
        events: _events,
        places: _places,
        startDate: _startDate,
        endDate: _endDate,
        selectedCategoryId: _selectedCategoryId,
        selectedAccountId: _selectedAccountId,
        selectedPaymentTypeId: _selectedPaymentTypeId,
        selectedEventId: _selectedEventId,
        selectedPlaceId: _selectedPlaceId,
        selectedTransactionType: _selectedTransactionType,
        onApply: (filters) {
          setState(() {
            _startDate = filters['startDate'];
            _endDate = filters['endDate'];
            _selectedCategoryId = filters['categoryId'];
            _selectedAccountId = filters['accountId'];
            _selectedPaymentTypeId = filters['paymentTypeId'];
            _selectedEventId = filters['eventId'];
            _selectedPlaceId = filters['placeId'];
            _selectedTransactionType = filters['isExpense'];
          });
          _loadTransactions(reset: true);
        },
        onClear: () {
          setState(() {
            _startDate = null;
            _endDate = null;
            _selectedCategoryId = null;
            _selectedAccountId = null;
            _selectedPaymentTypeId = null;
            _selectedEventId = null;
            _selectedPlaceId = null;
            _selectedTransactionType = null;
          });
          _loadTransactions(reset: true);
        },
      ),
    );
  }

  int get _activeFilterCount {
    int count = 0;
    if (_startDate != null || _endDate != null) count++;
    if (_selectedCategoryId != null) count++;
    if (_selectedAccountId != null) count++;
    if (_selectedPaymentTypeId != null) count++;
    if (_selectedEventId != null) count++;
    if (_selectedPlaceId != null) count++;
    if (_selectedTransactionType != null) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            icon: Badge(
              label: Text('$_activeFilterCount'),
              isLabelVisible: _activeFilterCount > 0,
              child: const Icon(Icons.filter_list),
            ),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          if (_activeFilterCount > 0) _buildActiveFiltersChips(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search by title, notes, or amount...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _onSearch('');
                  },
                )
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: _onSearch,
      ),
    );
  }

  Widget _buildActiveFiltersChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (_startDate != null || _endDate != null)
            _buildFilterChip(
              label: 'Date Range',
              onDeleted: () {
                setState(() {
                  _startDate = null;
                  _endDate = null;
                });
                _loadTransactions(reset: true);
              },
            ),
          if (_selectedCategoryId != null)
            _buildFilterChip(
              label: _categories
                  .firstWhere((c) => c.id == _selectedCategoryId)
                  .name,
              onDeleted: () {
                setState(() => _selectedCategoryId = null);
                _loadTransactions(reset: true);
              },
            ),
          if (_selectedAccountId != null)
            _buildFilterChip(
              label: _accounts
                  .firstWhere((a) => a.id == _selectedAccountId)
                  .name,
              onDeleted: () {
                setState(() => _selectedAccountId = null);
                _loadTransactions(reset: true);
              },
            ),
          if (_selectedPaymentTypeId != null)
            _buildFilterChip(
              label: _paymentTypes
                  .firstWhere((p) => p.id == _selectedPaymentTypeId)
                  .name,
              onDeleted: () {
                setState(() => _selectedPaymentTypeId = null);
                _loadTransactions(reset: true);
              },
            ),
          if (_selectedEventId != null)
            _buildFilterChip(
              label: _events.firstWhere((e) => e.id == _selectedEventId).name,
              onDeleted: () {
                setState(() => _selectedEventId = null);
                _loadTransactions(reset: true);
              },
            ),
          if (_selectedPlaceId != null)
            _buildFilterChip(
              label: _places.firstWhere((p) => p.id == _selectedPlaceId).name,
              onDeleted: () {
                setState(() => _selectedPlaceId = null);
                _loadTransactions(reset: true);
              },
            ),
          if (_selectedTransactionType != null)
            _buildFilterChip(
              label: _selectedTransactionType! ? 'Expense' : 'Income',
              onDeleted: () {
                setState(() => _selectedTransactionType = null);
                _loadTransactions(reset: true);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required VoidCallback onDeleted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(label),
        onDeleted: onDeleted,
        deleteIcon: const Icon(Icons.close, size: 18),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _buildErrorState();
    }

    if (_transactions.isEmpty) {
      return _buildEmptyState();
    }

    final groupedItems = _buildGroupedItems();

    return RefreshIndicator(
      onRefresh: () => _loadTransactions(reset: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: groupedItems.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == groupedItems.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final item = groupedItems[index];

          if (item['type'] == 'header') {
            return _GroupHeader(
              label: item['label'] as String,
              total: item['total'] as double,
            );
          }

          final transaction = item['transaction'] as Transaction;
          return _TransactionCard(
            transaction: transaction,
            category: _categories.firstWhere(
              (c) => c.id == transaction.categoryId,
              orElse: () =>
                  Category(name: 'Unknown', type: CategoryType.expense),
            ),
            account: _accounts.firstWhere(
              (a) => a.id == transaction.accountId,
              orElse: () => Account(name: 'Unknown'),
            ),
            onEdit: () => _editTransaction(transaction),
            onDelete: () => _confirmDelete(transaction),
          );
        },
      ),
    );
  }

  Future<void> _editTransaction(Transaction transaction) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TransactionFormScreen(existingTransaction: transaction),
      ),
    );
    _loadTransactions(reset: true);
  }

  Future<void> _confirmDelete(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text(
          'Are you sure you want to delete "${transaction.title}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _deleteTransaction(transaction);
    }
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    final transactionProvider = Provider.of<TransactionProvider>(
      context,
      listen: false,
    );
    final accountProvider = Provider.of<AccountProvider>(
      context,
      listen: false,
    );

    final success = await transactionProvider.deleteTransactionWithBalance(
      transaction,
      accountProvider,
    );

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaction deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _loadTransactions(reset: true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to delete transaction: ${transactionProvider.error}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text('Error', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _loadTransactions(reset: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions found',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty || _activeFilterCount > 0
                  ? 'Try adjusting your search or filters'
                  : 'Add your first transaction to get started',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String label;
  final double total;

  const _GroupHeader({required this.label, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          Builder(
            builder: (ctx) {
              final sym = Provider.of<CurrencyProvider>(
                ctx,
                listen: false,
              ).symbol;
              return Text(
                'Total $sym${total.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final Category category;
  final Account account;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _TransactionCard({
    required this.transaction,
    required this.category,
    required this.account,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.isExpense;
    final amount = transaction.amount;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isExpense
              ? Colors.red.withValues(alpha: 0.1)
              : Colors.green.withValues(alpha: 0.1),
          child: Icon(
            isExpense ? Icons.arrow_downward : Icons.arrow_upward,
            color: isExpense ? Colors.red : Colors.green,
          ),
        ),
        title: Text(
          transaction.title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DateFormat('MMM dd, yyyy - hh:mm a').format(transaction.date)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.category,
                  size: 14,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(width: 4),
                Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.account_balance_wallet,
                  size: 14,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(width: 4),
                Text(
                  account.name,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ],
            ),
            if (transaction.notes != null && transaction.notes!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  transaction.notes!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.outline,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Builder(
              builder: (ctx) {
                final sym = Provider.of<CurrencyProvider>(
                  ctx,
                  listen: false,
                ).symbol;
                return Text(
                  '${isExpense ? '-' : '+'}$sym${amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isExpense ? Colors.red : Colors.green,
                  ),
                );
              },
            ),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == 'edit' && onEdit != null) {
                    onEdit!();
                  } else if (value == 'delete' && onDelete != null) {
                    onDelete!();
                  }
                },
                itemBuilder: (context) => [
                  if (onEdit != null)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 20),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                  if (onDelete != null)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 20, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }
}

class _FilterBottomSheet extends StatefulWidget {
  final List<Category> categories;
  final List<Account> accounts;
  final List<PaymentType> paymentTypes;
  final List<Event> events;
  final List<Place> places;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? selectedCategoryId;
  final String? selectedAccountId;
  final String? selectedPaymentTypeId;
  final String? selectedEventId;
  final String? selectedPlaceId;
  final bool? selectedTransactionType;
  final Function(Map<String, dynamic>) onApply;
  final VoidCallback onClear;

  const _FilterBottomSheet({
    required this.categories,
    required this.accounts,
    required this.paymentTypes,
    required this.events,
    required this.places,
    this.startDate,
    this.endDate,
    this.selectedCategoryId,
    this.selectedAccountId,
    this.selectedPaymentTypeId,
    this.selectedEventId,
    this.selectedPlaceId,
    this.selectedTransactionType,
    required this.onApply,
    required this.onClear,
  });

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedPaymentTypeId;
  String? _selectedEventId;
  String? _selectedPlaceId;
  bool? _selectedTransactionType;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
    _selectedCategoryId = widget.selectedCategoryId;
    _selectedAccountId = widget.selectedAccountId;
    _selectedPaymentTypeId = widget.selectedPaymentTypeId;
    _selectedEventId = widget.selectedEventId;
    _selectedPlaceId = widget.selectedPlaceId;
    _selectedTransactionType = widget.selectedTransactionType;
  }

  void _onEventChanged(String? eventId) {
    setState(() {
      _selectedEventId = eventId;
      if (eventId != null) {
        final event = widget.events.firstWhere((e) => e.id == eventId);
        _startDate = event.startDate;
        _endDate = event.endDate;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filters',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _startDate = null;
                          _endDate = null;
                          _selectedCategoryId = null;
                          _selectedAccountId = null;
                          _selectedPaymentTypeId = null;
                          _selectedEventId = null;
                          _selectedPlaceId = null;
                          _selectedTransactionType = null;
                        });
                      },
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSectionTitle('Transaction Type'),
                    _buildTransactionTypeFilter(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Date Range'),
                    _buildDateRangeFilter(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Category'),
                    _buildCategoryFilter(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Account'),
                    _buildAccountFilter(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Payment Method'),
                    _buildPaymentTypeFilter(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Event'),
                    _buildEventFilter(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Place'),
                    _buildPlaceFilter(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onApply({
                        'startDate': _startDate,
                        'endDate': _endDate,
                        'categoryId': _selectedCategoryId,
                        'accountId': _selectedAccountId,
                        'paymentTypeId': _selectedPaymentTypeId,
                        'eventId': _selectedEventId,
                        'placeId': _selectedPlaceId,
                        'isExpense': _selectedTransactionType,
                      });
                      Navigator.pop(context);
                    },
                    child: const Text('Apply Filters'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildTransactionTypeFilter() {
    return Wrap(
      spacing: 8,
      children: [
        FilterChip(
          label: const Text('All'),
          selected: _selectedTransactionType == null,
          onSelected: (selected) {
            setState(
              () => _selectedTransactionType = selected
                  ? null
                  : _selectedTransactionType,
            );
          },
        ),
        FilterChip(
          label: const Text('Expense'),
          selected: _selectedTransactionType == true,
          onSelected: (selected) {
            setState(() => _selectedTransactionType = selected ? true : null);
          },
        ),
        FilterChip(
          label: const Text('Income'),
          selected: _selectedTransactionType == false,
          onSelected: (selected) {
            setState(() => _selectedTransactionType = selected ? false : null);
          },
        ),
      ],
    );
  }

  Widget _buildDateRangeFilter() {
    return Column(
      children: [
        ListTile(
          title: const Text('Start Date'),
          subtitle: Text(
            _startDate != null
                ? DateFormat('MMM dd, yyyy').format(_startDate!)
                : 'Not set',
          ),
          trailing: const Icon(Icons.calendar_today),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _startDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (date != null) {
              setState(() => _startDate = date);
            }
          },
        ),
        ListTile(
          title: const Text('End Date'),
          subtitle: Text(
            _endDate != null
                ? DateFormat('MMM dd, yyyy').format(_endDate!)
                : 'Not set',
          ),
          trailing: const Icon(Icons.calendar_today),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _endDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (date != null) {
              setState(() => _endDate = date);
            }
          },
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedCategoryId,
      decoration: const InputDecoration(
        hintText: 'Select category',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<String>(
          value: null,
          child: Text('All Categories'),
        ),
        ...widget.categories.map((category) {
          return DropdownMenuItem<String>(
            value: category.id,
            child: Text(category.name),
          );
        }),
      ],
      onChanged: (value) {
        setState(() => _selectedCategoryId = value);
      },
    );
  }

  Widget _buildAccountFilter() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedAccountId,
      decoration: const InputDecoration(
        hintText: 'Select account',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<String>(
          value: null,
          child: Text('All Accounts'),
        ),
        ...widget.accounts.map((account) {
          return DropdownMenuItem<String>(
            value: account.id,
            child: Text(account.name),
          );
        }),
      ],
      onChanged: (value) {
        setState(() => _selectedAccountId = value);
      },
    );
  }

  Widget _buildPaymentTypeFilter() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedPaymentTypeId,
      decoration: const InputDecoration(
        hintText: 'Select payment method',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<String>(
          value: null,
          child: Text('All Payment Methods'),
        ),
        ...widget.paymentTypes.map((paymentType) {
          return DropdownMenuItem<String>(
            value: paymentType.id,
            child: Text(paymentType.name),
          );
        }),
      ],
      onChanged: (value) {
        setState(() => _selectedPaymentTypeId = value);
      },
    );
  }

  Widget _buildEventFilter() {
    if (widget.events.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No events available',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: _selectedEventId,
      decoration: const InputDecoration(
        hintText: 'Select event',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<String>(value: null, child: Text('All Events')),
        ...widget.events.map((event) {
          return DropdownMenuItem<String>(
            value: event.id,
            child: Text(event.name),
          );
        }),
      ],
      onChanged: _onEventChanged,
    );
  }

  Widget _buildPlaceFilter() {
    if (widget.places.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No places available',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: _selectedPlaceId,
      decoration: const InputDecoration(
        hintText: 'Select place',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<String>(value: null, child: Text('All Places')),
        ...widget.places.map((place) {
          return DropdownMenuItem<String>(
            value: place.id,
            child: Text(place.name),
          );
        }),
      ],
      onChanged: (value) {
        setState(() => _selectedPlaceId = value);
      },
    );
  }
}
