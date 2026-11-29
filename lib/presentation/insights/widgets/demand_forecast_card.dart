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

/// Redesigned Demand Forecast Card:
/// - AppCard with clean surface and soft shadow
/// - IconBadge (auto_graph)
/// - Forecast items with trend indicators, days left, and rising status
/// - VoiceExplainButton integration
class DemandForecastCard extends ConsumerWidget {
  const DemandForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecastsAsync = ref.watch(demandForecastsProvider);
    final colors = Theme.of(context).colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              IconBadge(
                icon: Icons.auto_graph_rounded,
                color: colors.primary,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                size: 40,
                iconSize: 22,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.demandForecastCardTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.demandForecastCardSubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                'Error: $err',
                style: TextStyle(color: context.semanticColors.error),
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18.0),
                  child: Center(
                    child: Text(
                      context.l10n.noForecastData,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Divider(
                          height: 1,
                          color: colors.outline.withValues(alpha: 0.15),
                        ),
                      ),
                    _buildForecastItem(context, items[i]),
                  ],
                ],
              );
            },
          ),
        ],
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
    final trendIcon =
        isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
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
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.isRising)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: semantics.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 11,
                            color: semantics.warning,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            isTamil ? 'அதிகரிப்பு' : 'Rising',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: semantics.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${context.l10n.currentStock}: ${p.stock.toInt()} ${context.formatUnit(p.unit)} • $stockLeftStr',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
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
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${item.forecastUnits} ${context.formatUnit(p.unit)}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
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
                    fontWeight: FontWeight.w800,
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
