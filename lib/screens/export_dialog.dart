import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/payment_type.dart';
import '../models/event.dart';
import '../models/place.dart';
import '../providers/transaction_provider.dart';
import '../providers/account_provider.dart';
import '../providers/category_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/event_provider.dart';
import '../providers/place_provider.dart';
import '../services/export_service.dart';

/// Dialog for exporting transactions to CSV or PDF
class ExportDialog extends StatefulWidget {
  const ExportDialog({super.key});

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  String _format = 'CSV';
  DateTime? _startDate;
  DateTime? _endDate;
  String? _accountId;
  String? _eventId;
  String? _placeId;
  bool _isExporting = false;
  String? _error;

  final ExportService _exportService = ExportService();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.8,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Export Data',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(),
              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildFormatSection(),
                    const SizedBox(height: 24),
                    _buildDateRangeSection(),
                    const SizedBox(height: 24),
                    _buildAccountSection(),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      _buildErrorSection(),
                    ],
                  ],
                ),
              ),
              // Export button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isExporting ? null : _export,
                    icon: _isExporting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download),
                    label: Text(_isExporting ? 'Exporting...' : 'Export'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFormatSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Format',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FormatChip(
                label: 'CSV',
                icon: Icons.table_chart,
                isSelected: _format == 'CSV',
                onTap: () => setState(() => _format = 'CSV'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FormatChip(
                label: 'PDF',
                icon: Icons.picture_as_pdf,
                isSelected: _format == 'PDF',
                onTap: () => setState(() => _format = 'PDF'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDateRangeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Date Range',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (_startDate != null || _endDate != null)
              TextButton(
                onPressed: () {
                  setState(() {
                    _startDate = null;
                    _endDate = null;
                  });
                },
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _pickStartDate(),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Start Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _startDate != null
                        ? DateFormat('MMM dd, yyyy').format(_startDate!)
                        : 'All time',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () => _pickEndDate(),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'End Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _endDate != null
                        ? DateFormat('MMM dd, yyyy').format(_endDate!)
                        : 'All time',
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAccountSection() {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        final accounts = accountProvider.accounts;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account Filter',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _accountId,
              decoration: const InputDecoration(
                labelText: 'Select Account',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.account_balance_wallet),
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('All Accounts'),
                ),
                ...accounts.map((account) {
                  return DropdownMenuItem<String>(
                    value: account.id,
                    child: Text(account.name),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() => _accountId = value);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildErrorSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() => _startDate = date);
    }
  }

  Future<void> _pickEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() => _endDate = date);
    }
  }

  Future<void> _export() async {
    setState(() {
      _isExporting = true;
      _error = null;
    });

    try {
      // Get data from providers
      final transactionProvider = Provider.of<TransactionProvider>(
        context,
        listen: false,
      );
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
      final eventProvider = Provider.of<EventProvider>(
        context,
        listen: false,
      );
      final placeProvider = Provider.of<PlaceProvider>(
        context,
        listen: false,
      );

      // Get filtered transactions
      final transactions = await transactionProvider.getFilteredTransactions(
        startDate: _startDate,
        endDate: _endDate,
        accountId: _accountId,
        eventId: _eventId,
        placeId: _placeId,
        limit: 10000, // Large limit for export
      );

      if (transactions.isEmpty) {
        setState(() {
          _error = 'No transactions found for the selected filters.';
          _isExporting = false;
        });
        return;
      }

      // Build lookup maps
      final categories = <String, Category>{};
      for (final c in categoryProvider.categories) {
        categories[c.id] = c;
      }
      final accounts = <String, Account>{};
      for (final a in accountProvider.accounts) {
        accounts[a.id] = a;
      }
      final paymentTypes = <String, PaymentType>{};
      for (final p in paymentTypeProvider.paymentTypes) {
        paymentTypes[p.id] = p;
      }
      final events = <String, Event>{};
      for (final e in eventProvider.events) {
        events[e.id] = e;
      }
      final places = <String, Place>{};
      for (final p in placeProvider.places) {
        places[p.id] = p;
      }

      // Export
      final File? file;
      if (_format == 'CSV') {
        file = await _exportService.exportToCSV(
          transactions: transactions,
          categories: categories,
          accounts: accounts,
          paymentTypes: paymentTypes,
          events: events,
          places: places,
          accountFilter: _accountId,
          startDate: _startDate,
          endDate: _endDate,
        );
      } else {
        file = await _exportService.exportToPDF(
          transactions: transactions,
          categories: categories,
          accounts: accounts,
          paymentTypes: paymentTypes,
          events: events,
          places: places,
          accountFilter: _accountId,
          startDate: _startDate,
          endDate: _endDate,
        );
      }

      if (file != null && mounted) {
        Navigator.pop(context);
        _showSuccessSnackbar(file);
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isExporting = false;
      });
    }
  }

  void _showSuccessSnackbar(File file) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Exported to ${file.path.split('/').last}'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Share',
          textColor: Colors.white,
          onPressed: () {
            Share.shareXFiles([XFile(file.path)]);
          },
        ),
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FormatChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
