import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_date_formatter.dart';
import '../../../core/l10n/app_display_formatters.dart';
import '../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/providers.dart';
import '../../../domain/services/metrics_service.dart';
import '../../common/common.dart';

/// Shows a modal bottom sheet displaying full line items and financial breakdown for a [Sale].
void showSaleDetailSheet(BuildContext context, WidgetRef ref, Sale sale) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SaleDetailSheet(sale: sale),
  );
}

class _SaleDetailSheet extends ConsumerWidget {
  final Sale sale;

  const _SaleDetailSheet({required this.sale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final lang = context.appLanguage;
    final isDark = theme.brightness == Brightness.dark;

    final isVoice = sale.source == 'voice';
    final salesRepo = ref.watch(salesRepositoryProvider);
    final productsMap = {
      for (final p in ref.watch(allProductsStreamProvider).value ?? <Product>[])
        p.id: p,
    };

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Header Row
              Row(
                children: [
                  IconBadge(
                    icon: isVoice
                        ? Icons.mic_rounded
                        : Icons.receipt_long_rounded,
                    backgroundColor: isVoice
                        ? colors.primaryContainer.withValues(alpha: 0.6)
                        : colors.surfaceContainerHigh,
                    color: isVoice ? colors.primary : colors.onSurfaceVariant,
                    size: 42,
                    iconSize: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.saleDetailsTitle(sale.id),
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          AppDateFormatter.formatDateTime(
                            sale.createdAt,
                            language: lang,
                          ),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.close_rounded,
                    size: 36,
                    iconSize: 18,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Metadata Chips: Payment Mode & Source
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(
                    icon: sale.paymentMode.toLowerCase() == 'upi'
                        ? Icons.qr_code_rounded
                        : Icons.payments_rounded,
                    label:
                        '${l10n.paymentMode}: ${l10n.formatPaymentMode(sale.paymentMode)}',
                    backgroundColor: colors.surfaceContainerLow,
                  ),
                  _InfoChip(
                    icon: isVoice
                        ? Icons.record_voice_over_rounded
                        : Icons.edit_note_rounded,
                    label:
                        '${l10n.sourceLabel}: ${isVoice ? l10n.sourceVoice : l10n.sourceManual}',
                    backgroundColor: colors.surfaceContainerLow,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Text(
                l10n.itemsLabel,
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),

              // Line Items FutureBuilder
              Flexible(
                child: FutureBuilder<List<SaleItem>>(
                  future: salesRepo.getItemsForSale(sale.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Center(
                          child: Text(
                            l10n.noTransactionsYet,
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                      );
                    }

                    double totalProfit = 0.0;
                    for (final item in items) {
                      totalProfit +=
                          item.quantity * (item.unitPrice - item.unitCost);
                    }

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: items.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              color: colors.outline.withValues(
                                alpha: isDark ? 0.2 : 0.3,
                              ),
                            ),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              final product = productsMap[item.productId];
                              final productName =
                                  product?.name ?? 'Item #${item.productId}';
                              final unitName =
                                  context.formatUnit(product?.unit ?? 'packet');
                              final qtyDisplay =
                                  '${item.quantity.toStringAsFixed(item.quantity == item.quantity.roundToDouble() ? 0 : 1)} $unitName';
                              final lineTotal = item.quantity * item.unitPrice;

                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            productName,
                                            style: AppTextStyles.bodyMedium
                                                .copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$qtyDisplay × ₹${item.unitPrice.toStringAsFixed(0)}',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      formatRupees(lineTotal),
                                      style:
                                          AppTextStyles.titleMedium.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Summary Totals
                        AppCard(
                          padding: const EdgeInsets.all(14),
                          color: colors.surfaceContainerLow,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    l10n.totalRevenue,
                                    style: AppTextStyles.titleSmall.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    formatRupees(sale.totalAmount),
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if (totalProfit > 0) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      l10n.statEstimatedProfit,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: semantics.success,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '+${formatRupees(totalProfit)}',
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: semantics.success,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colors.outline.withValues(alpha: isDark ? 0.2 : 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
