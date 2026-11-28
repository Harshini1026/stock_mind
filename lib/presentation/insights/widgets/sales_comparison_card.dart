import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class SalesComparisonCard extends ConsumerWidget {
  const SalesComparisonCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comparisonAsync = ref.watch(salesComparisonProvider);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceGreenContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.compare_arrows_rounded,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Sales Comparison',
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                comparisonAsync.maybeWhen(
                  data: (comp) {
                    final speech =
                        '${comp.todayVsYesterday.explanation} '
                        '${comp.thisWeekVsLastWeek.explanation} '
                        '${comp.thisMonthVsLastMonth.explanation}';
                    return VoiceExplainButton(
                      cardId: 'card_sales_comparison',
                      textToSpeak: speech,
                      tooltip: 'Explain sales comparison',
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            comparisonAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text('Error: $err', style: const TextStyle(color: AppColors.alertRed)),
              ),
              data: (comp) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      children: [
                        Expanded(
                          child: _buildTile(
                            title: 'Today',
                            sub: 'vs yesterday',
                            result: comp.todayVsYesterday,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTile(
                            title: 'This Week',
                            sub: 'vs last week',
                            result: comp.thisWeekVsLastWeek,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTile(
                            title: 'This Month',
                            sub: 'vs last month',
                            result: comp.thisMonthVsLastMonth,
                          ),
                        ),
                      ],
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

  Widget _buildTile({
    required String title,
    required String sub,
    required SalesComparisonResult result,
  }) {
    final isUp = result.isUp;
    final isNeutral = result.isNeutral;
    final color = isNeutral
        ? AppColors.textSecondary
        : (isUp ? AppColors.primaryGreen : AppColors.alertRed);

    final icon = isNeutral
        ? Icons.remove_rounded
        : (isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded);

    final pctStr = result.percentChange.abs().toStringAsFixed(1);
    final sign = isNeutral ? '' : (isUp ? '+' : '-');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCardAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatRupees(result.currentAmount),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  '$sign$pctStr%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
