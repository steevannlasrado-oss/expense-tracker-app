import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/model.dart';
import '../providers/model_provider.dart';
import '../providers/account_provider.dart';
import '../providers/category_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/place_provider.dart';

/// Screen for managing transaction models (templates)
class ModelsListScreen extends StatefulWidget {
  const ModelsListScreen({super.key});

  @override
  State<ModelsListScreen> createState() => _ModelsListScreenState();
}

class _ModelsListScreenState extends State<ModelsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ModelProvider>(context, listen: false).loadModels();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Models'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Model',
            onPressed: () => _showModelDialog(context),
          ),
        ],
      ),
      body: Consumer<ModelProvider>(
        builder: (context, modelProvider, child) {
          if (modelProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    modelProvider.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => modelProvider.loadModels(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (modelProvider.models.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No models available',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create a template for quick transactions',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showModelDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Create Model'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: modelProvider.models.length,
            itemBuilder: (context, index) {
              final model = modelProvider.models[index];
              return _ModelCard(
                model: model,
                onEdit: () => _showModelDialog(context, model: model),
                onDelete: () => _confirmDelete(context, model),
              );
            },
          );
        },
      ),
    );
  }

  void _showModelDialog(BuildContext context, {TransactionModel? model}) {
    showDialog(
      context: context,
      builder: (context) => _ModelFormDialog(model: model),
    );
  }

  void _confirmDelete(BuildContext context, TransactionModel model) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Model'),
        content: Text('Are you sure you want to delete "${model.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final modelProvider = Provider.of<ModelProvider>(
                context,
                listen: false,
              );
              final success = await modelProvider.deleteModel(model.id);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Failed to delete model: ${modelProvider.error}',
                    ),
                    backgroundColor: Colors.red,
                    action: SnackBarAction(
                      label: 'Retry',
                      onPressed: () => _confirmDelete(context, model),
                    ),
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// Model card widget
class _ModelCard extends StatelessWidget {
  final TransactionModel model;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ModelCard({
    required this.model,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    model.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: onEdit,
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: onDelete,
                  tooltip: 'Delete',
                  color: Colors.red,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (model.defaultAmount != null)
                  _Chip(
                    icon: Icons.attach_money,
                    label: Provider.of<CurrencyProvider>(context, listen: false).symbol + '${model.defaultAmount!.toStringAsFixed(2)}',
                    color: Colors.green,
                  ),
                if (model.categoryId != null)
                  Consumer<CategoryProvider>(
                    builder: (context, cp, child) {
                      final category = cp.categories
                          .where((c) => c.id == model.categoryId)
                          .firstOrNull;
                      return _Chip(
                        icon: Icons.category,
                        label: category?.name ?? 'Unknown',
                        color: Colors.blue,
                      );
                    },
                  ),
                if (model.accountId != null)
                  Consumer<AccountProvider>(
                    builder: (context, ap, child) {
                      final account = ap.accounts
                          .where((a) => a.id == model.accountId)
                          .firstOrNull;
                      return _Chip(
                        icon: Icons.account_balance_wallet,
                        label: account?.name ?? 'Unknown',
                        color: Colors.orange,
                      );
                    },
                  ),
                if (model.paymentTypeId != null)
                  Consumer<PaymentTypeProvider>(
                    builder: (context, ptp, child) {
                      final pt = ptp.paymentTypes
                          .where((p) => p.id == model.paymentTypeId)
                          .firstOrNull;
                      return _Chip(
                        icon: Icons.payment,
                        label: pt?.name ?? 'Unknown',
                        color: Colors.purple,
                      );
                    },
                  ),
                if (model.placeId != null)
                  Consumer<PlaceProvider>(
                    builder: (context, pp, child) {
                      final place = pp.places
                          .where((p) => p.id == model.placeId)
                          .firstOrNull;
                      return _Chip(
                        icon: Icons.location_on,
                        label: place?.name ?? 'Unknown',
                        color: Colors.teal,
                      );
                    },
                  ),
              ],
            ),
            if (model.notes != null && model.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                model.notes!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Chip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}

/// Dialog for creating/editing a model
class _ModelFormDialog extends StatefulWidget {
  final TransactionModel? model;

  const _ModelFormDialog({this.model});

  @override
  State<_ModelFormDialog> createState() => _ModelFormDialogState();
}

class _ModelFormDialogState extends State<_ModelFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedAccountId;
  String? _selectedCategoryId;
  String? _selectedPaymentTypeId;
  String? _selectedPlaceId;

  String? _nameError;
  String? _fieldError;

  bool get _isEditMode => widget.model != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final m = widget.model!;
      _nameController.text = m.name;
      if (m.defaultAmount != null) {
        _amountController.text = m.defaultAmount.toString();
      }
      _notesController.text = m.notes ?? '';
      _selectedAccountId = m.accountId;
      _selectedCategoryId = m.categoryId;
      _selectedPaymentTypeId = m.paymentTypeId;
      _selectedPlaceId = m.placeId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _hasAtLeastOneField {
    return _amountController.text.isNotEmpty ||
        _selectedAccountId != null ||
        _selectedCategoryId != null ||
        _selectedPaymentTypeId != null ||
        _selectedPlaceId != null ||
        _notesController.text.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditMode ? 'Edit Model' : 'Create Model',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),

                // Name field
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Model Name *',
                    hintText: 'e.g., Lunch Expense',
                    prefixIcon: const Icon(Icons.title),
                    errorText: _nameError,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Model name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Amount field (optional)
                TextFormField(
                  controller: _amountController,
                  decoration: InputDecoration(
                    labelText: 'Default Amount (Optional)',
                    hintText: 'Enter default amount',
                    prefixIcon: const Icon(Icons.attach_money),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 16),

                // Account dropdown
                Consumer<AccountProvider>(
                  builder: (context, accountProvider, child) {
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedAccountId,
                      decoration: InputDecoration(
                        labelText: 'Account (Optional)',
                        prefixIcon: const Icon(Icons.account_balance_wallet),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...accountProvider.accounts.map((account) {
                          return DropdownMenuItem(
                            value: account.id,
                            child: Text(account.name),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedAccountId = value;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Category dropdown
                Consumer<CategoryProvider>(
                  builder: (context, categoryProvider, child) {
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedCategoryId,
                      decoration: InputDecoration(
                        labelText: 'Category (Optional)',
                        prefixIcon: const Icon(Icons.category),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...categoryProvider.categories.map((category) {
                          return DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategoryId = value;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Payment type dropdown
                Consumer<PaymentTypeProvider>(
                  builder: (context, paymentTypeProvider, child) {
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedPaymentTypeId,
                      decoration: InputDecoration(
                        labelText: 'Payment Method (Optional)',
                        prefixIcon: const Icon(Icons.payment),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...paymentTypeProvider.paymentTypes.map((pt) {
                          return DropdownMenuItem(
                            value: pt.id,
                            child: Text(pt.name),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedPaymentTypeId = value;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Place dropdown
                Consumer<PlaceProvider>(
                  builder: (context, placeProvider, child) {
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedPlaceId,
                      decoration: InputDecoration(
                        labelText: 'Place (Optional)',
                        prefixIcon: const Icon(Icons.location_on),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...placeProvider.places.map((place) {
                          return DropdownMenuItem(
                            value: place.id,
                            child: Text(place.name),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedPlaceId = value;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Notes field
                TextFormField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Add notes',
                    prefixIcon: const Icon(Icons.note),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  maxLines: 2,
                ),

                // Field error
                if (_fieldError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _fieldError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saveModel,
                      child: Text(_isEditMode ? 'Update' : 'Create'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveModel() async {
    setState(() {
      _nameError = null;
      _fieldError = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final name = _nameController.text.trim();

    // Check at least one field besides name
    if (!_hasAtLeastOneField) {
      setState(() {
        _fieldError = 'At least one field besides name must be defined';
      });
      return;
    }

    final amount = _amountController.text.isNotEmpty
        ? double.tryParse(_amountController.text)
        : null;

    final model = TransactionModel(
      id: _isEditMode ? widget.model!.id : null,
      name: name,
      defaultAmount: amount,
      accountId: _selectedAccountId,
      categoryId: _selectedCategoryId,
      paymentTypeId: _selectedPaymentTypeId,
      placeId: _selectedPlaceId,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: _isEditMode ? widget.model!.createdAt : null,
    );

    final modelProvider = Provider.of<ModelProvider>(context, listen: false);

    bool success;
    if (_isEditMode) {
      success = await modelProvider.updateModel(model);
    } else {
      success = await modelProvider.createModel(model);
    }

    if (success) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Model updated successfully'
                  : 'Model created successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      if (mounted) {
        // Check if it's a duplicate name error
        if (modelProvider.error?.contains('already exists') ?? false) {
          setState(() {
            _nameError = 'A model with this name already exists';
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save model: ${modelProvider.error}'),
              backgroundColor: Colors.red,
              action: SnackBarAction(label: 'Retry', onPressed: _saveModel),
            ),
          );
        }
      }
    }
  }
}
