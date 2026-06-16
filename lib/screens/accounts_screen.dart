import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/account.dart';
import '../providers/account_provider.dart';
import '../providers/currency_provider.dart';
import 'entity_transactions_screen.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddAccountDialog(context),
          ),
        ],
      ),
      body: Consumer<AccountProvider>(
        builder: (context, accountProvider, child) {
          if (accountProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (accountProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64,
                      color: Theme.of(context).colorScheme.error),
                  const SizedBox(height: 16),
                  Text('Error: ${accountProvider.error}',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => accountProvider.loadAccounts(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final accounts = accountProvider.accounts;

          if (accounts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_wallet_outlined, size: 64,
                      color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 16),
                  Text('No accounts yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline)),
                  const SizedBox(height: 8),
                  Text('Add your first account to get started',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _showAddAccountDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Account'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              _buildTotalBalanceCard(context, accountProvider),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: accounts.length,
                  itemBuilder: (context, index) {
                    final account = accounts[index];
                    return _AccountCard(
                      account: account,
                      onEdit: () => _showEditAccountDialog(context, account),
                      onDelete: () => _showDeleteConfirmation(context, account),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTotalBalanceCard(
      BuildContext context, AccountProvider accountProvider) {
    return FutureBuilder<double>(
      future: _calculateTotalActualBalance(accountProvider),
      builder: (context, snapshot) {
        final totalActualBalance = snapshot.data ?? 0.0;
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        return Container(
          margin: const EdgeInsets.all(16),
          child: Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('Total Balance',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer)),
                  const SizedBox(height: 8),
                  if (isLoading)
                    const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    Text(
                      NumberFormat.currency(
                              symbol: Provider.of<CurrencyProvider>(context,
                                      listen: false)
                                  .symbol)
                          .format(totalActualBalance),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: totalActualBalance >= 0
                                ? Colors.green
                                : Colors.red,
                          ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'Initial: ${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(accountProvider.totalBalance)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onPrimaryContainer
                            .withValues(alpha: 0.7)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<double> _calculateTotalActualBalance(
      AccountProvider accountProvider) async {
    double total = 0;
    for (final account in accountProvider.accounts) {
      total += await accountProvider.calculateActualBalanceAsync(account.id);
    }
    return total;
  }

  void _showAddAccountDialog(BuildContext context) {
    _showAccountDialog(context, null);
  }

  void _showEditAccountDialog(BuildContext context, Account account) {
    _showAccountDialog(context, account);
  }

  void _showAccountDialog(BuildContext context, Account? account) {
    final nameController = TextEditingController(text: account?.name ?? '');
    final descriptionController =
        TextEditingController(text: account?.description ?? '');
    final balanceController =
        TextEditingController(text: account?.initialBalance.toString() ?? '0.0');

    double actualBalance = 0;
    int transactionCount = 0;
    bool balanceLoaded = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final accountProvider = Provider.of<AccountProvider>(dialogContext, listen: false);

          if (account != null && !balanceLoaded) {
            balanceLoaded = true;
            accountProvider.calculateActualBalanceAsync(account.id).then((val) {
              if (dialogContext.mounted) setDialogState(() { actualBalance = val; });
            });
            accountProvider.getTransactionCountAsync(account.id).then((val) {
              if (dialogContext.mounted) setDialogState(() { transactionCount = val; });
            });
          }

          final newInitialBalance = double.tryParse(balanceController.text) ?? 0.0;
          final transactionImpact = (account != null) ? (actualBalance - account.initialBalance) : 0.0;
          final updatedBalance = newInitialBalance + transactionImpact;

          return AlertDialog(
            title: Text(account == null ? 'Add Account' : 'Edit Account'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Account Name',
                      hintText: 'e.g., Cash, Bank Account',
                      prefixIcon: Icon(Icons.account_balance_wallet),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Note (Optional)',
                      hintText: 'Brief description',
                      prefixIcon: Icon(Icons.note),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Consumer<CurrencyProvider>(
                    builder: (context, currencyProvider, child) {
                      return TextField(
                        controller: balanceController,
                        decoration: InputDecoration(
                          labelText: 'Initial Balance',
                          prefixText: '${currencyProvider.symbol} ',
                          errorText: balanceController.text.isNotEmpty &&
                                  double.tryParse(balanceController.text) == null
                              ? 'Please enter a valid number'
                              : null,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setDialogState(() {}),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  if (account != null) ...[
                    const Divider(),
                    const SizedBox(height: 8),
                    Text('Balance Breakdown',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _buildBalanceRow(context, 'Initial Balance',
                        account.initialBalance, Colors.grey.shade700),
                    _buildBalanceRow(
                        context,
                        'Actual Balance (from $transactionCount transactions)',
                        actualBalance,
                        actualBalance >= 0 ? Colors.green : Colors.red),
                    const SizedBox(height: 8),
                    const Divider(),
                    const SizedBox(height: 8),
                    _buildBalanceRow(context, 'Updated Balance (preview)',
                        updatedBalance,
                        updatedBalance >= 0 ? Colors.blue : Colors.red,
                        isBold: true),
                    if (updatedBalance != actualBalance)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Difference: ${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(updatedBalance - actualBalance)}',
                          style: TextStyle(
                              fontSize: 12,
                              color: updatedBalance > actualBalance
                                  ? Colors.green
                                  : Colors.red),
                        ),
                      ),
                  ],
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
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(content: Text('Please enter an account name')));
                    return;
                  }
                  final balance = double.tryParse(balanceController.text);
                  if (balance == null) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid balance')));
                    return;
                  }
                  if (account != null && balance != account.initialBalance) {
                    final confirmed = await showDialog<bool>(
                      context: dialogContext,
                      builder: (confirmContext) => AlertDialog(
                        title: const Text('Confirm Balance Change'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('You are changing the initial balance from '
                                '${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(account.initialBalance)} '
                                'to ${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(balance)}.'),
                            const SizedBox(height: 8),
                            Text('Updated account balance will be: '
                                '${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(updatedBalance)}'),
                          ],
                        ),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(confirmContext, false),
                              child: const Text('Cancel')),
                          ElevatedButton(
                              onPressed: () => Navigator.pop(confirmContext, true),
                              child: const Text('Confirm')),
                        ],
                      ),
                    );
                    if (confirmed != true) return;
                  }
                  final newAccount = Account(
                    id: account?.id,
                    name: name,
                    description: descriptionController.text.trim().isEmpty
                        ? null
                        : descriptionController.text.trim(),
                    initialBalance: balance,
                    createdAt: account?.createdAt,
                  );
                  final success = account == null
                      ? await accountProvider.addAccount(newAccount)
                      : await accountProvider.updateAccount(newAccount);
                  if (!context.mounted) return;
                  if (success) {
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Account ${account == null ? 'added' : 'updated'} successfully'),
                        backgroundColor: Colors.green));
                  } else {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
                        content: Text('Failed to ${account == null ? 'add' : 'update'} account: ${accountProvider.error}'),
                        backgroundColor: Colors.red));
                  }
                },
                child: Text(account == null ? 'Add' : 'Update'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBalanceRow(BuildContext context, String label, double amount,
      Color color, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            NumberFormat.currency(
                    symbol:
                        Provider.of<CurrencyProvider>(context, listen: false).symbol)
                .format(amount),
            style: TextStyle(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: color),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Account account) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Account'),
        content: Text('Are you sure you want to delete "${account.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final accountProvider =
                  Provider.of<AccountProvider>(dialogContext, listen: false);
              final success = await accountProvider.deleteAccount(account.id);
              if (!context.mounted) return;
              if (success) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Account deleted successfully'),
                    backgroundColor: Colors.green));
              } else {
                ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
                    content: Text('Failed to delete account: ${accountProvider.error}'),
                    backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Account account;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AccountCard({
    required this.account,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        return FutureBuilder<double>(
          future: accountProvider.calculateActualBalanceAsync(account.id),
          builder: (context, snapshot) {
            final actualBalance = snapshot.data ?? account.initialBalance;
            final isLoading = snapshot.connectionState == ConnectionState.waiting;

            return FutureBuilder<int>(
              future: accountProvider.getTransactionCountAsync(account.id),
              builder: (context, countSnapshot) {
                final txCount = countSnapshot.data ?? 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.1),
                              child: Icon(_getAccountIcon(account.icon),
                                  color: Theme.of(context).colorScheme.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(account.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 16)),
                                  if (account.description != null)
                                    Text(account.description!,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .outline)),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              itemBuilder: (context) => [
                                const PopupMenuItem<String>(
                                  value: 'view_transactions',
                                  child: Row(
                                    children: [
                                      Icon(Icons.receipt_long),
                                      SizedBox(width: 8),
                                      Text('View Transactions'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit),
                                      SizedBox(width: 8),
                                      Text('Edit'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text('Delete',
                                          style: TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                              onSelected: (value) {
                                if (value == 'view_transactions') {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          EntityTransactionsScreen(
                                        filterType: 'account',
                                        filterId: account.id,
                                        filterName: account.name,
                                      ),
                                    ),
                                  );
                                } else if (value == 'edit') {
                                  onEdit();
                                } else if (value == 'delete') {
                                  onDelete();
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        _buildBalanceRow(context, 'Initial Balance',
                            account.initialBalance, Colors.grey.shade700),
                        const SizedBox(height: 4),
                        if (isLoading)
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Actual Balance',
                                  style: TextStyle(fontSize: 12)),
                              SizedBox(
                                  width: 12,
                                  height: 12,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2)),
                            ],
                          )
                        else
                          _buildBalanceRow(
                              context,
                              'Actual Balance ($txCount transactions)',
                              actualBalance,
                              actualBalance >= 0 ? Colors.green : Colors.red,
                              isBold: true),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBalanceRow(BuildContext context, String label, double amount,
      Color color, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(
          NumberFormat.currency(
                  symbol:
                      Provider.of<CurrencyProvider>(context, listen: false).symbol)
              .format(amount),
          style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: color),
        ),
      ],
    );
  }

  IconData _getAccountIcon(String iconName) {
    switch (iconName) {
      case 'account_balance_wallet':
        return Icons.account_balance_wallet;
      case 'account_balance':
        return Icons.account_balance;
      case 'credit_card':
        return Icons.credit_card;
      case 'savings':
        return Icons.savings;
      default:
        return Icons.account_balance_wallet;
    }
  }
}