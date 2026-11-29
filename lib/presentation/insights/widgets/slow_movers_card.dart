import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_display_formatters.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/discount_models.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';
import 'voice_explain_button.dart';

/// Redesigned Slow Movers Card:
/// - AppCard with clean surface and soft shadow
/// - IconBadge (timelapse)
/// - Locked capital header pill
/// - Product items with stock status chip, metrics row, and discount guidance
/// - VoiceExplainButton integration
class SlowMoversCard extends ConsumerWidget {
  const SlowMoversCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discountSummaryAsync = ref.watch(slowMoverDiscountsProvider);
    final analytics = ref.watch(analyticsServiceProvider);
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              IconBadge(
                icon: Icons.timelapse_rounded,
                color: semantics.warning,
                backgroundColor: semantics.warning.withValues(alpha: 0.14),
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
                      context.l10n.slowMoversCardTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.slowMoversCardSubtitle,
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
              discountSummaryAsync.maybeWhen(
                data: (summary) {
                  final speech = analytics
                      .localizedSlowMoversSectionExplanation(summary)
                      .forLanguage(context.appLanguage);
                  return VoiceExplainButton(
                    cardId: 'card_slow_movers',
                    textToSpeak: speech,
                    tooltip: context.l10n.readAloud,
                  );
                },
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),

          const SizedBox(height: 14),

          discountSummaryAsync.when(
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
                style: TextStyle(color: semantics.error),
              ),
            ),
            data: (summary) {
              final isTamil = context.appLanguage == AppLanguage.tamil;
              if (summary.items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18.0),
                  child: Center(
                    child: Text(
                      isTamil
                          ? 'அனைத்து பொருட்களும் சாதாரணமாக நகர்கின்றன. முடங்கிய ஸ்டாக் எதுவும் இல்லை.'
                          : 'All products moving normally. No dead stock identified.',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color:
                          colors.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '${summary.items.length} ${isTamil ? 'மெதுவாக நகரும் பொருட்கள்' : 'slow moving items'}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${isTamil ? 'முடங்கியது' : 'Locked'}: ${formatRupees(summary.totalValueLocked)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: semantics.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (int i = 0; i < summary.items.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Divider(
                          height: 1,
                          color: colors.outline.withValues(alpha: 0.15),
                        ),
                      ),
                    _buildSlowMoverItem(context, summary.items[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSlowMoverItem(BuildContext context, SlowMoverDiscount item) {
    final p = item.product;
    final isSafe = item.isSafe;
    final isTamil = context.appLanguage == AppLanguage.tamil;
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    final badgeColor = isSafe ? semantics.success : semantics.warning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                p.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                isSafe
                    ? (isTamil
                        ? 'பாதுகாப்பான 5% தள்ளுபடி'
                        : 'Safe 5% Discount')
                    : (isTamil ? 'தள்ளுபடி வேண்டாம்' : 'Unsafe Discount'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Text(
              '${isTamil ? 'ஸ்டாக்' : 'Stock'}: ${p.stock.toInt()} ${context.formatUnit(p.unit)} • ',
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              '${isTamil ? 'முடங்கியது' : 'Locked'}: ${formatRupees(item.stockValueLocked)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: badgeColor.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            item.explanationFor(context.appLanguage),
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurface,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
