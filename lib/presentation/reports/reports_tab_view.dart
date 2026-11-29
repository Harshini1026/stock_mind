import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../domain/services/metrics_service.dart';
import '../shell/app_shell.dart';
import 'reports_providers.dart';
import 'widgets/daily_report_card.dart';
import 'widgets/expenses_list_card.dart';
import 'widgets/monthly_report_card.dart';

class ReportsTabView extends ConsumerWidget {
  const ReportsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodType = ref.watch(reportPeriodTypeProvider);
    final dailySelection = ref.watch(dailyPeriodSelectionProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async {
        ref.invalidate(allProductsStreamProvider);
        ref.invalidate(allSalesStreamProvider);
        ref.invalidate(allSaleItemsStreamProvider);
        ref.invalidate(allExpensesStreamProvider);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, kNavBarBottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Primary Period Toggle: Daily | Monthly
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ReportPeriodType>(
                segments: [
                  ButtonSegment(
                    value: ReportPeriodType.daily,
                    label: Text(context.l10n.dailyReport),
                    icon: const Icon(Icons.today_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: ReportPeriodType.monthly,
                    label: Text(context.l10n.monthlyReport),
                    icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  ),
                ],
                selected: {periodType},
                onSelectionChanged: (set) {
                  ref.read(reportPeriodTypeProvider.notifier).select(set.first);
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: colors.primaryContainer,
                  selectedForegroundColor: colors.onPrimaryContainer,
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Secondary Sub-period Controls
            if (periodType == ReportPeriodType.daily) ...[
              // Today | Yesterday Segmented / Chips
              Center(
                child: SegmentedButton<DailyPeriodSelection>(
                  segments: [
                    ButtonSegment(
                      value: DailyPeriodSelection.today,
                      label: Text(context.l10n.today),
                    ),
                    ButtonSegment(
                      value: DailyPeriodSelection.yesterday,
                      label: Text(context.l10n.yesterday),
                    ),
                  ],
                  selected: {dailySelection},
                  onSelectionChanged: (set) {
                    ref
                        .read(dailyPeriodSelectionProvider.notifier)
                        .select(set.first);
                  },
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    selectedBackgroundColor: colors.primary,
                    selectedForegroundColor: colors.onPrimary,
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ] else ...[
              // Month Selector Row with < Month Year >
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.outline.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded),
                      tooltip: context.appLanguage == AppLanguage.tamil
                          ? 'முந்தைய மாதம்'
                          : 'Previous month',
                      onPressed: () {
                        ref
                            .read(selectedMonthProvider.notifier)
                            .previousMonth();
                      },
                    ),
                    InkWell(
                      onTap: () =>
                          _showMonthPicker(context, ref, selectedMonth),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppDateFormatter.formatMonthYear(
                                selectedMonth,
                                language: context.l10n.language,
                              ),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_drop_down,
                              size: 20,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded),
                      tooltip: context.appLanguage == AppLanguage.tamil
                          ? 'அடுத்த மாதம்'
                          : 'Next month',
                      onPressed: () {
                        ref.read(selectedMonthProvider.notifier).nextMonth();
                      },
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Performance Report Card (Daily or Monthly)
            if (periodType == ReportPeriodType.daily)
              ref
                  .watch(dailyReportProvider)
                  .when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (err, stack) => Card(
                      color: semantics.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Error generating daily report: $err',
                          style: TextStyle(color: semantics.onErrorContainer),
                        ),
                      ),
                    ),
                    data: (report) => DailyReportCard(report: report),
                  )
            else
              ref
                  .watch(monthlyReportProvider)
                  .when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (err, stack) => Card(
                      color: semantics.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Error generating monthly report: $err',
                          style: TextStyle(color: semantics.onErrorContainer),
                        ),
                      ),
                    ),
                    data: (report) => MonthlyReportCard(report: report),
                  ),

            const SizedBox(height: 16),

            // Expenses List Card for selected period
            const ExpensesListCard(),
          ],
        ),
      ),
    );
  }

  Future<void> _showMonthPicker(
    BuildContext context,
    WidgetRef ref,
    DateTime current,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 2, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDatePickerMode: DatePickerMode.year,
      helpText: context.appLanguage == AppLanguage.tamil
          ? 'மாதத்தைத் தேர்ந்தெடுக்கவும்'
          : 'Select month',
    );
    if (picked != null) {
      ref
          .read(selectedMonthProvider.notifier)
          .setMonth(DateTime(picked.year, picked.month, 1));
    }
  }
}
