import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/transaction.dart';
import '../models/attachment.dart';
import '../database/attachment_database.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/event_provider.dart';
import '../providers/currency_provider.dart';
import '../services/transfer_service.dart';
import 'image_preview_screen.dart';
import 'pdf_viewer_screen.dart';

enum _AddTxType { expense, income, transfer }

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  _AddTxType _txType = _AddTxType.expense;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedPaymentTypeId;
  String? _selectedEventId;
  String? _fromAccountId;
  String? _toAccountId;
  final List<File> _attachments = [];
  final ImagePicker _imagePicker = ImagePicker();

  bool get _isTransfer => _txType == _AddTxType.transfer;

  @override
  void initState() {
    super.initState();
    _initializeDefaults();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EventProvider>(context, listen: false).loadEvents();
    });
  }

  void _initializeDefaults() {
    final categoryProvider = Provider.of<CategoryProvider>(context, listen: false);
    final accountProvider = Provider.of<AccountProvider>(context, listen: false);
    final paymentTypeProvider = Provider.of<PaymentTypeProvider>(context, listen: false);

    if (_isTransfer) {
      _selectedCategoryId = categoryProvider.transferCategory?.id;
    } else {
      final categories = _txType == _AddTxType.expense
          ? categoryProvider.expenseCategories
          : categoryProvider.incomeCategories;
      if (categories.isNotEmpty) _selectedCategoryId = categories.first.id;
    }

    if (accountProvider.accounts.isNotEmpty) {
      _selectedAccountId = accountProvider.accounts.first.id;
      if (_isTransfer) {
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

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<File> _getAllImageFiles() {
    final List<File> allFiles = [];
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
        title: const Text('Add Transaction'),
        actions: [
          TextButton(onPressed: _saveTransaction, child: const Text('Save')),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Transaction Type',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _TypeButton(
                  label: 'Expense',
                  isSelected: _txType == _AddTxType.expense,
                  color: Colors.red,
                  icon: Icons.arrow_downward,
                  onTap: () {
                    setState(() {
                      _txType = _AddTxType.expense;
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
                  isSelected: _txType == _AddTxType.income,
                  color: Colors.green,
                  icon: Icons.arrow_upward,
                  onTap: () {
                    setState(() {
                      _txType = _AddTxType.income;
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
                  isSelected: _txType == _AddTxType.transfer,
                  color: Colors.blue,
                  icon: Icons.swap_horiz,
                  onTap: () {
                    setState(() {
                      _txType = _AddTxType.transfer;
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
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return 'Please enter a title';
        return null;
      },
    );
  }

  Widget _buildAmountField() {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
            labelText: 'Amount',
            hintText: 'Enter amount',
            prefixIcon: Icon(_isTransfer
                ? Icons.swap_horiz
                : _txType == _AddTxType.expense
                    ? Icons.remove
                    : Icons.add),
            prefixText: '${currencyProvider.symbol} ',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'Please enter an amount';
            final amount = double.tryParse(value);
            if (amount == null || amount <= 0) return 'Please enter a valid amount';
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
          return const InputDecorator(
            decoration: InputDecoration(
              labelText: 'From Account',
              prefixIcon: Icon(Icons.account_balance_wallet),
              border: OutlineInputBorder(),
            ),
            child: Text('No accounts available'),
          );
        }
        return DropdownButtonFormField<String>(
          initialValue: _fromAccountId,
          decoration: const InputDecoration(
            labelText: 'From Account',
            prefixIcon: Icon(Icons.account_balance_wallet),
          ),
          items: accountProvider.accounts
              .map((a) => DropdownMenuItem(initialValue: a.id, child: Text(a.name)))
              .toList(),
          onChanged: (v) => setState(() => _fromAccountId = v),
          validator: (v) => v == null ? 'Please select source account' : null,
        );
      },
    );
  }

  Widget _buildToAccountDropdown() {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        if (accountProvider.accounts.isEmpty) {
          return const InputDecorator(
            decoration: InputDecoration(
              labelText: 'To Account',
              prefixIcon: Icon(Icons.account_balance),
              border: OutlineInputBorder(),
            ),
            child: Text('No accounts available'),
          );
        }
        return DropdownButtonFormField<String>(
          initialValue: _toAccountId,
          decoration: const InputDecoration(
            labelText: 'To Account',
            prefixIcon: Icon(Icons.account_balance),
          ),
          items: accountProvider.accounts
              .map((a) => DropdownMenuItem(initialValue: a.id, child: Text(a.name)))
              .toList(),
          onChanged: (v) => setState(() => _toAccountId = v),
          validator: (v) => v == null ? 'Please select destination account' : null,
        );
      },
    );
  }

  Widget _buildAccountDropdown() {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        return DropdownButtonFormField<String>(
          initialValue: _selectedAccountId,
          decoration: const InputDecoration(
            labelText: 'Account',
            prefixIcon: Icon(Icons.account_balance_wallet),
          ),
          items: accountProvider.accounts
              .map((a) => DropdownMenuItem(initialValue: a.id, child: Text(a.name)))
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
      builder: (context, categoryProvider, child) {
        final categories = _txType == _AddTxType.expense
            ? categoryProvider.expenseCategories
            : categoryProvider.incomeCategories;

        return DropdownButtonFormField<String>(
          initialValue: _selectedCategoryId,
          decoration: const InputDecoration(
            labelText: 'Category',
            prefixIcon: Icon(Icons.category),
          ),
          items: categories.map((category) {
            return DropdownMenuItem(initialValue: category.id, child: Text(category.name));
          }).toList(),
          onChanged: (value) => setState(() => _selectedCategoryId = value),
          validator: (value) => value == null ? 'Please select a category' : null,
        );
      },
    );
  }

  Widget _buildPaymentTypeDropdown() {
    return Consumer<PaymentTypeProvider>(
      builder: (context, paymentTypeProvider, child) {
        return DropdownButtonFormField<String>(
          initialValue: _selectedPaymentTypeId,
          decoration: const InputDecoration(
            labelText: 'Payment Method',
            prefixIcon: Icon(Icons.payment),
          ),
          items: paymentTypeProvider.paymentTypes.map((paymentType) {
            return DropdownMenuItem(initialValue: paymentType.id, child: Text(paymentType.name));
          }).toList(),
          onChanged: (value) => setState(() => _selectedPaymentTypeId = value),
          validator: (value) => value == null ? 'Please select a payment method' : null,
        );
      },
    );
  }

  Widget _buildEventDropdown() {
    return Consumer<EventProvider>(
      builder: (context, eventProvider, child) {
        final events = eventProvider.events;
        final items = <DropdownMenuItem<String>>[
          const DropdownMenuItem<String>(
            initialValue: null,
            child: Row(children: [
              Icon(Icons.event_busy, size: 20),
              SizedBox(width: 8),
              Text('No Event'),
            ]),
          ),
        ];
        for (final event in events) {
          items.add(DropdownMenuItem<String>(
            initialValue: event.id,
            child: Row(children: [
              const Icon(Icons.event, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(event.name, overflow: TextOverflow.ellipsis),
                    Text(event.dateRangeString,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline)),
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
          onChanged: (value) => setState(() => _selectedEventId = value),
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
        child: Text(DateFormat('MMM dd, yyyy - hh:mm a').format(_selectedDate)),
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
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            if (_attachments.isEmpty)
              Center(
                child: Column(children: [
                  Icon(Icons.attach_file, size: 48,
                      color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 8),
                  Text('No attachments',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.outline)),
                ]),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _attachments.asMap().entries.map((entry) {
                  final index = entry.key;
                  final file = entry.value;
                  final isImage = Attachment.getTypeFromExtension(file.path) == 'image';
                  return Stack(children: [
                    GestureDetector(
                      onTap: () {
                        if (isImage) {
                          final allImages = _getAllImageFiles();
                          _openImagePreview(allImages, index);
                        } else {
                          _openPdfViewer(file.path, p.basename(file.path));
                        }
                      },
                      child: Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[300],
                        ),
                        child: isImage
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(file, fit: BoxFit.cover, width: 80, height: 80,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 40)),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.picture_as_pdf, size: 36, color: Colors.red[700]),
                                  const SizedBox(height: 4),
                                  Text('PDF', style: TextStyle(fontSize: 10, color: Colors.red[700])),
                                ],
                              ),
                      ),
                    ),
                    Positioned(
                      top: 4, right: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => _attachments.removeAt(index)),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ]);
                }).toList(),
              ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickImageFromCamera,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Icon(Icons.camera_alt, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          'Camera',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickImageFromGallery,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Icon(Icons.photo_library, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          'Gallery',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickPdfFile,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Icon(Icons.picture_as_pdf, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          'PDF',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera, maxWidth: 1920, maxHeight: 1080, imageQuality: 85);
      if (image != null) setState(() => _attachments.add(File(image.path)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery, maxWidth: 1920, maxHeight: 1080, imageQuality: 85);
      if (image != null) setState(() => _attachments.add(File(image.path)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e'), backgroundColor: Colors.red),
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
          SnackBar(content: Text('Failed to pick PDF: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context, initialDate: _selectedDate,
      firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_selectedDate));
      if (time != null) {
        setState(() {
          _selectedDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        });
        _autoSuggestEvent(_selectedDate);
      }
    }
  }

  void _autoSuggestEvent(DateTime date) {
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final matchingEvents = eventProvider.events.where((e) => e.containsDate(date)).toList();
    if (matchingEvents.isNotEmpty && _selectedEventId == null) {
      setState(() => _selectedEventId = matchingEvents.first.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Auto-linked to event: ${matchingEvents.first.name}'),
          duration: const Duration(seconds: 2), backgroundColor: Colors.blue,
        ));
      }
    }
  }

  Future<String> _saveAttachmentToAppDir(File file, String transactionId) async {
    final appDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(appDir.path, 'attachments'));
    if (!await attachmentsDir.exists()) await attachmentsDir.create(recursive: true);
    final ext = p.extension(file.path);
    final fileName = '${transactionId}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final newPath = p.join(attachmentsDir.path, fileName);
    await file.copy(newPath);
    return newPath;
  }

  Future<void> _saveAttachmentsToDb(String transactionId) async {
    if (_attachments.isEmpty) return;
    int savedCount = 0, failedCount = 0;
    try {
      final attachmentDb = AttachmentDatabase();
      for (final file in _attachments) {
        try {
          if (!await file.exists()) { failedCount++; continue; }
          final detectedType = Attachment.getTypeFromExtension(file.path);
          if (!Attachment.isValidType(detectedType)) { failedCount++; continue; }
          final savedPath = await _saveAttachmentToAppDir(file, transactionId);
          if (!await File(savedPath).exists()) { failedCount++; continue; }
          await attachmentDb.insertAttachment(Attachment(
            transactionId: transactionId,
            filePath: savedPath,
            type: detectedType,
            fileName: p.basename(savedPath),
            fileSize: await file.length(),
          ));
          savedCount++;
        } catch (_) { failedCount++; }
      }
    } catch (_) {}
    if (mounted && failedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(savedCount > 0
            ? '$savedCount attachment(s) saved, $failedCount failed'
            : 'Attachment save failed.'),
        backgroundColor: savedCount > 0 ? Colors.orange : Colors.red,
        duration: const Duration(seconds: 3),
      ));
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isTransfer) {
      if (_fromAccountId == null || _toAccountId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select both accounts'), backgroundColor: Colors.red),
        );
        return;
      }
      if (_fromAccountId == _toAccountId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Source and destination accounts must be different'), backgroundColor: Colors.red),
        );
        return;
      }

      final amount = double.tryParse(_amountController.text);
      if (amount == null || amount <= 0) return;

      final result = await TransferService().createTransfer(
        fromAccountId: _fromAccountId!,
        toAccountId: _toAccountId!,
        amount: amount,
        title: _titleController.text.trim(),
        date: _selectedDate,
        categoryId: _selectedCategoryId,
        paymentTypeId: _selectedPaymentTypeId,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      if (result.success) {
        final transferDebitId = result.debitTransaction?.id;
        if (transferDebitId != null && _attachments.isNotEmpty) {
          await _saveAttachmentsToDb(transferDebitId);
        }
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transfer created successfully'), backgroundColor: Colors.green),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Transfer failed: ${result.error}'), backgroundColor: Colors.red),
          );
        }
      }
    } else {
      final transaction = Transaction(
        title: _titleController.text.trim(),
        amount: double.parse(_amountController.text),
        categoryId: _selectedCategoryId!,
        accountId: _selectedAccountId!,
        paymentTypeId: _selectedPaymentTypeId!,
        eventId: _selectedEventId,
        date: _selectedDate,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        isExpense: _txType == _AddTxType.expense,
      );

      final transactionProvider = Provider.of<TransactionProvider>(context, listen: false);
      final success = await transactionProvider.addTransaction(transaction);

      if (success) {
        if (_attachments.isNotEmpty) {
          await _saveAttachmentsToDb(transaction.id);
        }
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Transaction ${_txType == _AddTxType.expense ? 'expense' : 'income'} added successfully'),
            backgroundColor: Colors.green,
          ));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Failed to add transaction: ${transactionProvider.error}'),
            backgroundColor: Colors.red,
          ));
        }
      }
    }
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : null,
          border: Border.all(
            color: isSelected ? color : Theme.of(context).colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Icon(icon, size: 18,
              color: isSelected ? color : Theme.of(context).colorScheme.onSurface),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? color : Theme.of(context).colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              )),
        ]),
      ),
    );
  }
}
