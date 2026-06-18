import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/budget_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/event_provider.dart';
import '../providers/place_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/chart_provider.dart';
import '../models/transaction.dart';

/// Screen displaying spending breakdown charts with filters
class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  int _selectedIndex = 0;
  bool _isLoading = false;
  String? _error;
  bool _showFilters = false;

  final List<String> _chartTitles = [
    'Expenses by Category',
    'Monthly Totals',
    'Spending Trend',
  ];

  final List<IconData> _chartIcons = [
    Icons.pie_chart,
    Icons.bar_chart,
    Icons.show_chart,
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final transactionProvider = Provider.of<TransactionProvider>(
        context,
        listen: false,
      );
      final categoryProvider = Provider.of<CategoryProvider>(
        context,
        listen: false,
      );
      final accountProvider = Provider.of<AccountProvider>(
        context,
        listen: false,
      );
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      final placeProvider = Provider.of<PlaceProvider>(context, listen: false);
      final paymentTypeProvider = Provider.of<PaymentTypeProvider>(
        context,
        listen: false,
      );
      await Future.wait([
        transactionProvider.loadTransactions(),
        categoryProvider.loadCategories(),
        accountProvider.loadAccounts(),
        eventProvider.loadEvents(),
        placeProvider.loadPlaces(),
        paymentTypeProvider.loadPaymentTypes(),
      ]);
    } catch (e) {
      _error = 'Failed to load chart data: $e';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Charts'),
        actions: [
          IconButton(
            icon: Icon(
              _showFilters ? Icons.filter_list_off : Icons.filter_list,
              color: _showFilters
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            onPressed: () => setState(() => _showFilters = !_showFilters),
            tooltip: 'Filters',
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: Column(
        children: [
          if (_showFilters) _buildFilterBar(),
          _buildActiveFilterChips(),
          _buildChartToggle(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _buildErrorState()
                : _buildChartContent(),
          ),
        ],
      ),
    );
  }

  // ==================== FILTER BAR ====================

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterButton(
              icon: Icons.date_range,
              label: 'Date',
              key: 'date',
              isActive: Provider.of<ChartProvider>(context).startDate != null,
            ),
            _buildFilterButton(
              icon: Icons.account_balance_wallet,
              label: 'Account',
              key: 'account',
              isActive: Provider.of<ChartProvider>(context).accountId != null,
            ),
            _buildFilterButton(
              icon: Icons.category,
              label: 'Category',
              key: 'category',
              isActive: Provider.of<ChartProvider>(context).categoryId != null,
            ),
            _buildFilterButton(
              icon: Icons.event,
              label: 'Event',
              key: 'event',
              isActive: Provider.of<ChartProvider>(context).eventId != null,
            ),
            _buildFilterButton(
              icon: Icons.location_on,
              label: 'Place',
              key: 'place',
              isActive: Provider.of<ChartProvider>(context).placeId != null,
            ),
            _buildFilterButton(
              icon: Icons.payment,
              label: 'Payment',
              key: 'paymentType',
              isActive:
                  Provider.of<ChartProvider>(context).paymentTypeId != null,
            ),
            _buildFilterButton(
              icon: Icons.swap_horiz,
              label: 'Type',
              key: 'transactionType',
              isActive: Provider.of<ChartProvider>(context).isExpense != null,
            ),
            _buildFilterButton(
              icon: Icons.currency_exchange,
              label: 'Currency',
              key: 'currency',
              isActive:
                  Provider.of<ChartProvider>(context).currencyCode != null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton({
    required IconData icon,
    required String label,
    required String key,
    required bool isActive,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 4),
            Text(label),
          ],
        ),
        selected: isActive,
        onSelected: (_) => _showFilterDialog(key),
      ),
    );
  }

  // ==================== FILTER DIALOGS ====================

  void _showFilterDialog(String filterKey) {
    switch (filterKey) {
      case 'date':
        _showDateFilterDialog();
        break;
      case 'account':
        _showAccountFilterDialog();
        break;
      case 'category':
        _showCategoryFilterDialog();
        break;
      case 'event':
        _showEventFilterDialog();
        break;
      case 'place':
        _showPlaceFilterDialog();
        break;
      case 'paymentType':
        _showPaymentTypeFilterDialog();
        break;
      case 'transactionType':
        _showTransactionTypeFilterDialog();
        break;
      case 'currency':
        _showCurrencyFilterDialog();
        break;
    }
  }

  void _showDateFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    DateTime? start = chartProvider.startDate;
    DateTime? end = chartProvider.endDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Pre-compute labels to avoid DateTime? in string interpolation
          final s = start; final String startStr = s != null ? DateFormat('MMM dd, yyyy').format(s) : '';
          final e = end; final String endStr = e != null ? DateFormat('MMM dd, yyyy').format(e) : '';

          return AlertDialog(
            title: const Text('Filter by Date Range'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    startStr.isNotEmpty
                        ? 'From: $startStr'
                        : 'Select start date',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: start ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() => start = picked);
                    }
                  },
                ),
                ListTile(
                  title: Text(
                    endStr.isNotEmpty ? 'To: $endStr' : 'Select end date',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: end ?? DateTime.now(),
                      firstDate: start ?? DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() => end = picked);
                    }
                  },
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('This Month'),
                      onPressed: () {
                        final now = DateTime.now();
                        setDialogState(() {
                          start = DateTime(now.year, now.month, 1);
                          end = DateTime(now.year, now.month + 1, 0);
                        });
                      },
                    ),
                    ActionChip(
                      label: const Text('Last 3 Months'),
                      onPressed: () {
                        final now = DateTime.now();
                        setDialogState(() {
                          start = DateTime(now.year, now.month - 2, 1);
                          end = DateTime(now.year, now.month + 1, 0);
                        });
                      },
                    ),
                    ActionChip(
                      label: const Text('This Year'),
                      onPressed: () {
                        final now = DateTime.now();
                        setDialogState(() {
                          start = DateTime(now.year, 1, 1);
                          end = DateTime(now.year, 12, 31);
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  chartProvider.setDateRange(null, null);
                  Navigator.pop(context);
                },
                child: const Text('Clear'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  chartProvider.setDateRange(start, end);
                  Navigator.pop(context);
                },
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAccountFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    final accountProvider = Provider.of<AccountProvider>(
      context,
      listen: false,
    );
    final accounts = accountProvider.accounts;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Account'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: accounts.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return RadioListTile<String?>(
                  title: const Text('All Accounts'),
                  value: null,
                  groupValue: chartProvider.accountId,
                  onChanged: (v) {
                    chartProvider.setAccount(v);
                    Navigator.pop(context);
                  },
                );
              }
              final account = accounts[index - 1];
              return RadioListTile<String?>(
                title: Text(account.name),
                value: account.id,
                groupValue: chartProvider.accountId,
                onChanged: (v) {
                  chartProvider.setAccount(v);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showCategoryFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    final categoryProvider = Provider.of<CategoryProvider>(
      context,
      listen: false,
    );
    final categories = categoryProvider.allCategories;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Category'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: categories.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return RadioListTile<String?>(
                  title: const Text('All Categories'),
                  value: null,
                  groupValue: chartProvider.categoryId,
                  onChanged: (v) {
                    chartProvider.setCategory(v);
                    Navigator.pop(context);
                  },
                );
              }
              final cat = categories[index - 1];
              return RadioListTile<String?>(
                title: Text(cat.name),
                value: cat.id,
                groupValue: chartProvider.categoryId,
                onChanged: (v) {
                  chartProvider.setCategory(v);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showEventFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final events = eventProvider.events;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Event'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: events.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return RadioListTile<String?>(
                  title: const Text('All Events'),
                  value: null,
                  groupValue: chartProvider.eventId,
                  onChanged: (v) {
                    chartProvider.setEvent(v);
                    Navigator.pop(context);
                  },
                );
              }
              final event = events[index - 1];
              return RadioListTile<String?>(
                title: Text(event.name),
                subtitle: Text(event.dateRangeString),
                value: event.id,
                groupValue: chartProvider.eventId,
                onChanged: (v) {
                  chartProvider.setEvent(v);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showPlaceFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    final placeProvider = Provider.of<PlaceProvider>(context, listen: false);
    final places = placeProvider.places;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Place'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: places.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return RadioListTile<String?>(
                  title: const Text('All Places'),
                  value: null,
                  groupValue: chartProvider.placeId,
                  onChanged: (v) {
                    chartProvider.setPlace(v);
                    Navigator.pop(context);
                  },
                );
              }
              final place = places[index - 1];
              return RadioListTile<String?>(
                title: Text(place.name),
                value: place.id,
                groupValue: chartProvider.placeId,
                onChanged: (v) {
                  chartProvider.setPlace(v);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showPaymentTypeFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    final ptProvider = Provider.of<PaymentTypeProvider>(context, listen: false);
    final paymentTypes = ptProvider.paymentTypes;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Payment Method'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: paymentTypes.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return RadioListTile<String?>(
                  title: const Text('All Payment Methods'),
                  value: null,
                  groupValue: chartProvider.paymentTypeId,
                  onChanged: (v) {
                    chartProvider.setPaymentType(v);
                    Navigator.pop(context);
                  },
                );
              }
              final pt = paymentTypes[index - 1];
              return RadioListTile<String?>(
                title: Text(pt.name),
                value: pt.id,
                groupValue: chartProvider.paymentTypeId,
                onChanged: (v) {
                  chartProvider.setPaymentType(v);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showTransactionTypeFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Transaction Type'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<bool?>(
              title: const Text('All Types'),
              value: null,
              groupValue: chartProvider.isExpense,
              onChanged: (v) {
                chartProvider.setTransactionType(v);
                Navigator.pop(context);
              },
            ),
            RadioListTile<bool?>(
              title: const Text('Expenses Only'),
              value: true,
              groupValue: chartProvider.isExpense,
              onChanged: (v) {
                chartProvider.setTransactionType(v);
                Navigator.pop(context);
              },
            ),
            RadioListTile<bool?>(
              title: const Text('Income Only'),
              value: false,
              groupValue: chartProvider.isExpense,
              onChanged: (v) {
                chartProvider.setTransactionType(v);
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showCurrencyFilterDialog() {
    final chartProvider = Provider.of<ChartProvider>(context, listen: false);
    final currencyProvider = Provider.of<CurrencyProvider>(
      context,
      listen: false,
    );
    final currencies = currencyProvider.currencies;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Currency'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: currencies.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return RadioListTile<String?>(
                  title: const Text('All Currencies'),
                  value: null,
                  groupValue: chartProvider.currencyCode,
                  onChanged: (v) {
                    chartProvider.setCurrency(v);
                    Navigator.pop(context);
                  },
                );
              }
              final currency = currencies[index - 1];
              return RadioListTile<String?>(
                title: Text('${currency.name} (${currency.isoCode})'),
                subtitle: Text(currency.symbol),
                value: currency.isoCode,
                groupValue: chartProvider.currencyCode,
                onChanged: (v) {
                  chartProvider.setCurrency(v);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  // ==================== ACTIVE FILTER CHIPS ====================

  Widget _buildActiveFilterChips() {
    return Consumer<ChartProvider>(
      builder: (context, chartProvider, child) {
        if (!chartProvider.hasActiveFilters) {
          return const SizedBox.shrink();
        }

        final chips = <Widget>[];

        if (chartProvider.startDate != null || chartProvider.endDate != null) {
          String label = 'Date: ';
          final sd = chartProvider.startDate;
          final ed = chartProvider.endDate;
          if (sd != null && ed != null) {
            label +=
                '${DateFormat('MMM dd').format(sd)} - ${DateFormat('MMM dd').format(ed)}';
          } else if (sd != null) {
            label += 'From ${DateFormat('MMM dd').format(sd)}';
          } else if (ed != null) {
            label += 'Until ${DateFormat('MMM dd').format(ed)}';
          }
          chips.add(_buildChip(label, 'date', chartProvider));
        }

        if (chartProvider.accountId != null) {
          final accountProvider = Provider.of<AccountProvider>(
            context,
            listen: false,
          );
          final account = accountProvider.accounts
              .where((a) => a.id == chartProvider.accountId)
              .firstOrNull;
          chips.add(
            _buildChip(
              'Account: ${account?.name ?? 'Unknown'}',
              'account',
              chartProvider,
            ),
          );
        }

        if (chartProvider.categoryId != null) {
          final categoryProvider = Provider.of<CategoryProvider>(
            context,
            listen: false,
          );
          final category = categoryProvider.allCategories
              .where((c) => c.id == chartProvider.categoryId)
              .firstOrNull;
          chips.add(
            _buildChip(
              'Category: ${category?.name ?? 'Unknown'}',
              'category',
              chartProvider,
            ),
          );
        }

        if (chartProvider.eventId != null) {
          final eventProvider = Provider.of<EventProvider>(
            context,
            listen: false,
          );
          final event = eventProvider.events
              .where((e) => e.id == chartProvider.eventId)
              .firstOrNull;
          chips.add(
            _buildChip(
              'Event: ${event?.name ?? 'Unknown'}',
              'event',
              chartProvider,
            ),
          );
        }

        if (chartProvider.placeId != null) {
          final placeProvider = Provider.of<PlaceProvider>(
            context,
            listen: false,
          );
          final place = placeProvider.places
              .where((p) => p.id == chartProvider.placeId)
              .firstOrNull;
          chips.add(
            _buildChip(
              'Place: ${place?.name ?? 'Unknown'}',
              'place',
              chartProvider,
            ),
          );
        }

        if (chartProvider.paymentTypeId != null) {
          final ptProvider = Provider.of<PaymentTypeProvider>(
            context,
            listen: false,
          );
          final pt = ptProvider.paymentTypes
              .where((p) => p.id == chartProvider.paymentTypeId)
              .firstOrNull;
          chips.add(
            _buildChip(
              'Payment: ${pt?.name ?? 'Unknown'}',
              'paymentType',
              chartProvider,
            ),
          );
        }

        if (chartProvider.isExpense != null) {
          chips.add(
            _buildChip(
              chartProvider.isExpense! ? 'Expenses Only' : 'Income Only',
              'transactionType',
              chartProvider,
            ),
          );
        }

        if (chartProvider.currencyCode != null) {
          chips.add(
            _buildChip(
              'Currency: ${chartProvider.currencyCode}',
              'currency',
              chartProvider,
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Expanded(child: Wrap(spacing: 6, runSpacing: 4, children: chips)),
              TextButton(
                onPressed: () => chartProvider.clearAll(),
                child: const Text('Clear All'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChip(String label, String key, ChartProvider chartProvider) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: () => chartProvider.clearFilter(key),
      visualDensity: VisualDensity.compact,
    );
  }

  // ==================== CHART TOGGLE ====================

  Widget _buildChartToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: List.generate(3, (index) {
          final isSelected = _selectedIndex == index;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 0 : 4,
                right: index == 2 ? 0 : 4,
              ),
              child: InkWell(
                onTap: () => setState(() => _selectedIndex = index),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    border: Border.all(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _chartIcons[index],
                        size: 20,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ['Pie', 'Bar', 'Line'][index],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ==================== ERROR STATE ====================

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
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CHART CONTENT ====================

  Widget _buildChartContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildPieChart();
      case 1:
        return _buildBarChart();
      case 2:
        return _buildLineChart();
      default:
        return const SizedBox();
    }
  }

  // ==================== PIE CHART ====================

  Widget _buildPieChart() {
    return Consumer3<TransactionProvider, CategoryProvider, ChartProvider>(
      builder:
          (
            context,
            transactionProvider,
            categoryProvider,
            chartProvider,
            child,
          ) {
            return FutureBuilder<List<Transaction>>(
              future: _getFilteredTransactions(
                transactionProvider,
                chartProvider,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final transactions = snapshot.data ?? [];
                final expensesByCategory = <String, double>{};
                for (final t in transactions.where((t) => t.isExpense)) {
                  expensesByCategory[t.categoryId] =
                      (expensesByCategory[t.categoryId] ?? 0) + t.amount;
                }
                final categories = categoryProvider.allCategories;

                if (expensesByCategory.isEmpty) {
                  return _buildEmptyState('No expense data to display');
                }

                final sections = <PieChartSectionData>[];
                double total = 0;
                for (final entry in expensesByCategory.entries) {
                  total += entry.value;
                }

                int colorIndex = 0;
                final fallbackColors = [
                  Colors.blue,
                  Colors.red,
                  Colors.green,
                  Colors.orange,
                  Colors.purple,
                  Colors.teal,
                  Colors.pink,
                  Colors.amber,
                  Colors.indigo,
                  Colors.cyan,
                ];

                for (final entry in expensesByCategory.entries) {
                  final category = categories
                      .where((c) => c.id == entry.key)
                      .firstOrNull;
                  final amount = entry.value;
                  final percentage = total > 0 ? (amount / total * 100) : 0;

                  Color sectionColor;
                  if (category != null) {
                    try {
                      sectionColor = Color(
                        int.parse(category.color.substring(1), radix: 16) +
                            0xFF000000,
                      );
                    } catch (_) {
                      sectionColor =
                          fallbackColors[colorIndex % fallbackColors.length];
                    }
                  } else {
                    sectionColor =
                        fallbackColors[colorIndex % fallbackColors.length];
                  }

                  sections.add(
                    PieChartSectionData(
                      value: amount,
                      title: '${percentage.toStringAsFixed(1)}%',
                      radius: 100,
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      color: sectionColor,
                    ),
                  );
                  colorIndex++;
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        _chartTitles[0],
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (ctx) {
                          final sym = Provider.of<CurrencyProvider>(
                            ctx,
                            listen: false,
                          ).symbol;
                          return Text(
                            'Total: $sym${total.toStringAsFixed(2)}',
                            style: Theme.of(ctx).textTheme.bodyLarge,
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 250,
                        child: PieChart(
                          PieChartData(
                            sections: sections,
                            centerSpaceRadius: 40,
                            sectionsSpace: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildLegend(
                        expensesByCategory,
                        categories,
                        fallbackColors,
                      ),
                    ],
                  ),
                );
              },
            );
          },
    );
  }

  Widget _buildLegend(
    Map<String, double> expensesByCategory,
    List categories,
    List<Color> fallbackColors,
  ) {
    return Consumer<BudgetProvider>(
      builder: (context, budgetProvider, child) {
        int colorIndex = 0;
        final items = <Widget>[];

        for (final entry in expensesByCategory.entries) {
          final category = categories
              .where((c) => c.id == entry.key)
              .firstOrNull;
          final categoryName = category?.name ?? 'Unknown';
          final amount = entry.value;

          Color dotColor;
          if (category != null) {
            try {
              dotColor = Color(
                int.parse(category.color.substring(1), radix: 16) + 0xFF000000,
              );
            } catch (_) {
              dotColor = fallbackColors[colorIndex % fallbackColors.length];
            }
          } else {
            dotColor = fallbackColors[colorIndex % fallbackColors.length];
          }

          final progress = budgetProvider.getBudgetProgress(entry.key, amount);
          final hasBudget = progress > 0;
          final progressColor = progress >= 1.0
              ? Colors.red
              : progress >= 0.8
              ? Colors.orange
              : Colors.green;

          items.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          categoryName,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Builder(
                        builder: (ctx) {
                          final sym = Provider.of<CurrencyProvider>(
                            ctx,
                            listen: false,
                          ).symbol;
                          return Text(
                            '$sym${amount.toStringAsFixed(2)}',
                            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  if (hasBudget) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const SizedBox(width: 22),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              minHeight: 4,
                              backgroundColor: Colors.grey[300],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                progressColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 10,
                            color: progressColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
          colorIndex++;
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Categories',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...items,
              ],
            ),
          ),
        );
      },
    );
  }

  // ==================== BAR CHART ====================

  Widget _buildBarChart() {
    return Consumer2<TransactionProvider, ChartProvider>(
      builder: (context, transactionProvider, chartProvider, child) {
        return FutureBuilder<List<Transaction>>(
          future: _getFilteredTransactions(transactionProvider, chartProvider),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final transactions = snapshot.data ?? [];
            final monthlyData = _calculateMonthlyTotals(transactions);

            if (monthlyData.isEmpty) {
              return _buildEmptyState('No transaction data to display');
            }

            final currencySymbol = Provider.of<CurrencyProvider>(
              context,
              listen: false,
            ).symbol;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    _chartTitles[1],
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 300,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: _getMaxY(monthlyData),
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final label = rodIndex == 0
                                  ? 'Income'
                                  : 'Expense';
                              return BarTooltipItem(
                                '$label\n$currencySymbol${rod.toY.toStringAsFixed(2)}',
                                const TextStyle(color: Colors.white),
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 50,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  '$currencySymbol${value.toInt()}',
                                  style: const TextStyle(fontSize: 10),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index >= 0 && index < monthlyData.length) {
                                  final monthDate =
                                      monthlyData[index]['month'] as DateTime;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      DateFormat('MMM').format(monthDate),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  );
                                }
                                return const Text('');
                              },
                            ),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: _buildBarGroups(monthlyData),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildBarLegend('Income', Colors.green),
                      const SizedBox(width: 24),
                      _buildBarLegend('Expenses', Colors.red),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBarLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  double _getMaxY(List<Map<String, dynamic>> data) {
    double max = 0;
    for (final d in data) {
      if ((d['income'] as double) > max) max = d['income'] as double;
      if ((d['expense'] as double) > max) max = d['expense'] as double;
    }
    return max > 0 ? max * 1.2 : 100;
  }

  List<BarChartGroupData> _buildBarGroups(List<Map<String, dynamic>> data) {
    return List.generate(data.length, (index) {
      final income = data[index]['income'] as double;
      final expense = data[index]['expense'] as double;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: income,
            color: Colors.green,
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
          BarChartRodData(
            toY: expense,
            color: Colors.red,
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });
  }

  // ==================== LINE CHART ====================

  Widget _buildLineChart() {
    return Consumer2<TransactionProvider, ChartProvider>(
      builder: (context, transactionProvider, chartProvider, child) {
        return FutureBuilder<List<Transaction>>(
          future: _getFilteredTransactions(transactionProvider, chartProvider),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final transactions = snapshot.data ?? [];
            final dailyData = _calculateDailyTrends(transactions);

            if (dailyData.isEmpty) {
              return _buildEmptyState('No transaction data to display');
            }

            final currencySymbol = Provider.of<CurrencyProvider>(
              context,
              listen: false,
            ).symbol;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    _chartTitles[2],
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Last 30 days',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 300,
                    child: LineChart(
                      LineChartData(
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipItems: (touchedSpots) {
                              return touchedSpots.map((spot) {
                                final label = spot.barIndex == 0
                                    ? 'Income'
                                    : 'Expense';
                                return LineTooltipItem(
                                  '$label\n$currencySymbol${spot.y.toStringAsFixed(2)}',
                                  const TextStyle(color: Colors.white),
                                );
                              }).toList();
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 50,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  '$currencySymbol${value.toInt()}',
                                  style: const TextStyle(fontSize: 10),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 5,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index >= 0 && index < dailyData.length) {
                                  final date =
                                      dailyData[index]['date'] as DateTime;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      DateFormat('M/d').format(date),
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  );
                                }
                                return const Text('');
                              },
                            ),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: _getLineMaxY(dailyData) / 4,
                        ),
                        minX: 0,
                        maxX: (dailyData.length - 1).toDouble(),
                        minY: 0,
                        maxY: _getLineMaxY(dailyData),
                        lineBarsData: [
                          LineChartBarData(
                            spots: _buildLineSpots(dailyData, isIncome: true),
                            isCurved: true,
                            color: Colors.green,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Colors.green.withValues(alpha: 0.1),
                            ),
                          ),
                          LineChartBarData(
                            spots: _buildLineSpots(dailyData, isIncome: false),
                            isCurved: true,
                            color: Colors.red,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Colors.red.withValues(alpha: 0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildBarLegend('Income', Colors.green),
                      const SizedBox(width: 24),
                      _buildBarLegend('Expenses', Colors.red),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  double _getLineMaxY(List<Map<String, dynamic>> data) {
    double max = 0;
    for (final d in data) {
      if ((d['income'] as double) > max) max = d['income'] as double;
      if ((d['expense'] as double) > max) max = d['expense'] as double;
    }
    return max > 0 ? max * 1.2 : 100;
  }

  List<FlSpot> _buildLineSpots(
    List<Map<String, dynamic>> data, {
    required bool isIncome,
  }) {
    return List.generate(data.length, (index) {
      final value = isIncome
          ? data[index]['income'] as double
          : data[index]['expense'] as double;
      return FlSpot(index.toDouble(), value);
    });
  }

  // ==================== EMPTY STATE ====================

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.insert_chart_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Add some transactions to see charts',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== HELPER METHODS ====================

  Future<List<Transaction>> _getFilteredTransactions(
    TransactionProvider transactionProvider,
    ChartProvider chartProvider,
  ) async {
    if (!chartProvider.hasActiveFilters) {
      return transactionProvider.transactions;
    }

    final ed = chartProvider.endDate;
    DateTime? endWithTime;
    if (ed != null) {
      endWithTime = DateTime(ed.year, ed.month, ed.day, 23, 59, 59);
    }

    return await transactionProvider.getFilteredTransactions(
      startDate: chartProvider.startDate,
      endDate: endWithTime,
      categoryId: chartProvider.categoryId,
      accountId: chartProvider.accountId,
      paymentTypeId: chartProvider.paymentTypeId,
      eventId: chartProvider.eventId,
      placeId: chartProvider.placeId,
      isExpense: chartProvider.isExpense,
    );
  }

  List<Map<String, dynamic>> _calculateMonthlyTotals(
    List<Transaction> transactions,
  ) {
    final Map<String, Map<String, double>> monthlyMap = {};

    for (final t in transactions) {
      final key = '${t.date.year}-${t.date.month}';
      monthlyMap.putIfAbsent(key, () => {'income': 0, 'expense': 0});
      if (t.isExpense) {
        monthlyMap[key]!['expense'] =
            (monthlyMap[key]!['expense'] ?? 0) + t.amount;
      } else {
        monthlyMap[key]!['income'] =
            (monthlyMap[key]!['income'] ?? 0) + t.amount;
      }
    }

    final result = <Map<String, dynamic>>[];
    final sortedKeys = monthlyMap.keys.toList()..sort();
    final keysToShow = sortedKeys.length > 6
        ? sortedKeys.sublist(sortedKeys.length - 6)
        : sortedKeys;

    for (final key in keysToShow) {
      final parts = key.split('-');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      result.add({
        'month': DateTime(year, month, 1),
        'income': monthlyMap[key]!['income'] ?? 0.0,
        'expense': monthlyMap[key]!['expense'] ?? 0.0,
      });
    }

    return result;
  }

  List<Map<String, dynamic>> _calculateDailyTrends(
    List<Transaction> transactions,
  ) {
    final now = DateTime.now();
    final result = <Map<String, dynamic>>[];

    for (int i = 29; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day - i);
      final nextDate = date.add(const Duration(days: 1));

      double income = 0;
      double expense = 0;

      for (final t in transactions) {
        if (t.date.isAfter(date) && t.date.isBefore(nextDate)) {
          if (t.isExpense) {
            expense += t.amount;
          } else {
            income += t.amount;
          }
        }
      }

      result.add({'date': date, 'income': income, 'expense': expense});
    }

    return result;
  }
}


