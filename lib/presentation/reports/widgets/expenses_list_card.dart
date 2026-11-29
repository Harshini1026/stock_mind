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
import '../../common/common.dart';
import '../reports_providers.dart';
import 'add_expense_bottom_sheet.dart';

/// Redesigned Expenses List Card (Section 5):
/// - AppCard with header: title, record count & total, and an "Add expense" pill button
/// - Each row: category IconBadge, category name, note (with ellipsis), date, amount, delete icon
/// - Delete confirmation dialog with localized text
/// - Friendly empty state with icon and short hint
class ExpensesListCard extends ConsumerWidget {
  const ExpensesListCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final expensesAsync = ref.watch(filteredExpensesProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row: Title, total & "Add expense" pill button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.expenses,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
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
                            ? '${expenses.length} பதிவுகள் • ${l10n.total}: ${CurrencyFormatter.format(total)}'
                            : '${expenses.length} records • ${l10n.total}: ${CurrencyFormatter.format(total)}';
                        return Text(
                          recordsLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PressableScale(
                onTap: () => AddExpenseBottomSheet.show(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_rounded,
                          size: 16, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        l10n.addExpense,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Content List or Empty State
          expensesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                'Failed to load expenses: $err',
                style: TextStyle(color: semantics.error),
              ),
            ),
            data: (expenses) {
              if (expenses.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconBadge(
                          icon: Icons.receipt_long_outlined,
                          size: 48,
                          iconSize: 24,
                          radius: 16,
                          color: colors.primary,
                          backgroundColor:
                              colors.primary.withValues(alpha: 0.12),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.appLanguage == AppLanguage.tamil
                              ? 'இந்த காலத்தில் செலவுகள் எதுவும் இல்லை'
                              : 'No expenses recorded for this period',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.appLanguage == AppLanguage.tamil
                              ? 'செலவை சேர்க்க மேலே "+ ${l10n.addExpense}" என்பதைத் தொடவும்.'
                              : 'Tap "+ Add Expense" above to record a shop cost.',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: expenses.length,
                separatorBuilder: (ctx, idx) => Divider(
                  height: 1,
                  color: colors.outline.withValues(alpha: 0.12),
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
    final catColor = _categoryColor(expense.category);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // Category Icon badge
          IconBadge(
            icon: _categoryIcon(expense.category),
            color: catColor,
            backgroundColor: catColor.withValues(alpha: 0.14),
            size: 36,
            iconSize: 18,
            radius: 10,
          ),
          const SizedBox(width: 10),

          // Category name & Note
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.formatCategory(expense.category),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  expense.note != null && expense.note!.isNotEmpty
                      ? '$dateStr • ${expense.note}'
                      : dateStr,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Amount
          Text(
            CurrencyFormatter.format(expense.amount),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),

          // Delete button
          CircleIconButton(
            icon: Icons.delete_outline_rounded,
            size: 32,
            iconSize: 18,
            backgroundColor: Colors.transparent,
            iconColor: colors.onSurfaceVariant,
            tooltip: 'Delete expense',
            onTap: onDelete,
          ),
        ],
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
