import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/providers.dart';
import '../../common/common.dart';

const List<String> kExpenseCategories = [
  'Rent',
  'Electricity',
  'Transport',
  'Wages',
  'Other',
];

/// Redesigned Add Expense Bottom Sheet (Section 5):
/// - Keyboard safe, scrollable modal sheet
/// - Category chips with icons (Rent, Electricity, Transport, Wages, Other, localized)
/// - Large amount field with ₹ prefix
/// - Optional note field
/// - Date chip defaulting to today with picker
/// - Full-width primary pill button
class AddExpenseBottomSheet extends ConsumerStatefulWidget {
  const AddExpenseBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AddExpenseBottomSheet(),
    );
  }

  @override
  ConsumerState<AddExpenseBottomSheet> createState() =>
      _AddExpenseBottomSheetState();
}

class _AddExpenseBottomSheetState extends ConsumerState<AddExpenseBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _selectedCategory = kExpenseCategories.first;
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) return;

    setState(() => _isSubmitting = true);
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    try {
      final noteText = _noteController.text.trim();
      final companion = ExpensesCompanion(
        category: drift.Value(_selectedCategory),
        amount: drift.Value(amount),
        date: drift.Value(_selectedDate),
        note: drift.Value(noteText.isEmpty ? null : noteText),
      );

      await ref.read(expenseRepositoryProvider).insertExpense(companion);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.appLanguage == AppLanguage.tamil
                  ? '₹${amount.toStringAsFixed(0)} ${context.formatCategory(_selectedCategory)} செலவு சேர்க்கப்பட்டது'
                  : 'Added $_selectedCategory expense of ₹${amount.toStringAsFixed(0)}',
            ),
            backgroundColor: colors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding expense: $e'),
            backgroundColor: semantics.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pull handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),

              // Sheet Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.addExpense,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.close_rounded,
                    size: 32,
                    iconSize: 18,
                    backgroundColor: colors.surfaceContainerHighest,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Category Choice Chips with Icons
              Text(
                l10n.expenseCategory,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kExpenseCategories.map((category) {
                  final isSelected = _selectedCategory == category;
                  final catColor = _categoryColor(category);

                  return PressableScale(
                    onTap: () => setState(() => _selectedCategory = category),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? catColor.withValues(alpha: 0.16)
                            : colors.surfaceContainerHighest.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: isSelected
                              ? catColor
                              : colors.outline.withValues(alpha: 0.18),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _categoryIcon(category),
                            size: 15,
                            color: isSelected ? catColor : colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            context.formatCategory(category),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? catColor : colors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              // Amount field with ₹ prefix
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  labelText: l10n.expenseAmount,
                  prefixText: '₹ ',
                  prefixStyle: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: colors.primary,
                  ),
                  filled: true,
                  fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.35),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: colors.outline.withValues(alpha: 0.20),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: colors.outline.withValues(alpha: 0.20),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.primary, width: 2),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return context.appLanguage == AppLanguage.tamil
                        ? 'தொகையை உள்ளிடவும்'
                        : 'Please enter amount';
                  }
                  final parsed = double.tryParse(val.trim());
                  if (parsed == null || parsed <= 0) {
                    return context.appLanguage == AppLanguage.tamil
                        ? 'சரியான தொகையை உள்ளிடவும்'
                        : 'Enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Date Chip defaulting to today
              Row(
                children: [
                  Text(
                    l10n.dateLabel,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  PressableScale(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: colors.outline.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppDateFormatter.formatDate(
                              _selectedDate,
                              language: l10n.language,
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Optional Note field
              TextFormField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: l10n.expenseNote,
                  hintText: context.appLanguage == AppLanguage.tamil
                      ? 'எ.கா. கடை மின்சார பில், பழுது செலவு'
                      : 'e.g. Shop electricity bill, repair cost',
                  filled: true,
                  fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.35),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: colors.outline.withValues(alpha: 0.20),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: colors.outline.withValues(alpha: 0.20),
                    ),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 24),

              // Full-width Primary Save button
              PressableScale(
                onTap: _isSubmitting ? null : _submit,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: HeroGradient.of(context),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.30),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          l10n.save,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
        return const Color(0xFF38BDF8); // Sky
      case 'electricity':
        return const Color(0xFFF59E0B); // Amber
      case 'transport':
        return const Color(0xFF818CF8); // Indigo
      case 'wages':
        return const Color(0xFF10B981); // Emerald
      default:
        return const Color(0xFF8B5CF6); // Purple
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
        return Icons.storefront_rounded;
      case 'electricity':
        return Icons.bolt_rounded;
      case 'transport':
        return Icons.local_shipping_rounded;
      case 'wages':
        return Icons.badge_rounded;
      default:
        return Icons.receipt_rounded;
    }
  }
}
