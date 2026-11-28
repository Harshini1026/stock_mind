import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/providers.dart';
import '../reports_providers.dart';
import 'add_expense_bottom_sheet.dart';

class ExpensesListCard extends ConsumerWidget {
  const ExpensesListCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(filteredExpensesProvider);

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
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
                    const Text('Expenses', style: AppTextStyles.titleMedium),
                    const SizedBox(height: 2),
                    expensesAsync.maybeWhen(
                      data: (expenses) {
                        final total = expenses.fold<double>(
                            0.0, (sum, e) => sum + e.amount);
                        return Text(
                          '${expenses.length} records • Total: ${CurrencyFormatter.format(total)}',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.textSecondary),
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => AddExpenseBottomSheet.show(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Expense'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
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
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, stack) => Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Failed to load expenses: $err',
                  style: const TextStyle(color: AppColors.alertRed),
                ),
              ),
              data: (expenses) {
                if (expenses.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(Icons.receipt_long_outlined,
                            size: 40,
                            color: AppColors.textSecondary.withValues(alpha: 0.5)),
                        const SizedBox(height: 8),
                        const Text(
                          'No expenses recorded for this period',
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tap "+ Add Expense" to record a cost.',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                final dateFormatter = DateFormat('dd MMM');

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: expenses.length,
                  separatorBuilder: (ctx, idx) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (ctx, idx) {
                    final expense = expenses[idx];
                    return _ExpenseItemRow(
                      expense: expense,
                      dateStr: dateFormatter.format(expense.date),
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
      BuildContext context, WidgetRef ref, Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: Text(
          'Are you sure you want to delete this ${expense.category} expense of ${CurrencyFormatter.format(expense.amount)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.alertRed),
            child: const Text('Delete'),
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
              'Deleted ${expense.category} expense of ${CurrencyFormatter.format(expense.amount)}',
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          // Category Icon badge
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceGreenContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _categoryIcon(expense.category),
              size: 20,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 12),

          // Category name & Note
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.category,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  expense.note != null && expense.note!.isNotEmpty
                      ? '$dateStr • ${expense.note}'
                      : dateStr,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Amount
          Text(
            CurrencyFormatter.format(expense.amount),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),

          // Delete button
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: AppColors.textSecondary),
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
