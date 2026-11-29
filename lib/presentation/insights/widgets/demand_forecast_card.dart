import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';
import 'voice_explain_button.dart';

class DemandForecastCard extends ConsumerWidget {
  const DemandForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecastsAsync = ref.watch(demandForecastsProvider);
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
                    Icons.auto_graph_rounded,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.demandForecastCardTitle,
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        context.l10n.demandForecastCardSubtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                forecastsAsync.maybeWhen(
                  data: (items) {
                    if (items.isEmpty) return const SizedBox.shrink();
                    final speech = items
                        .take(3)
                        .map((f) => f.explanationFor(context.appLanguage))
                        .join('. ');
                    return VoiceExplainButton(
                      cardId: 'card_demand_forecast',
                      textToSpeak: speech,
                      tooltip: context.l10n.readAloud,
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            forecastsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text('Error: $err', style: TextStyle(color: semantics.error)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(child: Text(context.l10n.noForecastData)),
                  );
                }

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      if (i > 0) const Divider(height: 18),
                      _buildForecastItem(context, items[i]),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastItem(BuildContext context, ProductDemandForecast item) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final isTamil = context.appLanguage == AppLanguage.tamil;
    final p = item.product;
    final isUp = item.trendPercent >= 0;
    final trendColor = isUp ? semantics.success : semantics.error;
    final trendIcon = isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
    final trendSign = isUp ? '+' : '';

    String stockLeftStr;
    if (item.daysOfStockLeft >= 999.0) {
      stockLeftStr = isTamil ? '>90 நாட்கள் உள்ளன' : '>90 days left';
    } else if (item.daysOfStockLeft <= 0) {
      stockLeftStr = isTamil ? 'ஸ்டாக் இல்லை' : 'Out of stock';
    } else {
      stockLeftStr = isTamil
          ? '${item.daysOfStockLeft.toStringAsFixed(0)} நாள் ஸ்டாக்'
          : '${item.daysOfStockLeft.toStringAsFixed(0)}d stock left';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 2,
                children: [
                  Text(
                    p.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.isRising)
                    StatusChip.custom(
                      label: isTamil ? 'அதிகரிப்பு' : 'Rising',
                      icon: Icons.local_fire_department_rounded,
                      isCompact: true,
                      customBackgroundColor: context.semanticColors.warningContainer,
                      customForegroundColor: context.semanticColors.onWarningContainer,
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${context.l10n.currentStock}: ${p.stock.toInt()} ${context.formatUnit(p.unit)} • $stockLeftStr',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: item.daysOfStockLeft <= p.supplierDeliveryDays
                      ? semantics.error
                      : colors.onSurfaceVariant,
                  fontWeight: item.daysOfStockLeft <= p.supplierDeliveryDays
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${item.forecastUnits} ${context.formatUnit(p.unit)}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(trendIcon, size: 12, color: trendColor),
                const SizedBox(width: 2),
                Text(
                  '$trendSign${item.trendPercent.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: trendColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
