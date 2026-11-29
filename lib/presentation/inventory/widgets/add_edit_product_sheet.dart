import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../../core/theme/theme.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/providers.dart';

/// Modal bottom sheet to Add or Edit a grocery product
class AddEditProductSheet extends ConsumerStatefulWidget {
  final Product? productToEdit;

  const AddEditProductSheet({super.key, this.productToEdit});

  @override
  ConsumerState<AddEditProductSheet> createState() =>
      _AddEditProductSheetState();
}

class _AddEditProductSheetState extends ConsumerState<AddEditProductSheet> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _aliasesController;
  late TextEditingController _categoryController;
  late TextEditingController _unitController;
  late TextEditingController _sellingPriceController;
  late TextEditingController _costPriceController;
  late TextEditingController _stockController;
  late TextEditingController _safetyStockController;
  late TextEditingController _deliveryDaysController;

  DateTime? _selectedExpiryDate;
  bool _isSaving = false;

  static const List<String> _commonUnits = ['packet', 'kg', 'litre', 'piece'];
  static const List<String> _commonCategories = [
    'Staples',
    'Oils',
    'Pulses',
    'Beverages',
    'Snacks',
    'Dairy',
    'Personal Care',
    'Household Care',
    'Spices',
    'Instant Food',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;
    _nameController = TextEditingController(text: p?.name ?? '');
    _aliasesController = TextEditingController(text: p?.aliases ?? '');
    _categoryController = TextEditingController(text: p?.category ?? 'Staples');
    _unitController = TextEditingController(text: p?.unit ?? 'packet');
    _sellingPriceController = TextEditingController(
      text: p != null ? p.sellingPrice.toStringAsFixed(2) : '',
    );
    _costPriceController = TextEditingController(
      text: p != null ? p.costPrice.toStringAsFixed(2) : '',
    );
    _stockController = TextEditingController(
      text: p != null ? p.stock.toStringAsFixed(1) : '10',
    );
    _safetyStockController = TextEditingController(
      text: p != null ? p.safetyStock.toStringAsFixed(1) : '5',
    );
    _deliveryDaysController = TextEditingController(
      text: p != null ? p.supplierDeliveryDays.toString() : '2',
    );
    _selectedExpiryDate = p?.expiryDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aliasesController.dispose();
    _categoryController.dispose();
    _unitController.dispose();
    _sellingPriceController.dispose();
    _costPriceController.dispose();
    _stockController.dispose();
    _safetyStockController.dispose();
    _deliveryDaysController.dispose();
    super.dispose();
  }

  bool get _isEditing => widget.productToEdit != null;

  bool get _hasSellingPriceBelowCost {
    final sell = double.tryParse(_sellingPriceController.text.trim()) ?? 0.0;
    final cost = double.tryParse(_costPriceController.text.trim()) ?? 0.0;
    return sell > 0 && cost > 0 && sell < cost;
  }

  Future<void> _pickExpiryDate() async {
    final initialDate =
        _selectedExpiryDate ?? DateTime.now().add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedExpiryDate = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final name = _nameController.text.trim();
      final aliases = _aliasesController.text.trim().toLowerCase();
      final category = _categoryController.text.trim();
      final unit = _unitController.text.trim();
      final sellingPrice = double.parse(_sellingPriceController.text.trim());
      final costPrice = double.parse(_costPriceController.text.trim());
      final stock = double.parse(_stockController.text.trim());
      final safetyStock = double.parse(_safetyStockController.text.trim());
      final deliveryDays = int.parse(_deliveryDaysController.text.trim());

      final repo = ref.read(productRepositoryProvider);

      if (_isEditing) {
        final existing = widget.productToEdit!;
        final updated = existing.copyWith(
          name: name,
          aliases: aliases,
          category: category,
          unit: unit,
          sellingPrice: sellingPrice,
          costPrice: costPrice,
          stock: stock,
          safetyStock: safetyStock,
          supplierDeliveryDays: deliveryDays,
          expiryDate: drift.Value(_selectedExpiryDate),
        );
        await repo.updateProduct(updated);
      } else {
        final companion = ProductsCompanion.insert(
          name: name,
          aliases: aliases.isNotEmpty ? aliases : name.toLowerCase(),
          category: category,
          unit: unit,
          sellingPrice: sellingPrice,
          costPrice: costPrice,
          stock: stock,
          safetyStock: safetyStock,
          supplierDeliveryDays: deliveryDays,
          expiryDate: drift.Value(_selectedExpiryDate),
        );
        await repo.addProductWithOpeningStock(
          product: companion,
          note: 'Opening inventory creation',
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving product: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 16,
        left: 20,
        right: 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing
                        ? context.l10n.editProduct
                        : context.l10n.addProduct,
                    style: AppTextStyles.headlineLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Product Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: '${context.l10n.productName} *',
                  hintText: 'e.g. Sona Masoori Rice',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (val) => val == null || val.trim().isEmpty
                    ? context.l10n.fieldRequired
                    : null,
              ),
              const SizedBox(height: 14),

              // Aliases for Tamil voice matching
              TextFormField(
                controller: _aliasesController,
                decoration: InputDecoration(
                  labelText: context.l10n.aliasesLabel,
                  hintText: 'e.g. arisi,ponni arisi,chawal (comma separated)',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.translate_rounded),
                  helperText: 'Enables regional voice & search matching',
                ),
              ),
              const SizedBox(height: 14),

              // Category & Unit Row
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue:
                          _commonCategories.contains(_categoryController.text)
                          ? _categoryController.text
                          : _commonCategories.first,
                      decoration: InputDecoration(
                        labelText: '${context.l10n.category} *',
                        border: const OutlineInputBorder(),
                      ),
                      items: _commonCategories
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) _categoryController.text = val;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _commonUnits.contains(_unitController.text)
                          ? _unitController.text
                          : _commonUnits.first,
                      decoration: InputDecoration(
                        labelText: '${context.l10n.unit} *',
                        border: const OutlineInputBorder(),
                      ),
                      items: _commonUnits
                          .map(
                            (u) => DropdownMenuItem(value: u, child: Text(u)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) _unitController.text = val;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Selling Price & Cost Price
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _sellingPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: '${context.l10n.sellingPrice} (₹) *',
                        border: const OutlineInputBorder(),
                        prefixText: '₹ ',
                      ),
                      validator: (val) {
                        final parsed = double.tryParse(val ?? '');
                        if (parsed == null || parsed <= 0)
                          return context.l10n.greaterThanZero;
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _costPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: '${context.l10n.costPrice} (₹) *',
                        border: const OutlineInputBorder(),
                        prefixText: '₹ ',
                      ),
                      validator: (val) {
                        final parsed = double.tryParse(val ?? '');
                        if (parsed == null || parsed < 0)
                          return context.l10n.invalidNumber;
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),

              // Selling price below cost warning (warning, not a block)
              if (_hasSellingPriceBelowCost) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: semantics.warningContainer,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: semantics.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: semantics.onWarningContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.sellingBelowCostWarning,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: semantics.onWarningContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Stock & Safety Stock
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stockController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: _isEditing
                            ? '${context.l10n.currentStock} *'
                            : 'Opening Stock *',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final parsed = double.tryParse(val ?? '');
                        if (parsed == null || parsed < 0)
                          return context.l10n.invalidNumber;
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _safetyStockController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: '${context.l10n.safetyStock} *',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final parsed = double.tryParse(val ?? '');
                        if (parsed == null || parsed < 0)
                          return context.l10n.invalidNumber;
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Supplier Delivery Days & Expiry Date Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _deliveryDaysController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '${context.l10n.deliveryDaysLabel} *',
                        border: const OutlineInputBorder(),
                        suffixText: 'days',
                      ),
                      validator: (val) {
                        final parsed = int.tryParse(val ?? '');
                        if (parsed == null || parsed <= 0) return '1-3 days';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickExpiryDate,
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: context.l10n.selectExpiryDate,
                          border: const OutlineInputBorder(),
                          suffixIcon: _selectedExpiryDate != null
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () => setState(
                                    () => _selectedExpiryDate = null,
                                  ),
                                )
                              : const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 18,
                                ),
                        ),
                        child: Text(
                          _selectedExpiryDate != null
                              ? AppDateFormatter.formatDate(
                                  _selectedExpiryDate!,
                                  language: context.l10n.language,
                                )
                              : context.l10n.noExpiryDate,
                          style: TextStyle(
                            fontSize: 13,
                            color: _selectedExpiryDate != null
                                ? colors.onSurface
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Action Buttons
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: colors.onPrimary,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _isEditing
                              ? context.l10n.saveProduct
                              : context.l10n.addProduct,
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
