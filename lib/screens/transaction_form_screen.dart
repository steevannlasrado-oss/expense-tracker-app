// ignore_for_file: use_build_context_synchronously, prefer_const_constructors, unnecessary_to_list_in_spreads, prefer_interpolation_to_compose_strings, curly_braces_in_flow_control_structures
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../models/transaction.dart';
import '../models/model.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/place_provider.dart';
import '../providers/event_provider.dart';
import '../providers/model_provider.dart';
import '../services/transfer_service.dart';
import '../widgets/calculator_dialog.dart';
import '../widgets/model_selection_dialog.dart';
import '../models/attachment.dart';
import '../database/attachment_database.dart';
import '../database/transaction_database.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'image_preview_screen.dart';
import 'pdf_viewer_screen.dart';

enum TransactionType { expense, income, transfer }

class TransactionFormScreen extends StatefulWidget {
  final Transaction? existingTransaction;
  const TransactionFormScreen({super.key, this.existingTransaction});
  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TransactionType _transactionType = TransactionType.expense;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedPaymentTypeId;
  String? _selectedPlaceId;
  String? _selectedEventId;
  String? _fromAccountId;
  String? _toAccountId;
  String? _debitTransactionId;
  String? _creditTransactionId;
  final List<File> _attachments = [];
  final List<Attachment> _existingAttachments = [];
  final ImagePicker _imagePicker = ImagePicker();
  bool _isLoading = false;
  String? _sameAccountError;
  bool get _isEditMode => widget.existingTransaction != null;
  bool get _isTransfer => _transactionType == TransactionType.transfer;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      _populateFieldsFromExisting();
      _loadExistingAttachments();
    } else {
      _selectedDate = DateTime.now();
    }
    _initializeDefaults();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EventProvider>(context, listen: false).loadEvents();
      Provider.of<ModelProvider>(context, listen: false).loadModels();
    });
  }

  void _populateFieldsFromExisting() {
    final t = widget.existingTransaction!;
    _titleController.text = t.title;
    _amountController.text = t.amount.toString();
    _notesController.text = t.notes ?? '';
    _selectedDate = t.date;
    _selectedEventId = t.eventId;
    if (t.isTransfer) {
      _transactionType = TransactionType.transfer;
      _fromAccountId = t.accountId;
      _debitTransactionId = t.id;
      _loadTransferPair(t);
    } else if (t.isExpense) {
      _transactionType = TransactionType.expense;
      _selectedAccountId = t.accountId;
    } else {
      _transactionType = TransactionType.income;
      _selectedAccountId = t.accountId;
    }
    _selectedCategoryId = t.categoryId;
    _selectedPaymentTypeId = t.paymentTypeId;
    _selectedPlaceId = t.placeId;
  }

  void _loadTransferPair(Transaction debitTx) async {
    try {
      final transactionDb = TransactionDatabase();
      final allTransactions = await transactionDb.getAllTransactions();
      final creditTx = allTransactions.firstWhere(
        (tx) =>
            tx.id != debitTx.id &&
            tx.isTransfer &&
            tx.title == debitTx.title &&
            tx.amount == debitTx.amount &&
            tx.date.difference(debitTx.date).inMinutes.abs() < 1,
      );
      if (mounted) {
        setState(() {
          _toAccountId = creditTx.accountId;
          _creditTransactionId = creditTx.id;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Warning: Could not find matching transfer pair. '
              'The linked transaction may have been deleted.',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _initializeDefaults() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final categoryProvider =
          Provider.of<CategoryProvider>(context, listen: false);
      final accountProvider =
          Provider.of<AccountProvider>(context, listen: false);
      final paymentTypeProvider =
          Provider.of<PaymentTypeProvider>(context, listen: false);
      if (!_isEditMode) {
        if (_transactionType == TransactionType.transfer) {
          _selectedCategoryId = categoryProvider.transferCategory?.id;
        } else {
          final categories =
              _transactionType == TransactionType.expense
                  ? categoryProvider.expenseCategories
                  : categoryProvider.incomeCategories;
          if (categories.isNotEmpty) {
            _selectedCategoryId = categories.first.id;
          }
        }
        if (accountProvider.accounts.isNotEmpty) {
          _selectedAccountId = accountProvider.accounts.first.id;
          if (_transactionType == TransactionType.transfer) {
            _fromAccountId = accountProvider.accounts.first.id;
            _toAccountId = accountProvider.accounts.length > 1
                ? accountProvider.accounts[1].id
                : null;
          }
        }
        if (paymentTypeProvider.paymentTypes.isNotEmpty) {
          _selectedPaymentTypeId = paymentTypeProvider.paymentTypes.first.id;
        }
      }
      _validateSelections(
          categoryProvider, accountProvider, paymentTypeProvider);
    });
  }

  void _validateSelections(
    CategoryProvider categoryProvider,
    AccountProvider accountProvider,
    PaymentTypeProvider paymentTypeProvider,
  ) {
    if (_isEditMode) return;
    if (_isTransfer) {
      if (_fromAccountId != null &&
          !accountProvider.accounts.any((a) => a.id == _fromAccountId)) {
        _fromAccountId = accountProvider.accounts.isNotEmpty
            ? accountProvider.accounts.first.id
            : null;
      }
      if (_toAccountId != null &&
          !accountProvider.accounts.any((a) => a.id == _toAccountId)) {
        _toAccountId = null;
      }
      _checkSameAccount();
    } else {
      if (_selectedAccountId != null &&
          !accountProvider.accounts.any((a) => a.id == _selectedAccountId)) {
        _selectedAccountId = accountProvider.accounts.isNotEmpty
            ? accountProvider.accounts.first.id
            : null;
      }
    }
    final categories = _transactionType == TransactionType.expense
        ? categoryProvider.expenseCategories
        : categoryProvider.incomeCategories;
    if (_selectedCategoryId != null &&
        !categories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = categories.isNotEmpty ? categories.first.id : null;
    }
    if (_selectedPaymentTypeId != null &&
        !paymentTypeProvider.paymentTypes
            .any((pt) => pt.id == _selectedPaymentTypeId)) {
      _selectedPaymentTypeId = paymentTypeProvider.paymentTypes.isNotEmpty
          ? paymentTypeProvider.paymentTypes.first.id
          : null;
    }
  }

  void _checkSameAccount() {
    if (_fromAccountId != null &&
        _toAccountId != null &&
        _fromAccountId == _toAccountId) {
      _sameAccountError = 'Source and destination accounts must be different';
    } else {
      _sameAccountError = null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<File> _getAllImageFiles() {
    final List<File> allFiles = [];
    for (final att in _existingAttachments) {
      if (att.type == 'image') {
        final file = File(att.filePath);
        if (file.existsSync()) allFiles.add(file);
      }
    }
    for (final file in _attachments) {
      if (Attachment.getTypeFromExtension(file.path) == 'image') {
        allFiles.add(file);
      }
    }
    return allFiles;
  }

  void _openImagePreview(List<File> images, int initialIndex) {
    if (images.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (context) => ImagePreviewScreen(
        images: images,
        initialIndex: initialIndex.clamp(0, images.length - 1),
      ),
    ));
  }

  void _openPdfViewer(String filePath, String? fileName) {
    Navigator.push(context, MaterialPageRoute(
      builder: (context) => PdfViewerScreen(
        filePath: filePath,
        fileName: fileName,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Transaction' : 'Add Transaction'),
        actions: [
          if (_isEditMode)
            IconButton(
                icon: const Icon(Icons.delete), onPressed: _confirmDelete),
          TextButton(
            onPressed: _isLoading ? null : _saveTransaction,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTransactionTypeToggle(),
              const SizedBox(height: 24),
              _buildTitleField(),
              const SizedBox(height: 16),
              _buildAmountField(),
              const SizedBox(height: 16),
              if (_isTransfer) ...[
                _buildFromAccountDropdown(),
                const SizedBox(height: 16),
                _buildToAccountDropdown(),
                if (_sameAccountError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, left: 12),
                    child: Text(
                      _sameAccountError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                _buildTransferPreview(),
                const SizedBox(height: 16),
              ] else ...[
                _buildAccountDropdown(),
                const SizedBox(height: 16),
              ],
              if (!_isTransfer) ...[
                _buildCategoryDropdown(),
                const SizedBox(height: 16),
              ],
              _buildPaymentTypeDropdown(),
              const SizedBox(height: 16),
              _buildPlaceDropdown(),
              const SizedBox(height: 16),
              _buildEventDropdown(),
              const SizedBox(height: 16),
              _buildDateField(),
              const SizedBox(height: 16),
              _buildNotesField(),
              const SizedBox(height: 16),
              _buildAttachmentSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTypeToggle() {
    final bool disableNonTransfer = _isEditMode && _isTransfer;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Transaction Type',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _TypeButton(
                  label: 'Expense',
                  isSelected: _transactionType == TransactionType.expense,
                  color: Colors.red,
                  icon: Icons.arrow_downward,
                  disabled: disableNonTransfer,
                  onTap: disableNonTransfer
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Not allowed. Transfer cannot be changed to Income or Expense.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        }
                      : () {
                          setState(() {
                            _transactionType = TransactionType.expense;
                            _selectedCategoryId = null;
                            _initializeDefaults();
                          });
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TypeButton(
                  label: 'Income',
                  isSelected: _transactionType == TransactionType.income,
                  color: Colors.green,
                  icon: Icons.arrow_upward,
                  disabled: disableNonTransfer,
                  onTap: disableNonTransfer
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Not allowed. Transfer cannot be changed to Income or Expense.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        }
                      : () {
                          setState(() {
                            _transactionType = TransactionType.income;
                            _selectedCategoryId = null;
                            _initializeDefaults();
                          });
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TypeButton(
                  label: 'Transfer',
                  isSelected: _transactionType == TransactionType.transfer,
                  color: Colors.blue,
                  icon: Icons.swap_horiz,
                  onTap: () {
                    setState(() {
                      _transactionType = TransactionType.transfer;
                      _selectedCategoryId = null;
                      _initializeDefaults();
                    });
                  },
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      decoration: InputDecoration(
        labelText: _isTransfer ? 'Transfer Title' : 'Title',
        hintText: _isTransfer ? 'e.g., Bank Transfer' : 'Enter transaction title',
        prefixIcon: Icon(_isTransfer ? Icons.swap_horiz : Icons.title),
        suffixIcon: IconButton(
          icon: const Icon(Icons.article),
          tooltip: 'Select Model',
          onPressed: _showModelSelectionDialog,
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter a title';
        }
        return null;
      },
    );
  }

  void _showModelSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          ModelSelectionDialog(onModelSelected: _applyModel),
    );
  }

  void _applyModel(TransactionModel model) {
    setState(() {
      _titleController.text = model.name;
      if (model.defaultAmount != null) {
        _amountController.text = model.defaultAmount.toString();
      }
      if (model.accountId != null) _selectedAccountId = model.accountId;
      if (model.categoryId != null) _selectedCategoryId = model.categoryId;
      if (model.paymentTypeId != null) {
        _selectedPaymentTypeId = model.paymentTypeId;
      }
      if (model.placeId != null) _selectedPlaceId = model.placeId;
      if (model.notes != null && model.notes!.isNotEmpty) {
        _notesController.text = model.notes!;
      }
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Model applied: ${model.name}'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ));
    }
  }

  Widget _buildAmountField() {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        final symbol = currencyProvider.symbol;
        return TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
            labelText: 'Amount',
            hintText: 'Enter amount',
            prefixIcon: Icon(_isTransfer
                ? Icons.swap_horiz
                : _transactionType == TransactionType.expense
                    ? Icons.remove
                    : Icons.add),
            prefixText: '$symbol ',
            suffixIcon: IconButton(
              icon: const Icon(Icons.calculate),
              tooltip: 'Calculator',
              onPressed: () => _openCalculator(context),
            ),
            errorText: _amountController.text.isNotEmpty &&
                    double.tryParse(_amountController.text) == null
                ? 'Please enter a valid number'
                : null,
          ),
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter an amount';
            }
            final amount = double.tryParse(value);
            if (amount == null || amount <= 0) {
              return 'Please enter a valid amount greater than 0';
            }
            return null;
          },
        );
      },
    );
  }

  Widget _buildFromAccountDropdown() {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        if (accountProvider.accounts.isEmpty) {
          return _buildEmptyAccountsPlaceholder('No accounts available');
        }
        return DropdownButtonFormField<String>(
          initialValue: _fromAccountId,
          decoration: const InputDecoration(
            labelText: 'From Account',
            prefixIcon: Icon(Icons.account_balance_wallet),
            errorText: null,
          ),
          items: accountProvider.accounts
              .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
              .toList(),
          onChanged: (v) {
            setState(() {
              _fromAccountId = v;
              _checkSameAccount();
            });
          },
          validator: (v) => v == null ? 'Please select source account' : null,
        );
      },
    );
  }

  Widget _buildToAccountDropdown() {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        if (accountProvider.accounts.isEmpty) {
          return _buildEmptyAccountsPlaceholder('No accounts available');
        }
        return DropdownButtonFormField<String>(
          initialValue: _toAccountId,
          decoration: const InputDecoration(
            labelText: 'To Account',
            prefixIcon: Icon(Icons.account_balance),
            errorText: null,
          ),
          items: accountProvider.accounts
              .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
              .toList(),
          onChanged: (v) {
            setState(() {
              _toAccountId = v;
              _checkSameAccount();
            });
          },
          validator: (v) =>
              v == null ? 'Please select destination account' : null,
        );
      },
    );
  }

  Widget _buildEmptyAccountsPlaceholder(String message) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Account',
        prefixIcon: Icon(Icons.account_balance_wallet),
        border: OutlineInputBorder(),
      ),
      child: Text(message,
          style: TextStyle(color: Theme.of(context).colorScheme.outline)),
    );
  }

  Widget _buildTransferPreview() {
    return Consumer<AccountProvider>(
      builder: (context, ap, child) {
        final from = _fromAccountId != null
            ? ap.accounts.where((a) => a.id == _fromAccountId).firstOrNull
            : null;
        final to = _toAccountId != null
            ? ap.accounts.where((a) => a.id == _toAccountId).firstOrNull
            : null;
        final amount = double.tryParse(_amountController.text) ?? 0;
        if (from == null && to == null) return const SizedBox.shrink();
        return Card(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transfer Preview',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: Text(from?.name ?? 'Select source',
                        style: TextStyle(
                          color: from != null
                              ? Colors.red
                              : Theme.of(context).colorScheme.outline,
                          fontWeight: FontWeight.w500,
                        )),
                  ),
                  Text(
                    amount > 0
                        ? '-${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(amount)}'
                        : '-',
                    style: const TextStyle(
                        color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                ]),
                const SizedBox(height: 4),
                const Icon(Icons.arrow_downward, size: 20, color: Colors.grey),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Text(to?.name ?? 'Select destination',
                        style: TextStyle(
                          color: to != null
                              ? Colors.green
                              : Theme.of(context).colorScheme.outline,
                          fontWeight: FontWeight.w500,
                        )),
                  ),
                  Text(
                    amount > 0
                        ? '+${NumberFormat.currency(symbol: Provider.of<CurrencyProvider>(context, listen: false).symbol).format(amount)}'
                        : '+',
                    style: const TextStyle(
                        color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                ]),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccountDropdown() {
    return Consumer<AccountProvider>(
      builder: (context, ap, child) {
        final exists = _selectedAccountId != null &&
            ap.accounts.any((a) => a.id == _selectedAccountId);
        return DropdownButtonFormField<String>(
          initialValue: exists ? _selectedAccountId : null,
          decoration: const InputDecoration(
            labelText: 'Account',
            prefixIcon: Icon(Icons.account_balance_wallet),
          ),
          items: ap.accounts
              .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
              .toList(),
          onChanged: (v) => setState(() => _selectedAccountId = v),
          validator: (v) => v == null ? 'Please select an account' : null,
        );
      },
    );
  }

  Widget _buildCategoryDropdown() {
    if (_isTransfer) return const SizedBox.shrink();
    return Consumer<CategoryProvider>(
      builder: (context, cp, child) {
        final cats = _transactionType == TransactionType.expense
            ? cp.expenseCategories
            : cp.incomeCategories;
        final exists = _selectedCategoryId != null &&
            cats.any((c) => c.id == _selectedCategoryId);
        return DropdownButtonFormField<String>(
          initialValue: exists ? _selectedCategoryId : null,
          decoration: const InputDecoration(
            labelText: 'Category',
            prefixIcon: Icon(Icons.category),
          ),
          items: cats
              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
              .toList(),
          onChanged: (v) => setState(() => _selectedCategoryId = v),
          validator: (v) => v == null ? 'Please select a category' : null,
        );
      },
    );
  }

  Widget _buildPaymentTypeDropdown() {
    return Consumer<PaymentTypeProvider>(
      builder: (context, ptp, child) {
        final exists = _selectedPaymentTypeId != null &&
            ptp.paymentTypes.any((pt) => pt.id == _selectedPaymentTypeId);
        return DropdownButtonFormField<String>(
          initialValue: exists ? _selectedPaymentTypeId : null,
          decoration: const InputDecoration(
            labelText: 'Payment Method',
            prefixIcon: Icon(Icons.payment),
          ),
          items: ptp.paymentTypes
              .map((pt) => DropdownMenuItem(value: pt.id, child: Text(pt.name)))
              .toList(),
          onChanged: (v) => setState(() => _selectedPaymentTypeId = v),
          validator: (v) =>
              v == null ? 'Please select a payment method' : null,
        );
      },
    );
  }

  Widget _buildPlaceDropdown() {
    return Consumer<PlaceProvider>(
      builder: (context, pp, child) {
        final exists = _selectedPlaceId != null &&
            pp.places.any((pl) => pl.id == _selectedPlaceId);
        return DropdownButtonFormField<String>(
          initialValue: exists ? _selectedPlaceId : null,
          decoration: const InputDecoration(
            labelText: 'Place (Optional)',
            prefixIcon: Icon(Icons.location_on),
          ),
          items: [
            const DropdownMenuItem<String>(value: null, child: Text('None')),
            ...pp.places.map((pl) => DropdownMenuItem(
                value: pl.id,
                child: Text(pl.name, overflow: TextOverflow.ellipsis))),
          ],
          onChanged: (v) => setState(() => _selectedPlaceId = v),
        );
      },
    );
  }

  Widget _buildEventDropdown() {
    return Consumer<EventProvider>(
      builder: (context, ep, child) {
        final items = <DropdownMenuItem<String>>[
          const DropdownMenuItem<String>(
            value: null,
            child: Row(children: [
              Icon(Icons.event_busy, size: 20),
              SizedBox(width: 8),
              Text('No Event'),
            ]),
          ),
        ];
        for (final event in ep.events) {
          items.add(DropdownMenuItem<String>(
            value: event.id,
            child: Row(children: [
              const Icon(Icons.event, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(event.name, overflow: TextOverflow.ellipsis),
                    Text(
                      event.dateRangeString,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                  ],
                ),
              ),
            ]),
          ));
        }
        return DropdownButtonFormField<String>(
          initialValue: _selectedEventId,
          decoration: const InputDecoration(
            labelText: 'Event (Optional)',
            prefixIcon: Icon(Icons.event_note),
            helperText: 'Link this transaction to an event',
          ),
          items: items,
          onChanged: (v) => setState(() => _selectedEventId = v),
        );
      },
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: _selectDate,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date & Time',
          prefixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
            DateFormat('MMM dd, yyyy - hh:mm a').format(_selectedDate)),
      ),
    );
  }

  Widget _buildNotesField() {
    return TextFormField(
      controller: _notesController,
      decoration: const InputDecoration(
        labelText: 'Notes (Optional)',
        hintText: 'Add any additional notes',
        prefixIcon: Icon(Icons.note),
      ),
      maxLines: 3,
    );
  }

  Widget _buildAttachmentSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attachments (Optional)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            if (_attachments.isEmpty && _existingAttachments.isEmpty)
              Center(
                child: Column(children: [
                  Icon(Icons.attach_file,
                      size: 48,
                      color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 8),
                  Text('No attachments',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          )),
                ]),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._existingAttachments.asMap().entries.map((entry) {
                    final index = entry.key;
                    final attachment = entry.value;
                    final isImage = attachment.type == 'image';
                    final file = File(attachment.filePath);
                    final fileExists = file.existsSync();
                    return Stack(children: [
                      GestureDetector(
                        onTap: () {
                          if (isImage && fileExists) {
                            final allImages = _getAllImageFiles();
                            final imgIndex = allImages.indexOf(file);
                            _openImagePreview(
                                allImages, imgIndex >= 0 ? imgIndex : 0);
                          } else if (!isImage) {
                            _openPdfViewer(
                                attachment.filePath, attachment.fileName);
                          }
                        },
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.grey[300],
                          ),
                          child: isImage
                              ? (fileExists
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.file(file,
                                          fit: BoxFit.cover,
                                          width: 80,
                                          height: 80,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(Icons.broken_image,
                                                  size: 40)),
                                    )
                                  : const Icon(Icons.image_not_supported,
                                      size: 40))
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.picture_as_pdf,
                                        size: 36, color: Colors.red[700]),
                                    const SizedBox(height: 4),
                                    Text('PDF',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.red[700])),
                                  ],
                                ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                              color: Colors.blue, shape: BoxShape.circle),
                          child: const Icon(Icons.check,
                              size: 12, color: Colors.white),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () async {
                            await _deleteAttachment(attachment);
                            setState(() {
                              _existingAttachments.removeAt(index);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                                color: Colors.red, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ]);
                  }),
                  ..._attachments.asMap().entries.map((entry) {
                    final index = entry.key;
                    final file = entry.value;
                    final isImage =
                        Attachment.getTypeFromExtension(file.path) == 'image';
                    return Stack(children: [
                      GestureDetector(
                        onTap: () {
                          if (isImage) {
                            final allImages = _getAllImageFiles();
                            final imgIndex =
                                _existingAttachments.length + index;
                            _openImagePreview(
                                allImages, imgIndex >= 0 ? imgIndex : 0);
                          } else {
                            _openPdfViewer(file.path, p.basename(file.path));
                          }
                        },
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.grey[300],
                          ),
                          child: isImage
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(file,
                                      fit: BoxFit.cover,
                                      width: 80,
                                      height: 80,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.broken_image,
                                              size: 40)),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.picture_as_pdf,
                                        size: 36, color: Colors.red[700]),
                                    const SizedBox(height: 4),
                                    Text('PDF',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.red[700])),
                                  ],
                                ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _attachments.removeAt(index);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                                color: Colors.red, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ]);
                  }),
                ],
              ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImageFromCamera,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImageFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickPdfFile,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1920,
          maxHeight: 1080,
          imageQuality: 85);
      if (image != null) setState(() => _attachments.add(File(image.path)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to pick image: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1080,
          imageQuality: 85);
      if (image != null) setState(() => _attachments.add(File(image.path)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to pick image: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _pickPdfFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.single.path != null) {
        setState(() => _attachments.add(File(result.files.single.path!)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to pick PDF: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _openCalculator(BuildContext context) async {
    final result = await showDialog<double>(
      context: context,
      builder: (context) => const CalculatorDialog(),
    );
    if (result != null && result > 0) {
      setState(() {
        _amountController.text = result.toStringAsFixed(2);
      });
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDate),
      );
      if (time != null) {
        setState(() {
          _selectedDate = DateTime(
              date.year, date.month, date.day, time.hour, time.minute);
        });
        _autoSuggestEvent(_selectedDate);
      }
    }
  }

  void _autoSuggestEvent(DateTime date) {
    final ep = Provider.of<EventProvider>(context, listen: false);
    final matches = ep.events.where((e) => e.containsDate(date));
    if (matches.isNotEmpty && _selectedEventId == null) {
      setState(() {
        _selectedEventId = matches.first.id;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Auto-linked to event: ${matches.first.name}'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.blue,
        ));
      }
    }
  }

  Future<void> _loadExistingAttachments() async {
    if (!_isEditMode || widget.existingTransaction == null) return;
    try {
      final adb = AttachmentDatabase();
      final atts = await adb
          .getAttachmentsByTransaction(widget.existingTransaction!.id);
      if (mounted) {
        setState(() {
          _existingAttachments.clear();
          _existingAttachments.addAll(atts);
        });
      }
    } catch (_) {}
  }

  Future<String> _saveAttachmentToAppDir(
      File file, String transactionId) async {
    if (!await file.exists()) {
      throw Exception('Source file does not exist: ${file.path}');
    }
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'attachments'));
    if (!await dir.exists()) await dir.create(recursive: true);
    final ext = p.extension(file.path);
    final name =
        '${transactionId}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final path = p.join(dir.path, name);
    await file.copy(path);
    return path;
  }

  Future<void> _saveNewAttachments(String transactionId) async {
    if (_attachments.isEmpty) return;
    int saved = 0, failed = 0;
    final adb = AttachmentDatabase();
    for (final file in _attachments) {
      try {
        if (!await file.exists()) {
          failed++;
          continue;
        }
        final type = Attachment.getTypeFromExtension(file.path);
        if (!Attachment.isValidType(type)) {
          failed++;
          continue;
        }
        final path = await _saveAttachmentToAppDir(file, transactionId);
        if (!await File(path).exists()) {
          failed++;
          continue;
        }
        await adb.insertAttachment(Attachment(
          transactionId: transactionId,
          filePath: path,
          type: type,
          fileName: p.basename(path),
          fileSize: await file.length(),
        ));
        saved++;
      } catch (_) {
        failed++;
      }
    }
    if (failed > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(saved > 0
            ? '$saved attachment(s) saved, $failed failed'
            : 'Attachment save failed.'),
        backgroundColor: saved > 0 ? Colors.orange : Colors.red,
        duration: const Duration(seconds: 3),
      ));
    }
  }

  Future<void> _deleteAttachment(Attachment attachment) async {
    try {
      await AttachmentDatabase().deleteAttachment(attachment.id);
      final f = File(attachment.filePath);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isTransfer && _fromAccountId == _toAccountId) {
      setState(() {
        _sameAccountError =
            'Source and destination accounts must be different';
      });
      return;
    }
    setState(() {
      _isLoading = true;
    });
    bool success;
    String? newTxId;
    String? transferDebitId;

    if (_isTransfer) {
      final ts = TransferService();
      if (_isEditMode &&
          _debitTransactionId != null &&
          _creditTransactionId != null) {
        final r = await ts.updateTransfer(
          debitTransactionId: _debitTransactionId!,
          creditTransactionId: _creditTransactionId!,
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          amount: double.parse(_amountController.text),
          title: _titleController.text.trim(),
          date: _selectedDate,
          categoryId: _selectedCategoryId,
          paymentTypeId: _selectedPaymentTypeId,
          placeId: _selectedPlaceId,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
        success = r.success;
        transferDebitId = _debitTransactionId;
        if (success) {
          await Provider.of<TransactionProvider>(context, listen: false)
              .loadTransactions();
        }
      } else {
        final r = await ts.createTransfer(
          fromAccountId: _fromAccountId!,
          toAccountId: _toAccountId!,
          amount: double.parse(_amountController.text),
          title: _titleController.text.trim(),
          date: _selectedDate,
          categoryId: _selectedCategoryId,
          paymentTypeId: _selectedPaymentTypeId,
          placeId: _selectedPlaceId,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
        success = r.success;
        transferDebitId = r.debitTransaction?.id;
        if (success) {
          await Provider.of<TransactionProvider>(context, listen: false)
              .loadTransactions();
        }
      }
    } else {
      final tx = Transaction(
        id: _isEditMode ? widget.existingTransaction!.id : null,
        title: _titleController.text.trim(),
        amount: double.parse(_amountController.text),
        categoryId: _selectedCategoryId!,
        accountId: _selectedAccountId!,
        paymentTypeId: _selectedPaymentTypeId!,
        placeId: _selectedPlaceId,
        eventId: _selectedEventId,
        date: _selectedDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        isExpense: _transactionType == TransactionType.expense,
        createdAt:
            _isEditMode ? widget.existingTransaction!.createdAt : null,
      );
      newTxId = tx.id;
      success = _isEditMode
          ? await Provider.of<TransactionProvider>(context, listen: false)
              .updateTransaction(tx)
          : await Provider.of<TransactionProvider>(context, listen: false)
              .addTransaction(tx);
    }

    setState(() {
      _isLoading = false;
    });

    if (success) {
      String? txId;
      if (_isEditMode) {
        txId = widget.existingTransaction!.id;
      } else if (_isTransfer) {
        txId = transferDebitId;
      } else {
        txId = newTxId;
      }

      if (txId != null && _attachments.isNotEmpty) {
        await _saveNewAttachments(txId);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_isTransfer
              ? 'Transfer created successfully'
              : _isEditMode
                  ? 'Transaction updated successfully'
                  : 'Transaction added successfully'),
          backgroundColor: Colors.green,
        ));
      }
    } else if (!_isTransfer && mounted) {
      final tp =
          Provider.of<TransactionProvider>(context, listen: false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEditMode
            ? 'Failed to update transaction: ${tp.error}'
            : 'Failed to add transaction: ${tp.error}'),
        backgroundColor: Colors.red,
        action:
            SnackBarAction(label: 'Retry', onPressed: _saveTransaction),
      ));
    }
  }

  Future<void> _confirmDelete() async {
    final c = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text('Are you sure? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (c == true && mounted) await _deleteTransaction();
  }

  Future<void> _deleteTransaction() async {
    setState(() {
      _isLoading = true;
    });
    final s = await Provider.of<TransactionProvider>(context, listen: false)
        .deleteTransaction(widget.existingTransaction!.id);
    setState(() {
      _isLoading = false;
    });
    if (s && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Transaction deleted successfully'),
            backgroundColor: Colors.green),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Failed to delete: ${Provider.of<TransactionProvider>(context, listen: false).error}'),
        backgroundColor: Colors.red,
      ));
    }
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  final bool disabled;

  const _TypeButton({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.icon,
    required this.onTap,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected && !disabled
              ? color.withValues(alpha: 0.1)
              : null,
          border: Border.all(
            color: disabled
                ? Colors.grey.withValues(alpha: 0.3)
                : isSelected
                    ? color
                    : Theme.of(context).colorScheme.outline,
            width: isSelected && !disabled ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Icon(icon, size: 20,
              color: disabled
                  ? Colors.grey.withValues(alpha: 0.4)
                  : isSelected
                      ? color
                      : Theme.of(context).colorScheme.onSurface),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: disabled
                  ? Colors.grey.withValues(alpha: 0.4)
                  : isSelected
                      ? color
                      : Theme.of(context).colorScheme.onSurface,
              fontWeight: isSelected && !disabled
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ]),
      ),
    );
  }
}