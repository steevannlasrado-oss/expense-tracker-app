import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../models/transaction.dart';
import '../models/attachment.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/place_provider.dart';
import '../providers/event_provider.dart';
import '../providers/currency_provider.dart';
import '../database/attachment_database.dart';
import 'transaction_form_screen.dart';

/// Screen for viewing a transaction with its attachments.
/// Loads attachments from DB by transaction ID and displays thumbnails.
class TransactionViewScreen extends StatefulWidget {
  final String transactionId;

  const TransactionViewScreen({super.key, required this.transactionId});

  @override
  State<TransactionViewScreen> createState() => _TransactionViewScreenState();
}

class _TransactionViewScreenState extends State<TransactionViewScreen> {
  List<Attachment> _attachments = [];
  bool _isLoadingAttachments = false;
  String? _attachmentError;

  @override
  void initState() {
    super.initState();
    _loadAttachments();
  }

  /// Load attachments for this transaction from the database.
  /// Shows error state with retry option on failure.
  Future<void> _loadAttachments() async {
    setState(() {
      _isLoadingAttachments = true;
      _attachmentError = null;
    });
    try {
      final attachmentDb = AttachmentDatabase();
      final attachments = await attachmentDb.getAttachmentsByTransaction(
        widget.transactionId,
      );
      if (mounted) {
        setState(() {
          _attachments = attachments;
          _isLoadingAttachments = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _attachmentError = 'Failed to load attachments.';
          _isLoadingAttachments = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer6<
      TransactionProvider,
      CategoryProvider,
      AccountProvider,
      PaymentTypeProvider,
      PlaceProvider,
      EventProvider
    >(
      builder:
          (
            context,
            transactionProvider,
            categoryProvider,
            accountProvider,
            paymentTypeProvider,
            placeProvider,
            eventProvider,
            child,
          ) {
            final transaction = transactionProvider.getTransactionById(
              widget.transactionId,
            );

            if (transaction == null) {
              return Scaffold(
                appBar: AppBar(title: const Text('Transaction Not Found')),
                body: const Center(
                  child: Text('This transaction has been deleted.'),
                ),
              );
            }

            final category = categoryProvider.allCategories
                .where((c) => c.id == transaction.categoryId)
                .firstOrNull;
            final account = accountProvider.accounts
                .where((a) => a.id == transaction.accountId)
                .firstOrNull;
            final paymentType = paymentTypeProvider.paymentTypes
                .where((p) => p.id == transaction.paymentTypeId)
                .firstOrNull;
            final place = transaction.placeId != null
                ? placeProvider.places
                      .where((p) => p.id == transaction.placeId)
                      .firstOrNull
                : null;
            final event = transaction.eventId != null
                ? eventProvider.events
                      .where((e) => e.id == transaction.eventId)
                      .firstOrNull
                : null;

            final isExpense = transaction.isExpense;
            final currencyProvider = Provider.of<CurrencyProvider>(
              context,
              listen: false,
            );
            final symbol = currencyProvider.symbol;

            return Scaffold(
              appBar: AppBar(
                title: Text(transaction.title),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _editTransaction(transaction),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _confirmDelete(transaction),
                  ),
                ],
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Amount card
                    Card(
                      color: isExpense
                          ? Colors.red.withValues(alpha: 0.1)
                          : Colors.green.withValues(alpha: 0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Row(
                          children: [
                            Icon(
                              isExpense
                                  ? Icons.arrow_downward
                                  : Icons.arrow_upward,
                              size: 40,
                              color: isExpense ? Colors.red : Colors.green,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transaction.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '${isExpense ? "-" : "+"}$symbol${transaction.amount.toStringAsFixed(2)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: isExpense
                                              ? Colors.red
                                              : Colors.green,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Details card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Details',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            _buildDetailRow(
                              context,
                              Icons.calendar_today,
                              'Date',
                              DateFormat(
                                'MMM dd, yyyy - hh:mm a',
                              ).format(transaction.date),
                            ),
                            if (category != null)
                              _buildDetailRow(
                                context,
                                Icons.category,
                                'Category',
                                category.name,
                              ),
                            if (account != null)
                              _buildDetailRow(
                                context,
                                Icons.account_balance_wallet,
                                'Account',
                                account.name,
                              ),
                            if (paymentType != null)
                              _buildDetailRow(
                                context,
                                Icons.payment,
                                'Payment Method',
                                paymentType.name,
                              ),
                            if (place != null)
                              _buildDetailRow(
                                context,
                                Icons.location_on,
                                'Place',
                                place.name,
                              ),
                            if (event != null)
                              _buildDetailRow(
                                context,
                                Icons.event,
                                'Event',
                                event.name,
                              ),
                            if (transaction.notes != null &&
                                transaction.notes!.isNotEmpty)
                              _buildDetailRow(
                                context,
                                Icons.note,
                                'Notes',
                                transaction.notes!,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Attachments card
                    _buildAttachmentsCard(context),
                  ],
                ),
              ),
            );
          },
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the attachments card with loading, error, empty, and grid states.
  Widget _buildAttachmentsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Attachments (${_attachments.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_isLoadingAttachments)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Error state with retry
            if (_attachmentError != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _attachmentError!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _loadAttachments,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (_attachments.isEmpty && !_isLoadingAttachments)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.attach_file,
                      size: 48,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No attachments',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _attachments.length,
                itemBuilder: (context, index) {
                  final attachment = _attachments[index];
                  final file = File(attachment.filePath);
                  final fileExists = file.existsSync();

                  return GestureDetector(
                    onTap: fileExists
                        ? () => _showFullImage(context, file)
                        : null,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.grey[300],
                      ),
                      child: fileExists
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                file,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.broken_image, size: 32),
                                    SizedBox(height: 4),
                                    Text(
                                      'Attachment not found',
                                      style: TextStyle(fontSize: 10),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image_not_supported, size: 32),
                                SizedBox(height: 4),
                                Text(
                                  'Attachment not found',
                                  style: TextStyle(fontSize: 10),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showFullImage(BuildContext context, File file) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _FullScreenImage(imageFile: file),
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
    // Reload attachments after edit
    _loadAttachments();
  }

  Future<void> _confirmDelete(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text(
          'Are you sure you want to delete "${transaction.title}"? This will also delete all attachments.',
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
      final transactionProvider = Provider.of<TransactionProvider>(
        context,
        listen: false,
      );
      final success = await transactionProvider.deleteTransaction(
        transaction.id,
      );
      if (success && mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaction deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete: ${transactionProvider.error}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

/// Full screen image viewer with interactive zoom/pan
class _FullScreenImage extends StatelessWidget {
  final File imageFile;

  const _FullScreenImage({required this.imageFile});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(child: InteractiveViewer(child: Image.file(imageFile))),
    );
  }
}
