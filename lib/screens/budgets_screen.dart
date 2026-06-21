import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../providers/budget_provider.dart';
import '../providers/category_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/currency_provider.dart';

/// Screen for managing monthly budgets per category
class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  @override
  void initState() {
    super.initState();
    debugPrint('[BudgetsScreen] initState — loading data');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    debugPrint('[BudgetsScreen] _loadData called');
    try {
      final budgetProvider = Provider.of<BudgetProvider>(
        context,
        listen: false,
      );
      final categoryProvider = Provider.of<CategoryProvider>(
        context,
        listen: false,
      );
      final transactionProvider = Provider.of<TransactionProvider>(
        context,
        listen: false,
      );
      await Future.wait([
        budgetProvider.loadBudgets(),
        categoryProvider.loadCategories(),
        transactionProvider.loadTransactions(),
      ]);
      debugPrint(
        '[BudgetsScreen] _loadData complete — budgets: ${budgetProvider.budgets.length}, categories: ${categoryProvider.categories.length}',
      );
    } catch (e) {
      debugPrint('[BudgetsScreen] _loadData ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load data: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadData,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Budgets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              debugPrint('[BudgetsScreen] Refresh tapped');
              _loadData();
            },
          ),
        ],
      ),
      body: Consumer3<BudgetProvider, CategoryProvider, TransactionProvider>(
        builder:
            (
              context,
              budgetProvider,
              categoryProvider,
              transactionProvider,
              child,
            ) {
              debugPrint(
                '[BudgetsScreen] build — isLoading: ${budgetProvider.isLoading}, error: ${budgetProvider.error}, budgets: ${budgetProvider.budgets.length}',
              );

              if (budgetProvider.isLoading) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Loading budgets...'),
                    ],
                  ),
                );
              }

              if (budgetProvider.error != null) {
                return _buildErrorState(context, budgetProvider);
              }

              final expenseCategories = categoryProvider.categories
                  .where((c) => c.isExpense)
                  .toList();

              if (expenseCategories.isEmpty) {
                return _buildEmptyState(
                  'No expense categories found',
                  'Add expense categories first, then set budgets',
                );
              }

              // Check if any budgets exist
              final hasAnyBudgets = expenseCategories.any(
                (c) =>
                    budgetProvider.getBudgetForCategory(c.id, DateTime.now()) !=
                    null,
              );

              if (!hasAnyBudgets) {
                return _buildEmptyState(
                  'No budgets set for this month',
                  'Tap + to add a budget for a category',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: expenseCategories.length,
                itemBuilder: (context, index) {
                  final category = expenseCategories[index];
                  final budget = budgetProvider.getBudgetForCategory(
                    category.id,
                    DateTime.now(),
                  );
                  final spending = _getSpendingForCategory(
                    transactionProvider,
                    category.id,
                  );
                  final progress = budgetProvider.getBudgetProgress(
                    category.id,
                    spending,
                  );

                  return _BudgetCard(
                    category: category,
                    budget: budget,
                    spending: spending,
                    progress: progress,
                    isNearLimit: budgetProvider.isNearLimit(
                      category.id,
                      spending,
                    ),
                    isOverLimit: budgetProvider.isOverLimit(
                      category.id,
                      spending,
                    ),
                    onEdit: () => _showBudgetDialog(context, category, budget),
                    onDelete: budget != null
                        ? () => _showDeleteConfirmation(context, budget)
                        : null,
                  );
                },
              );
            },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          debugPrint('[BudgetsScreen] FAB pressed');
          _showAddBudgetDialog(context);
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  double _getSpendingForCategory(
    TransactionProvider provider,
    String categoryId,
  ) {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);

    double total = 0;
    for (final t in provider.transactions) {
      if (t.isExpense &&
          t.categoryId == categoryId &&
          t.date.isAfter(startOfMonth) &&
          t.date.isBefore(endOfMonth)) {
        total += t.amount;
      }
    }
    return total;
  }

  Widget _buildErrorState(BuildContext context, BudgetProvider provider) {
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
              provider.error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                debugPrint('[BudgetsScreen] Retry after error');
                provider.clearError();
                _loadData();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showBudgetDialog(
    BuildContext context,
    Category category,
    Budget? existingBudget,
  ) {
    debugPrint(
      '[BudgetsScreen] _showBudgetDialog — category: ${category.name}, existing: ${existingBudget != null}',
    );
    final controller = TextEditingController(
      text: existingBudget?.amount.toStringAsFixed(0) ?? '',
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${existingBudget != null ? "Edit" : "Set"} Budget'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(category.name, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Monthly Budget *',
                prefixText: '\$ ',
                hintText: 'e.g., 500',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Please enter a budget amount')),
                );
                return;
              }

              final amount = double.tryParse(text);
              if (amount == null || amount <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Budget must be greater than 0'),
                  ),
                );
                return;
              }

              debugPrint(
                '[BudgetsScreen] Saving budget — category: ${category.id}, amount: $amount',
              );

              final provider = Provider.of<BudgetProvider>(
                dialogContext,
                listen: false,
              );
              final success = await provider.setBudget(
                categoryId: category.id,
                amount: amount,
              );

              debugPrint('[BudgetsScreen] Save result: $success');

              if (!context.mounted) return;

              if (success) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Budget for ${category.name} ${existingBudget != null ? "updated" : "set"} successfully',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Failed to save budget'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text(existingBudget != null ? 'Update' : 'Set'),
          ),
        ],
      ),
    );
  }

  void _showAddBudgetDialog(BuildContext context) {
    debugPrint('[BudgetsScreen] _showAddBudgetDialog called');
    try {
      final categories = Provider.of<CategoryProvider>(
        context,
        listen: false,
      ).categories.where((c) => c.isExpense).toList();
      final budgets = Provider.of<BudgetProvider>(
        context,
        listen: false,
      ).budgets;

      // Filter out categories that already have a budget
      final budgetedCategoryIds = budgets.map((b) => b.categoryId).toSet();
      final availableCategories = categories
          .where((c) => !budgetedCategoryIds.contains(c.id))
          .toList();

      debugPrint(
        '[BudgetsScreen] Available categories for budget: ${availableCategories.length}',
      );

      if (availableCategories.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All expense categories already have budgets'),
          ),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Add Budget'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: availableCategories.length,
              itemBuilder: (context, index) {
                final category = availableCategories[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _parseColor(
                      category.color,
                    ).withValues(alpha: 0.2),
                    child: Icon(
                      Icons.category,
                      color: _parseColor(category.color),
                    ),
                  ),
                  title: Text(category.name),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    _showBudgetDialog(context, category, null);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('[BudgetsScreen] _showAddBudgetDialog ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error opening budget dialog: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(BuildContext context, Budget budget) {
    final category = Provider.of<CategoryProvider>(
      context,
      listen: false,
    ).categories.where((c) => c.id == budget.categoryId).firstOrNull;
    final categoryName = category?.name ?? 'Unknown';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Budget'),
        content: Text('Delete budget for "$categoryName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              debugPrint('[BudgetsScreen] Deleting budget: ${budget.id}');
              final provider = Provider.of<BudgetProvider>(
                dialogContext,
                listen: false,
              );
              final success = await provider.deleteBudget(
                budget.id,
                budget.month,
              );

              if (!context.mounted) return;

              if (success) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Budget deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Failed to delete budget'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Color _parseColor(String colorStr) {
    try {
      return Color(int.parse(colorStr.substring(1), radix: 16) + 0xFF000000);
    } catch (_) {
      return Colors.grey;
    }
  }
}

class _BudgetCard extends StatelessWidget {
  final Category category;
  final Budget? budget;
  final double spending;
  final double progress;
  final bool isNearLimit;
  final bool isOverLimit;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const _BudgetCard({
    required this.category,
    required this.budget,
    required this.spending,
    required this.progress,
    required this.isNearLimit,
    required this.isOverLimit,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final categoryColor = _parseColor(category.color);
    final progressColor = isOverLimit
        ? Colors.red
        : isNearLimit
        ? Colors.orange
        : Colors.green;
    final currencySymbol = Provider.of<CurrencyProvider>(
      context,
      listen: false,
    ).symbol;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: categoryColor.withValues(alpha: 0.2),
                  child: Icon(Icons.category, color: categoryColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: onEdit,
                ),
                if (onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                    onPressed: onDelete,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (budget != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$currencySymbol${spending.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: isOverLimit ? Colors.red : null,
                      fontWeight: isOverLimit ? FontWeight.bold : null,
                    ),
                  ),
                  Text(
                    '$currencySymbol${budget!.amount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}% used',
                    style: TextStyle(
                      fontSize: 12,
                      color: progressColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (isOverLimit)
                    const Text(
                      '⚠ Over budget!',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else if (isNearLimit)
                    const Text(
                      '⚡ Near limit',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange,
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else
                    Text(
                      '$currencySymbol${(budget!.amount - spending).toStringAsFixed(2)} left',
                      style: const TextStyle(fontSize: 12, color: Colors.green),
                    ),
                ],
              ),
            ] else ...[
              Text(
                '$currencySymbol${spending.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'No budget set',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _parseColor(String colorStr) {
    try {
      return Color(int.parse(colorStr.substring(1), radix: 16) + 0xFF000000);
    } catch (_) {
      return Colors.grey;
    }
  }
}
