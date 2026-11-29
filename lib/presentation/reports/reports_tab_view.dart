import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../domain/services/metrics_service.dart';
import '../common/common.dart';
import '../shell/app_shell.dart';
import 'reports_providers.dart';
import 'widgets/daily_report_card.dart';
import 'widgets/expenses_list_card.dart';
import 'widgets/monthly_report_card.dart';

/// Redesigned Reports Tab View:
/// - Daily and Monthly pill toggle
/// - Daily: Today, Yesterday chips + calendar chip for picking a date
/// - Monthly: Rounded month selector with previous/next arrows
/// - Embeds DailyReportCard or MonthlyReportCard
/// - Embeds ExpensesListCard
class ReportsTabView extends ConsumerWidget {
  const ReportsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodType = ref.watch(reportPeriodTypeProvider);
    final dailySelection = ref.watch(dailyPeriodSelectionProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final selectedDailyDate = ref.watch(selectedDailyDateProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;

    final isToday = dailySelection == DailyPeriodSelection.today;
    final now = DateTime.now();
    final isCustomDate = selectedDailyDate.day != now.day &&
        selectedDailyDate.day != now.subtract(const Duration(days: 1)).day;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async {
        ref.invalidate(allProductsStreamProvider);
        ref.invalidate(allSalesStreamProvider);
        ref.invalidate(allSaleItemsStreamProvider);
        ref.invalidate(allExpensesStreamProvider);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          kNavBarBottomPadding + 24,
        ),
        children: [
          // 1. TOP PRIMARY PERIOD TOGGLE: Daily | Monthly Pill Container
          Container(
            height: 42,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: colors.outline.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: PressableScale(
                    onTap: () {
                      ref
                          .read(reportPeriodTypeProvider.notifier)
                          .select(ReportPeriodType.daily);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: periodType == ReportPeriodType.daily
                            ? colors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        l10n.dailyReport,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: periodType == ReportPeriodType.daily
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: periodType == ReportPeriodType.daily
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PressableScale(
                    onTap: () {
                      ref
                          .read(reportPeriodTypeProvider.notifier)
                          .select(ReportPeriodType.monthly);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: periodType == ReportPeriodType.monthly
                            ? colors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        l10n.monthlyReport,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: periodType == ReportPeriodType.monthly
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: periodType == ReportPeriodType.monthly
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2. SUB-PERIOD CONTROLS (Daily: Today / Yesterday / Calendar; Monthly: < Month >)
          if (periodType == ReportPeriodType.daily) ...[
            Row(
              children: [
                _SubPeriodPill(
                  label: l10n.today,
                  isSelected: isToday && !isCustomDate,
                  onTap: () {
                    ref
                        .read(dailyPeriodSelectionProvider.notifier)
                        .select(DailyPeriodSelection.today);
                  },
                ),
                const SizedBox(width: 8),
                _SubPeriodPill(
                  label: l10n.yesterday,
                  isSelected: !isToday && !isCustomDate,
                  onTap: () {
                    ref
                        .read(dailyPeriodSelectionProvider.notifier)
                        .select(DailyPeriodSelection.yesterday);
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PressableScale(
                    onTap: () => _showDatePicker(context, ref, selectedDailyDate),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isCustomDate
                            ? colors.primary
                            : colors.surfaceContainerHighest.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: isCustomDate
                              ? colors.primary
                              : colors.outline.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: isCustomDate ? colors.onPrimary : colors.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              AppDateFormatter.formatDate(
                                selectedDailyDate,
                                language: l10n.language,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isCustomDate
                                    ? colors.onPrimary
                                    : colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Monthly selector row: < Month Year >
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(
                  color: colors.outline.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleIconButton(
                    icon: Icons.chevron_left_rounded,
                    size: 34,
                    iconSize: 20,
                    backgroundColor: Colors.transparent,
                    onTap: () =>
                        ref.read(selectedMonthProvider.notifier).previousMonth(),
                  ),
                  InkWell(
                    onTap: () => _showMonthPicker(context, ref, selectedMonth),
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
                            Icons.calendar_month_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppDateFormatter.formatMonthYear(
                              selectedMonth,
                              language: l10n.language,
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.chevron_right_rounded,
                    size: 34,
                    iconSize: 20,
                    backgroundColor: Colors.transparent,
                    onTap: () =>
                        ref.read(selectedMonthProvider.notifier).nextMonth(),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // 3. REPORT CARD CONTENT (Daily or Monthly)
          if (periodType == ReportPeriodType.daily)
            ref.watch(dailyReportProvider).when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(36.0),
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('Error: $err'),
                  ),
                  data: (report) => DailyReportCard(report: report),
                )
          else
            ref.watch(monthlyReportProvider).when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(36.0),
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('Error: $err'),
                  ),
                  data: (report) => MonthlyReportCard(report: report),
                ),

          const SizedBox(height: 16),

          // 4. EXPENSES LIST CARD
          const ExpensesListCard(),
        ],
      ),
    );
  }

  Future<void> _showDatePicker(
    BuildContext context,
    WidgetRef ref,
    DateTime current,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 2, 1, 1),
      lastDate: now,
    );
    if (picked != null) {
      ref
          .read(dailyPeriodSelectionProvider.notifier)
          .select(DailyPeriodSelection.today);
    }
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

class _SubPeriodPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SubPeriodPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary
              : colors.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: isSelected
                ? colors.primary
                : colors.outline.withValues(alpha: 0.18),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }
}
