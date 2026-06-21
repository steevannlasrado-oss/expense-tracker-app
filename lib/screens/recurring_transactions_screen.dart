import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/recurring_transaction.dart';
import '../providers/recurring_transaction_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/currency_provider.dart';

/// Screen for managing recurring transactions
class RecurringTransactionsScreen extends StatefulWidget {
  const RecurringTransactionsScreen({super.key});

  @override
  State<RecurringTransactionsScreen> createState() =>
      _RecurringTransactionsScreenState();
}

class _RecurringTransactionsScreenState
    extends State<RecurringTransactionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final rtProvider = Provider.of<RecurringTransactionProvider>(
      context,
      listen: false,
    );
    final categoryProvider = Provider.of<CategoryProvider>(
      context,
      listen: false,
    );
    await Future.wait([
      rtProvider.loadRecurringTransactions(),
      categoryProvider.loadCategories(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recurring Transactions'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: Consumer2<RecurringTransactionProvider, CategoryProvider>(
        builder: (context, rtProvider, categoryProvider, child) {
          if (rtProvider.isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading recurring transactions...'),
                ],
              ),
            );
          }

          if (rtProvider.error != null) {
            return _buildErrorState(context, rtProvider);
          }

          final items = rtProvider.recurringTransactions;

          if (items.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final rt = items[index];
              final category = categoryProvider.allCategories
                  .where((c) => c.id == rt.categoryId)
                  .firstOrNull;
              return _RecurringCard(
                rt: rt,
                categoryName: category?.name ?? 'Unknown',
                categoryColor: _parseColor(category?.color ?? '#9E9E9E'),
                onToggle: () => rtProvider.toggleActive(rt.id),
                onEdit: () => _showEditDialog(context, rt),
                onDelete: () => _showDeleteConfirmation(context, rt),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildErrorState(
    BuildContext context,
    RecurringTransactionProvider provider,
  ) {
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.repeat,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No recurring transactions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to create a recurring transaction',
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

  void _showAddDialog(BuildContext context) {
    _showRecurringDialog(context, null);
  }

  void _showEditDialog(BuildContext context, RecurringTransaction rt) {
    _showRecurringDialog(context, rt);
  }

  void _showRecurringDialog(
    BuildContext context,
    RecurringTransaction? existing,
  ) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(
      text: existing?.amount.toStringAsFixed(0) ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    RecurrenceType recurrenceType =
        existing?.recurrenceType ?? RecurrenceType.monthly;
    int interval = existing?.interval ?? 1;
    bool isExpense = existing?.isExpense ?? true;
    String? categoryId = existing?.categoryId;
    String? accountId = existing?.accountId;
    String? paymentTypeId = existing?.paymentTypeId;
    DateTime startDate = existing?.startDate ?? DateTime.now();
    DateTime? endDate = existing?.endDate;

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

    // Set defaults if not set
    categoryId ??= categoryProvider.categories
        .where((c) => c.isExpense == isExpense)
        .firstOrNull
        ?.id;
    accountId ??= accountProvider.accounts.firstOrNull?.id;
    paymentTypeId ??= paymentTypeProvider.paymentTypes.firstOrNull?.id;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing != null ? 'Edit Recurring' : 'Add Recurring'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    hintText: 'e.g., Rent, Salary',
                  ),
                ),
                const SizedBox(height: 12),
                // Amount
                Consumer<CurrencyProvider>(
                  builder: (context, currencyProvider, child) {
                    return TextField(
                      controller: amountCtrl,
                      decoration: InputDecoration(
                        labelText: 'Amount *',
                        prefixText: '${currencyProvider.symbol} ',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                // Expense/Income toggle
                Row(
                  children: [
                    const Text('Type: '),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('Expense')),
                        ButtonSegment(value: false, label: Text('Income')),
                      ],
                      selected: {isExpense},
                      onSelectionChanged: (v) {
                        setDialogState(() {
                          isExpense = v.first;
                          categoryId = categoryProvider.categories
                              .where((c) => c.isExpense == isExpense)
                              .firstOrNull
                              ?.id;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Category
                DropdownButtonFormField<String>(
                  initialValue: categoryId,
                  decoration: const InputDecoration(labelText: 'Category *'),
                  items: categoryProvider.categories
                      .where((c) => c.isExpense == isExpense)
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => categoryId = v),
                ),
                const SizedBox(height: 12),
                // Account
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: const InputDecoration(labelText: 'Account *'),
                  items: accountProvider.accounts
                      .map(
                        (a) =>
                            DropdownMenuItem(value: a.id, child: Text(a.name)),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => accountId = v),
                ),
                const SizedBox(height: 12),
                // Payment type
                DropdownButtonFormField<String>(
                  initialValue: paymentTypeId,
                  decoration: const InputDecoration(
                    labelText: 'Payment Type *',
                  ),
                  items: paymentTypeProvider.paymentTypes
                      .map(
                        (p) =>
                            DropdownMenuItem(value: p.id, child: Text(p.name)),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => paymentTypeId = v),
                ),
                const SizedBox(height: 12),
                // Recurrence type
                Row(
                  children: [
                    const Text('Repeat: '),
                    DropdownButton<RecurrenceType>(
                      value: recurrenceType,
                      items: RecurrenceType.values
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r.name.toUpperCase()),
                            ),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setDialogState(() => recurrenceType = v!),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 60,
                      child: TextField(
                        decoration: const InputDecoration(labelText: 'Every'),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(
                          text: interval.toString(),
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) {
                          interval = int.tryParse(v) ?? 1;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Start date
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start Date'),
                  subtitle: Text(DateFormat('MMM dd, yyyy').format(startDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setDialogState(() => startDate = picked);
                    }
                  },
                ),
                // End date (optional)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('End Date (optional)'),
                  subtitle: Text(
                    endDate != null
                        ? DateFormat('MMM dd, yyyy').format(endDate!)
                        : 'No end date',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (endDate != null)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => setDialogState(() => endDate = null),
                        ),
                      const Icon(Icons.calendar_today),
                    ],
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: endDate ?? DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setDialogState(() => endDate = picked);
                    }
                  },
                ),
                const SizedBox(height: 12),
                // Notes
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                // Validate
                if (titleCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Title is required')),
                  );
                  return;
                }
                final amount = double.tryParse(amountCtrl.text.trim());
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Amount must be greater than 0'),
                    ),
                  );
                  return;
                }
                if (categoryId == null ||
                    accountId == null ||
                    paymentTypeId == null) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please select all required fields'),
                    ),
                  );
                  return;
                }
                if (interval < 1) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Interval must be at least 1'),
                    ),
                  );
                  return;
                }

                final rt = RecurringTransaction(
                  id: existing?.id,
                  title: titleCtrl.text.trim(),
                  amount: amount,
                  categoryId: categoryId!,
                  accountId: accountId!,
                  paymentTypeId: paymentTypeId!,
                  notes: notesCtrl.text.trim().isNotEmpty
                      ? notesCtrl.text.trim()
                      : null,
                  isExpense: isExpense,
                  recurrenceType: recurrenceType,
                  interval: interval,
                  startDate: startDate,
                  endDate: endDate,
                  lastGeneratedDate: existing?.lastGeneratedDate,
                  isActive: existing?.isActive ?? true,
                  createdAt: existing?.createdAt,
                );

                final provider = Provider.of<RecurringTransactionProvider>(
                  dialogContext,
                  listen: false,
                );
                final success = existing != null
                    ? await provider.updateRecurringTransaction(rt)
                    : await provider.addRecurringTransaction(rt);

                if (!context.mounted) return;

                if (success) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Recurring transaction ${existing != null ? "updated" : "created"} successfully',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(provider.error ?? 'Failed to save'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text(existing != null ? 'Update' : 'Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, RecurringTransaction rt) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Recurring Transaction'),
        content: Text(
          'Delete "${rt.title}"? This will not remove past transactions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = Provider.of<RecurringTransactionProvider>(
                dialogContext,
                listen: false,
              );
              final success = await provider.deleteRecurringTransaction(rt.id);
              if (!context.mounted) return;
              if (success) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Failed to delete'),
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

class _RecurringCard extends StatelessWidget {
  final RecurringTransaction rt;
  final String categoryName;
  final Color categoryColor;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecurringCard({
    required this.rt,
    required this.categoryName,
    required this.categoryColor,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = rt.isExpense;
    final amountColor = isExpense ? Colors.red : Colors.green;
    final nextDue = rt.nextDueDate;
    final isOverdue = rt.isDue && rt.isActive;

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rt.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        categoryName,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Consumer<CurrencyProvider>(
                      builder: (context, currencyProvider, child) {
                        return Text(
                          '${isExpense ? "-" : "+"}${currencyProvider.symbol}${rt.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: amountColor,
                            fontSize: 16,
                          ),
                        );
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: rt.isActive
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        rt.isActive ? 'ACTIVE' : 'PAUSED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: rt.isActive ? Colors.green : Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.repeat, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Every ${rt.interval > 1 ? "${rt.interval} " : ""}${rt.recurrenceType.name}',
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const Spacer(),
                Icon(
                  Icons.event,
                  size: 16,
                  color: isOverdue ? Colors.orange : Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  'Next: ${DateFormat('MMM dd').format(nextDue)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isOverdue ? Colors.orange : Colors.grey[600],
                    fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
            if (isOverdue)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '⚠ Overdue — will generate on next app open',
                  style: TextStyle(fontSize: 12, color: Colors.orange[700]),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onToggle,
                  icon: Icon(
                    rt.isActive ? Icons.pause : Icons.play_arrow,
                    size: 18,
                  ),
                  label: Text(rt.isActive ? 'Pause' : 'Resume'),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
