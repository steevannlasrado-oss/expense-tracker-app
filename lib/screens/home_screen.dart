import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/account_provider.dart';
import '../providers/category_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/place_provider.dart';
import '../providers/recurring_transaction_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import 'transaction_form_screen.dart';
import 'accounts_screen.dart';
import 'categories_screen.dart';
import 'charts_screen.dart';
import 'settings_screen.dart';
import 'transaction_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardTab(),
    const AccountsScreen(),
    const CategoriesScreen(),
    const ChartsScreen(),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final accountProvider = Provider.of<AccountProvider>(
      context,
      listen: false,
    );
    final categoryProvider = Provider.of<CategoryProvider>(
      context,
      listen: false,
    );
    final paymentTypeProvider = Provider.of<PaymentTypeProvider>(
      context,
      listen: false,
    );
    final transactionProvider = Provider.of<TransactionProvider>(
      context,
      listen: false,
    );
    final rtProvider = Provider.of<RecurringTransactionProvider>(
      context,
      listen: false,
    );
    final placeProvider = Provider.of<PlaceProvider>(context, listen: false);

    // Load each provider independently with error handling
    final futures = <Future<void>>[];
    futures.add(
      accountProvider.loadAccounts().catchError((e) {
        debugPrint('Failed to load accounts: $e');
      }),
    );
    futures.add(
      categoryProvider.loadCategories().catchError((e) {
        debugPrint('Failed to load categories: $e');
      }),
    );
    futures.add(
      paymentTypeProvider.loadPaymentTypes().catchError((e) {
        debugPrint('Failed to load payment types: $e');
      }),
    );
    futures.add(
      transactionProvider.loadTransactions().catchError((e) {
        debugPrint('Failed to load transactions: $e');
      }),
    );
    futures.add(
      rtProvider.loadRecurringTransactions().catchError((e) {
        debugPrint('Failed to load recurring transactions: $e');
      }),
    );
    futures.add(
      placeProvider.loadPlaces().catchError((e) {
        debugPrint('Failed to load places: $e');
      }),
    );
    await Future.wait(futures);

    // Generate any due recurring transactions
    // Note: Initial balance is NOT auto-modified by transactions.
    // Actual balance is computed dynamically: initialBalance + income - expense
    final generated = await rtProvider.generateDueTransactions(
      addTransaction: (t) => transactionProvider.addTransaction(t),
    );
    if (generated > 0 && mounted) {
      // Refresh data after generation
      await transactionProvider.loadTransactions();
      await accountProvider.loadAccounts();
    }
    if (generated > 0 && context.mounted) {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Generated $generated recurring transaction${generated > 1 ? 's' : ''}',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet),
            label: 'Accounts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: 'Categories',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Charts'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TransactionFormScreen(),
                  ),
                );
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              final transactionProvider = Provider.of<TransactionProvider>(
                context,
                listen: false,
              );
              transactionProvider.loadTransactions();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final transactionProvider = Provider.of<TransactionProvider>(
            context,
            listen: false,
          );
          final accountProvider = Provider.of<AccountProvider>(
            context,
            listen: false,
          );
          await Future.wait([
            transactionProvider.loadTransactions(),
            accountProvider.loadAccounts(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(context),
              const SizedBox(height: 24),
              _buildRecentTransactions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context) {
    return Consumer2<TransactionProvider, AccountProvider>(
      builder: (context, transactionProvider, accountProvider, child) {
        // Calculate all aggregate values
        final totalActualBalanceFuture = _calculateTotalActualBalance(
          accountProvider,
        );
        final totalIncomeFuture = accountProvider.getTotalIncomeAllAccounts();
        final totalExpensesFuture = accountProvider
            .getTotalExpensesAllAccounts();
        final totalInitial = accountProvider.totalBalance;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Prominent Total Balance Card (full width)
            FutureBuilder<List<double>>(
              future: Future.wait([
                totalActualBalanceFuture,
                totalIncomeFuture,
                totalExpensesFuture,
              ]),
              builder: (context, snapshot) {
                final data = snapshot.data;
                final totalBalance = data?[0] ?? 0.0;
                final totalIncome = data?[1] ?? 0.0;
                final totalExpenses = data?[2] ?? 0.0;
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting;

                return Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.account_balance,
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Total Balance',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimaryContainer,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Main balance display
                        if (isLoading)
                          const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Text(
                            NumberFormat.currency(
                              symbol: Provider.of<CurrencyProvider>(
                                context,
                                listen: false,
                              ).symbol,
                            ).format(totalBalance),
                            style: Theme.of(context).textTheme.headlineLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: totalBalance >= 0
                                      ? Colors.green
                                      : Colors.red,
                                ),
                          ),

                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 12),

                        // Breakdown rows
                        _buildBreakdownRow(
                          context,
                          'Total Initial Balance',
                          totalInitial,
                          Colors.grey.shade700,
                        ),
                        const SizedBox(height: 6),
                        _buildBreakdownRow(
                          context,
                          'Total Income',
                          totalIncome,
                          Colors.green,
                          prefix: '+',
                        ),
                        const SizedBox(height: 6),
                        _buildBreakdownRow(
                          context,
                          'Total Expense',
                          totalExpenses,
                          Colors.red,
                          prefix: '-',
                        ),

                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),

                        // Formula line
                        Text(
                          'Total Balance = Initial + Income - Expense',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                    .withValues(alpha: 0.6),
                                fontStyle: FontStyle.italic,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Period summary cards
            Text(
              'Overview',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Today',
                    amount: transactionProvider.getTodayExpenses(),
                    icon: Icons.today,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'This Week',
                    amount: transactionProvider.getThisWeekExpenses(),
                    icon: Icons.date_range,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'This Month',
                    amount: transactionProvider.getThisMonthExpenses(),
                    icon: Icons.calendar_month,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'Transactions',
                    amount: Future.value(
                      transactionProvider.transactions.length.toDouble(),
                    ),
                    icon: Icons.receipt_long,
                    color: Colors.purple,
                    isCount: true,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Calculate total actual balance across all accounts
  /// Formula: Sum of (initialBalance + income - expenses) for each account
  Future<double> _calculateTotalActualBalance(
    AccountProvider accountProvider,
  ) async {
    double total = 0;
    for (final account in accountProvider.accounts) {
      total += await accountProvider.calculateActualBalanceAsync(account.id);
    }
    return total;
  }

  Widget _buildRecentTransactions(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, transactionProvider, child) {
        final recentTransactions = transactionProvider.transactions
            .take(5)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Transactions',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TransactionListScreen(),
                      ),
                    );
                  },
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (recentTransactions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 64,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No transactions yet',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your first transaction to get started',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...recentTransactions.map(
                (transaction) => _TransactionCard(transaction: transaction),
              ),
          ],
        );
      },
    );
  }

  /// Build a single row for the balance breakdown
  Widget _buildBreakdownRow(
    BuildContext context,
    String label,
    double amount,
    Color color, {
    String prefix = '',
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
          ),
        ),
        Text(
          '$prefix${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(amount)}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final Future<double> amount;
  final IconData icon;
  final Color color;
  final bool isCount;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    this.isCount = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<double>(
              future: amount,
              builder: (context, snapshot) {
                final value = snapshot.data ?? 0.0;
                final displayValue = isCount
                    ? value.toInt().toString()
                    : NumberFormat.currency(
                        symbol: Provider.of<CurrencyProvider>(
                          context,
                          listen: false,
                        ).symbol,
                      ).format(value);
                return Text(
                  displayValue,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Transaction transaction;

  const _TransactionCard({required this.transaction});

  bool _isFutureTransaction() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return transaction.date.isAfter(today);
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.isExpense;
    final amount = transaction.amount;
    final isFuture = _isFutureTransaction();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isFuture ? Colors.blue.withValues(alpha: 0.05) : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isExpense
              ? Colors.red.withValues(alpha: 0.1)
              : Colors.green.withValues(alpha: 0.1),
          child: Icon(
            isFuture
                ? Icons.schedule
                : isExpense
                ? Icons.arrow_downward
                : Icons.arrow_upward,
            color: isFuture
                ? Colors.blue
                : isExpense
                ? Colors.red
                : Colors.green,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                transaction.title,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            if (isFuture)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                ),
                child: const Text(
                  'Future',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${DateFormat('MMM dd, yyyy').format(transaction.date)}${isFuture ? ' \u2022 Scheduled' : ''}',
        ),
        trailing: Text(
          '${isExpense ? '-' : '+'}${Provider.of<CurrencyProvider>(context, listen: false).symbol}${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isFuture
                ? Colors.blue
                : isExpense
                ? Colors.red
                : Colors.green,
          ),
        ),
      ),
    );
  }
}
