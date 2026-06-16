import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/payment_type.dart';
import '../providers/payment_type_provider.dart';
import 'entity_transactions_screen.dart';

class PaymentTypesScreen extends StatelessWidget {
  const PaymentTypesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Types'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddDialog(context),
          ),
        ],
      ),
      body: Consumer<PaymentTypeProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return _buildErrorState(context, provider);
          }

          final paymentTypes = provider.paymentTypes;

          if (paymentTypes.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: paymentTypes.length,
            itemBuilder: (context, index) {
              final pt = paymentTypes[index];
              return _PaymentTypeCard(
                paymentType: pt,
                onEdit: () => _showEditDialog(context, pt),
                onDelete: () => _showDeleteConfirmation(context, pt),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, PaymentTypeProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64,
                color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text('Error', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(provider.error!, textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => provider.loadPaymentTypes(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.payment_outlined, size: 64,
                color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text('No payment types yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline)),
            const SizedBox(height: 8),
            Text('Add your first payment type to get started',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showAddDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Payment Type'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    _showPaymentTypeDialog(context, null);
  }

  void _showEditDialog(BuildContext context, PaymentType paymentType) {
    _showPaymentTypeDialog(context, paymentType);
  }

  void _showPaymentTypeDialog(BuildContext context, PaymentType? paymentType) {
    final nameController = TextEditingController(text: paymentType?.name ?? '');
    final descController = TextEditingController(text: paymentType?.description ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(paymentType == null ? 'Add Payment Type' : 'Edit Payment Type'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Name *',
                  hintText: 'e.g., Cash, Card, UPI',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Brief description',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Please enter a name')));
                return;
              }
              final newPt = PaymentType(
                id: paymentType?.id,
                name: name,
                description: descController.text.trim().isEmpty
                    ? null
                    : descController.text.trim(),
                createdAt: paymentType?.createdAt,
              );
              final provider =
                  Provider.of<PaymentTypeProvider>(dialogContext, listen: false);
              final success = paymentType == null
                  ? await provider.addPaymentType(newPt)
                  : await provider.updatePaymentType(newPt);
              if (!context.mounted) return;
              if (success) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Payment type ${paymentType == null ? 'added' : 'updated'} successfully'),
                    backgroundColor: Colors.green));
              } else {
                ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
                    content: Text('Failed to ${paymentType == null ? 'add' : 'update'} payment type'),
                    backgroundColor: Colors.red));
              }
            },
            child: Text(paymentType == null ? 'Add' : 'Update'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, PaymentType paymentType) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Payment Type'),
        content: Text('Are you sure you want to delete "${paymentType.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final provider =
                  Provider.of<PaymentTypeProvider>(dialogContext, listen: false);
              final success = await provider.deletePaymentTypeSafely(paymentType.id);
              if (!context.mounted) return;
              if (success) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Payment type deleted successfully'),
                    backgroundColor: Colors.green));
              } else {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(provider.error ?? 'Failed to delete payment type'),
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

class _PaymentTypeCard extends StatelessWidget {
  final PaymentType paymentType;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PaymentTypeCard({
    required this.paymentType,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(_getIcon(paymentType.icon),
              color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(paymentType.name,
            style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: paymentType.description != null
            ? Text(paymentType.description!)
            : null,
        trailing: PopupMenuButton<String>(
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
                children: [Icon(Icons.edit), SizedBox(width: 8), Text('Edit')],
              ),
            ),
            const PopupMenuItem<String>(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
          onSelected: (value) {
            if (value == 'view_transactions') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EntityTransactionsScreen(
                    filterType: 'paymentType',
                    filterId: paymentType.id,
                    filterName: paymentType.name,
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
      ),
    );
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'credit_card':
        return Icons.credit_card;
      case 'account_balance_wallet':
        return Icons.account_balance_wallet;
      case 'phone_android':
        return Icons.phone_android;
      case 'account_balance':
        return Icons.account_balance;
      default:
        return Icons.payment;
    }
  }
}