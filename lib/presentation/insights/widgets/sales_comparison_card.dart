import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class SalesComparisonCard extends ConsumerWidget {
  const SalesComparisonCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comparisonAsync = ref.watch(salesComparisonProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
      ),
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
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.compare_arrows_rounded,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.l10n.salesComparisonCardTitle,
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                comparisonAsync.maybeWhen(
                  data: (comp) {
                    final speech =
                        '${comp.todayVsYesterday.explanationFor(context.appLanguage)} '
                        '${comp.thisWeekVsLastWeek.explanationFor(context.appLanguage)} '
                        '${comp.thisMonthVsLastMonth.explanationFor(context.appLanguage)}';
                    return VoiceExplainButton(
                      cardId: 'card_sales_comparison',
                      textToSpeak: speech,
                      tooltip: context.l10n.readAloud,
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
                child: Text('Error: $err', style: TextStyle(color: semantics.error)),
              ),
              data: (comp) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      children: [
                        Expanded(
                          child: _buildTile(
                            context: context,
                            title: context.l10n.today,
                            sub: context.l10n.vsYesterday,
                            result: comp.todayVsYesterday,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTile(
                            context: context,
                            title: context.l10n.thisWeek,
                            sub: context.l10n.vsLastWeek,
                            result: comp.thisWeekVsLastWeek,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTile(
                            context: context,
                            title: context.l10n.thisMonth,
                            sub: context.l10n.vsLastMonth,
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
    required BuildContext context,
    required String title,
    required String sub,
    required SalesComparisonResult result,
  }) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isUp = result.isUp;
    final isNeutral = result.isNeutral;
    final color = isNeutral
        ? colors.onSurfaceVariant
        : (isUp ? semantics.success : semantics.error);

    final icon = isNeutral
        ? Icons.remove_rounded
        : (isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded);

    final pctStr = result.percentChange.abs().toStringAsFixed(1);
    final sign = isNeutral ? '' : (isUp ? '+' : '-');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? colors.surfaceContainerHigh : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatRupees(result.currentAmount),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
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
            style: TextStyle(
              fontSize: 10,
              color: colors.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
