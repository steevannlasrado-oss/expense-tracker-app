import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/model.dart';
import '../providers/model_provider.dart';
import '../providers/account_provider.dart';
import '../providers/category_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/place_provider.dart';

/// Dialog for selecting a transaction model (template)
class ModelSelectionDialog extends StatelessWidget {
  final Function(TransactionModel) onModelSelected;

  const ModelSelectionDialog({super.key, required this.onModelSelected});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxHeight: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.description, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'Select Model',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Consumer<ModelProvider>(
                builder: (context, modelProvider, child) {
                  if (modelProvider.models.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.description_outlined,
                            size: 48,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No models available',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create models in Settings > Models',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: modelProvider.models.length,
                    itemBuilder: (context, index) {
                      final model = modelProvider.models[index];
                      return _ModelListItem(
                        model: model,
                        onTap: () {
                          Navigator.pop(context);
                          onModelSelected(model);
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelListItem extends StatelessWidget {
  final TransactionModel model;
  final VoidCallback onTap;

  const _ModelListItem({required this.model, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              model.name,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (model.defaultAmount != null)
                  _MiniChip(
                    icon: Icons.attach_money,
                    label: '\$${model.defaultAmount!.toStringAsFixed(2)}',
                    color: Colors.green,
                  ),
                if (model.categoryId != null)
                  Consumer<CategoryProvider>(
                    builder: (context, cp, child) {
                      final cat = cp.categories
                          .where((c) => c.id == model.categoryId)
                          .firstOrNull;
                      return _MiniChip(
                        icon: Icons.category,
                        label: cat?.name ?? 'Unknown',
                        color: Colors.blue,
                      );
                    },
                  ),
                if (model.accountId != null)
                  Consumer<AccountProvider>(
                    builder: (context, ap, child) {
                      final acc = ap.accounts
                          .where((a) => a.id == model.accountId)
                          .firstOrNull;
                      return _MiniChip(
                        icon: Icons.account_balance_wallet,
                        label: acc?.name ?? 'Unknown',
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
                      return _MiniChip(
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
                      return _MiniChip(
                        icon: Icons.location_on,
                        label: place?.name ?? 'Unknown',
                        color: Colors.teal,
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MiniChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(label, style: TextStyle(fontSize: 10, color: color)),
        ],
      ),
    );
  }
}
