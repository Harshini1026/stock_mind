import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/analytics_models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class DemandForecastCard extends ConsumerWidget {
  const DemandForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecastsAsync = ref.watch(demandForecastsProvider);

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
                    Icons.auto_graph_rounded,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next-Week Demand Forecast',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        'Top 6 products by anticipated sales',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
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
                        .map((f) => f.explanation)
                        .join('. ');
                    return VoiceExplainButton(
                      cardId: 'card_demand_forecast',
                      textToSpeak: speech,
                      tooltip: 'Explain demand forecast',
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
                child: Text('Error: $err', style: const TextStyle(color: AppColors.alertRed)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(child: Text('No forecast data available.')),
                  );
                }

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      if (i > 0) const Divider(height: 18),
                      _buildForecastItem(items[i]),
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

  Widget _buildForecastItem(ProductDemandForecast item) {
    final p = item.product;
    final isUp = item.trendPercent >= 0;
    final trendColor = isUp ? AppColors.primaryGreen : AppColors.alertRed;
    final trendIcon = isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
    final trendSign = isUp ? '+' : '';

    String stockLeftStr;
    if (item.daysOfStockLeft >= 999.0) {
      stockLeftStr = '>90 days left';
    } else if (item.daysOfStockLeft <= 0) {
      stockLeftStr = 'Out of stock';
    } else {
      stockLeftStr = '${item.daysOfStockLeft.toStringAsFixed(0)}d stock left';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (item.isRising) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.orange.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_fire_department_rounded, size: 12, color: Colors.deepOrange),
                          const SizedBox(width: 2),
                          Text(
                            'Rising',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'Current: ${p.stock.toInt()} ${p.unit} • $stockLeftStr',
                style: AppTextStyles.bodySmall.copyWith(
                  color: item.daysOfStockLeft <= p.supplierDeliveryDays
                      ? AppColors.alertRed
                      : AppColors.textSecondary,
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
              '${item.forecastUnits} ${p.unit}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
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
