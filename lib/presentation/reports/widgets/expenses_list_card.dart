import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_date_formatter.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/providers.dart';
import '../reports_providers.dart';
import 'add_expense_bottom_sheet.dart';

class ExpensesListCard extends ConsumerWidget {
  const ExpensesListCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final expensesAsync = ref.watch(filteredExpensesProvider);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Row: Title, total & Add Expense button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.expenses,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    expensesAsync.maybeWhen(
                      data: (expenses) {
                        final total = expenses.fold<double>(
                          0.0,
                          (sum, e) => sum + e.amount,
                        );
                        final recordsLabel =
                            context.appLanguage == AppLanguage.tamil
                            ? '${expenses.length} பதிவுகள் • ${context.l10n.total}: ${CurrencyFormatter.format(total)}'
                            : '${expenses.length} records • ${context.l10n.total}: ${CurrencyFormatter.format(total)}';
                        return Text(
                          recordsLabel,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => AddExpenseBottomSheet.show(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(context.l10n.addExpense),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Content
            expensesAsync.when(
              loading: () => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(color: colors.primary),
                ),
              ),
              error: (err, stack) => Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Failed to load expenses: $err',
                  style: TextStyle(color: semantics.error),
                ),
              ),
              data: (expenses) {
                if (expenses.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 40,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.appLanguage == AppLanguage.tamil
                              ? 'இந்த காலத்தில் செலவுகள் எதுவும் இல்லை'
                              : 'No expenses recorded for this period',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.appLanguage == AppLanguage.tamil
                              ? 'செலவை சேர்க்க "+ ${context.l10n.addExpense}" என்பதை அழுத்தவும்.'
                              : 'Tap "+ Add Expense" to record a cost.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: expenses.length,
                  separatorBuilder: (ctx, idx) => Divider(
                    height: 1,
                    color: colors.outline.withValues(alpha: 0.2),
                  ),
                  itemBuilder: (ctx, idx) {
                    final expense = expenses[idx];
                    return _ExpenseItemRow(
                      expense: expense,
                      dateStr: AppDateFormatter.formatMediumDate(
                        expense.date,
                        language: context.appLanguage,
                      ),
                      onDelete: () => _confirmDelete(context, ref, expense),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Expense expense,
  ) async {
    final semantics = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.deleteExpenseConfirm),
        content: Text(
          context.appLanguage == AppLanguage.tamil
              ? '${context.formatCategory(expense.category)} செலவு ${CurrencyFormatter.format(expense.amount)}-ஐ நீக்க விரும்புகிறீர்களா?'
              : 'Are you sure you want to delete this ${expense.category} expense of ${CurrencyFormatter.format(expense.amount)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: semantics.error),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(expenseRepositoryProvider).deleteExpense(expense.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.appLanguage == AppLanguage.tamil
                  ? '${context.formatCategory(expense.category)} செலவு (${CurrencyFormatter.format(expense.amount)}) நீக்கப்பட்டது'
                  : 'Deleted ${expense.category} expense of ${CurrencyFormatter.format(expense.amount)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}

class _ExpenseItemRow extends StatelessWidget {
  final Expense expense;
  final String dateStr;
  final VoidCallback onDelete;

  const _ExpenseItemRow({
    required this.expense,
    required this.dateStr,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          // Category Icon badge
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _categoryIcon(expense.category),
              size: 20,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),

          // Category name & Note
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.formatCategory(expense.category),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  expense.note != null && expense.note!.isNotEmpty
                      ? '$dateStr • ${expense.note}'
                      : dateStr,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Amount
          Text(
            CurrencyFormatter.format(expense.amount),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(width: 8),

          // Delete button
          IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: colors.onSurfaceVariant,
            ),
            tooltip: 'Delete expense',
            onPressed: onDelete,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
        return Icons.store_mall_directory_outlined;
      case 'electricity':
        return Icons.bolt_rounded;
      case 'transport':
        return Icons.local_shipping_outlined;
      case 'wages':
        return Icons.people_outline_rounded;
      default:
        return Icons.receipt_outlined;
    }
  }
}
