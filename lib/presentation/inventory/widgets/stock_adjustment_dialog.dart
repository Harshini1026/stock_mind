import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/providers.dart';

enum StockAdjustmentMode {
  addStock,
  removeStock,
  setExactCount,
}

/// Modal dialog for performing atomic stock adjustments:
/// - Add stock (movement type 'purchase')
/// - Remove stock (movement type 'manual')
/// - Set exact count (movement type 'manual')
class StockAdjustmentDialog extends ConsumerStatefulWidget {
  final Product product;

  const StockAdjustmentDialog({super.key, required this.product});

  @override
  ConsumerState<StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends ConsumerState<StockAdjustmentDialog> {
  StockAdjustmentMode _mode = StockAdjustmentMode.addStock;
  final _quantityController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _noteController.text = 'Stock adjustment';
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _currentStock => widget.product.stock;

  double get _inputQuantity => double.tryParse(_quantityController.text.trim()) ?? 0.0;

  double get _computedStockAfter {
    switch (_mode) {
      case StockAdjustmentMode.addStock:
        return _currentStock + _inputQuantity;
      case StockAdjustmentMode.removeStock:
        return (_currentStock - _inputQuantity).clamp(0.0, 999999.0);
      case StockAdjustmentMode.setExactCount:
        return _inputQuantity;
    }
  }

  double get _computedQuantityChange {
    switch (_mode) {
      case StockAdjustmentMode.addStock:
        return _inputQuantity;
      case StockAdjustmentMode.removeStock:
        return -_inputQuantity;
      case StockAdjustmentMode.setExactCount:
        return _inputQuantity - _currentStock;
    }
  }

  String get _movementType {
    switch (_mode) {
      case StockAdjustmentMode.addStock:
        return 'purchase';
      case StockAdjustmentMode.removeStock:
        return 'manual';
      case StockAdjustmentMode.setExactCount:
        return 'manual';
    }
  }

  void _applyQuickAdd(double val) {
    final currentInput = double.tryParse(_quantityController.text.trim()) ?? 0.0;
    setState(() {
      _quantityController.text = (currentInput + val).toStringAsFixed(0);
      _errorMessage = null;
    });
  }

  Future<void> _submitAdjustment() async {
    final qty = double.tryParse(_quantityController.text.trim());
    if (qty == null || qty < 0) {
      setState(() => _errorMessage = 'Please enter a valid positive number');
      return;
    }

    if (_mode == StockAdjustmentMode.removeStock && qty > _currentStock) {
      setState(() => _errorMessage = 'Cannot remove more than current stock ($_currentStock)');
      return;
    }

    if (_mode == StockAdjustmentMode.addStock && qty == 0) {
      setState(() => _errorMessage = 'Enter quantity greater than 0');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(productRepositoryProvider);
      final note = _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : (_mode == StockAdjustmentMode.addStock
              ? 'Stock restock addition'
              : (_mode == StockAdjustmentMode.removeStock
                  ? 'Manual stock deduction'
                  : 'Physical count adjustment'));

      await repo.adjustStock(
        productId: widget.product.id,
        newStock: _computedStockAfter,
        quantityChange: _computedQuantityChange,
        movementType: _movementType,
        note: note,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Failed to update stock: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceGreenContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.tune_rounded, color: AppColors.primaryDark, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Adjust Stock', style: AppTextStyles.titleLarge),
                Text(
                  '${widget.product.name} (Current: $_currentStock ${widget.product.unit})',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            const SizedBox(height: 8),

            // Mode Selector Segmented Buttons
            SegmentedButton<StockAdjustmentMode>(
              segments: const [
                ButtonSegment(
                  value: StockAdjustmentMode.addStock,
                  label: Text('Add'),
                  icon: Icon(Icons.add_circle_outline, size: 16),
                ),
                ButtonSegment(
                  value: StockAdjustmentMode.removeStock,
                  label: Text('Remove'),
                  icon: Icon(Icons.remove_circle_outline, size: 16),
                ),
                ButtonSegment(
                  value: StockAdjustmentMode.setExactCount,
                  label: Text('Set Count'),
                  icon: Icon(Icons.pin_outlined, size: 16),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (Set<StockAdjustmentMode> newSelection) {
                setState(() {
                  _mode = newSelection.first;
                  _errorMessage = null;
                });
              },
            ),

            const SizedBox(height: 16),

            // Quantity Input Field
            TextField(
              controller: _quantityController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _mode == StockAdjustmentMode.setExactCount
                    ? 'Exact Count (${widget.product.unit})'
                    : (_mode == StockAdjustmentMode.addStock ? 'Quantity to Add' : 'Quantity to Remove'),
                hintText: 'e.g. 10',
                border: const OutlineInputBorder(),
                suffixText: widget.product.unit,
                errorText: _errorMessage,
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 10),

            // Quick Increment Chips (+1, +5, +10, +25)
            Wrap(
              spacing: 8,
              children: [1, 5, 10, 25].map((val) {
                return ActionChip(
                  label: Text('+$val'),
                  onPressed: () => _applyQuickAdd(val.toDouble()),
                  backgroundColor: AppColors.surfaceLightGreen,
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            // Calculation Preview Card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLightGreen,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Stock After Update:', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text(
                        '$_computedStockAfter ${widget.product.unit}',
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _computedStockAfter <= widget.product.safetyStock
                              ? AppColors.alertRed
                              : AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _computedQuantityChange >= 0
                          ? AppColors.surfaceGreenContainer
                          : AppColors.alertRedLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${_computedQuantityChange >= 0 ? '+' : ''}$_computedQuantityChange ${widget.product.unit}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _computedQuantityChange >= 0
                            ? AppColors.primaryDark
                            : AppColors.alertRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Note Field
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (Reason for adjustment)',
                hintText: 'e.g. Received from supplier / Physical stock count',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submitAdjustment,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text('Confirm Adjustment'),
        ),
      ],
    );
  }
}
