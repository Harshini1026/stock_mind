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

class SlowMoversCard extends ConsumerWidget {
  const SlowMoversCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discountSummaryAsync = ref.watch(slowMoverDiscountsProvider);
    final analytics = ref.watch(analyticsServiceProvider);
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
                    color: semantics.warningContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.timelapse_rounded,
                    color: semantics.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.slowMoversCardTitle,
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        context.l10n.slowMoversCardSubtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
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
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text('Error: $err', style: TextStyle(color: semantics.error)),
              ),
              data: (summary) {
                final isTamil = context.appLanguage == AppLanguage.tamil;
                if (summary.items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(
                      child: Text(
                        isTamil
                            ? 'அனைத்து பொருட்களும் சாதாரணமாக நகர்கின்றன. முடங்கிய ஸ்டாக் எதுவும் இல்லை.'
                            : 'All products moving normally. No dead stock identified.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            '${summary.items.length} ${isTamil ? 'மெதுவாக நகரும் பொருட்கள்' : 'slow moving items'}',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${isTamil ? 'முடங்கியது' : 'Locked'}: ${formatRupees(summary.totalValueLocked)}',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.bold,
                              color: semantics.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (int i = 0; i < summary.items.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      _buildSlowMoverItem(context, summary.items[i]),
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

  Widget _buildSlowMoverItem(BuildContext context, SlowMoverDiscount item) {
    final p = item.product;
    final isSafe = item.isSafe;
    final isTamil = context.appLanguage == AppLanguage.tamil;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              p.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            isSafe
                ? StatusChip.ok(
                    label: isTamil ? 'பாதுகாப்பான 5% தள்ளுபடி' : 'Safe 5% Discount',
                    isCompact: true,
                  )
                : StatusChip.lowStock(
                    label: isTamil ? 'தள்ளுபடி வேண்டாம்' : 'Unsafe Discount',
                    isCompact: true,
                  ),
          ],
        ),
        const SizedBox(height: 6),
        // Metrics row: Stock, Locked
        Wrap(
          spacing: 4,
          runSpacing: 2,
          children: [
            Text(
              '${isTamil ? 'ஸ்டாக்' : 'Stock'}: ${p.stock.toInt()} ${context.formatUnit(p.unit)} • ',
              style: AppTextStyles.bodySmall,
            ),
            Text(
              '${isTamil ? 'முடங்கியது' : 'Locked'}: ${formatRupees(item.stockValueLocked)}',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Discount Analysis Text (Localized)
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSafe
                  ? context.semanticColors.success.withValues(alpha: 0.3)
                  : context.semanticColors.warning.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            item.explanationFor(context.appLanguage),
            style: TextStyle(
              fontSize: 12,
              color: isSafe
                  ? Theme.of(context).colorScheme.onSurface
                  : context.semanticColors.onWarningContainer,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
