import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/billing/cart_models.dart';
import '../../domain/voice/voice.dart';
import '../shell/app_shell.dart';

class BillReceiptScreen extends ConsumerStatefulWidget {
  final BillCheckoutResult result;

  const BillReceiptScreen({super.key, required this.result});

  @override
  ConsumerState<BillReceiptScreen> createState() => _BillReceiptScreenState();
}

class _BillReceiptScreenState extends ConsumerState<BillReceiptScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _speakConfirmation();
    });
  }

  void _speakConfirmation() {
    final tts = ref.read(speechOutputServiceProvider);
    final assistantState = ref.read(assistantNotifierProvider);
    if (!assistantState.isMuted) {
      final totalRounded = widget.result.totalAmount.toInt();
      final lang = ref.read(appLanguageProvider);
      final speechText = UiStrings.billReadySpeech(totalRounded);
      final spoken = speechText.forSpeech(
        lang,
        hasTamilVoice: assistantState.hasTamilVoice,
      );
      final localeCode = (lang == AppLanguage.tamil) ? 'ta-IN' : 'en-IN';
      tts.speak(spoken, languageCode: localeCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final now = DateTime.now();
    final lang = context.appLanguage;
    final formattedTime = AppDateFormatter.formatDateTime(now, language: lang);
    final shopProfile = ref.watch(shopProfileProvider);

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.receiptTitle,
          style: AppTextStyles.titleMedium,
        ),
        automaticallyImplyLeading: false,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Success Badge
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: semantics.successContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: semantics.success,
                    size: 44,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  context.l10n.billSuccess,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              Center(
                child: Text(
                  '${context.l10n.salePrefix}${result.saleId} • $formattedTime',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Receipt Container
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colors.outline.withValues(alpha: 0.3),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header line
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          shopProfile.getShopName(lang),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            context.l10n.formatPaymentMode(result.paymentMode),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(
                      height: 24,
                      color: colors.outline.withValues(alpha: 0.2),
                    ),

                    // Items list
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Item & Stock After',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'Qty x Price',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'Total',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    ...result.items.map((item) {
                      final newStock =
                          result.newStockMap[item.product.id] ?? 0.0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  Text(
                                    'Stock: ${newStock.toStringAsFixed(newStock % 1 == 0 ? 0 : 1)} ${item.product.unit}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color:
                                          newStock <= item.product.safetyStock
                                          ? semantics.error
                                          : colors.onSurfaceVariant,
                                      fontWeight:
                                          newStock <= item.product.safetyStock
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                '${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} x ₹${item.unitPrice.toStringAsFixed(0)}',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                formatRupees(item.lineTotal),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    Divider(
                      height: 24,
                      color: colors.outline.withValues(alpha: 0.2),
                    ),

                    // Total & Profit
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.netTotal,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          formatRupees(result.totalAmount),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.statEstimatedProfit,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '+${formatRupees(result.estimatedProfit)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: semantics.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        // Switch tab to Home
                        ref.read(selectedTabProvider.notifier).setTab(0);
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      icon: const Icon(Icons.home_rounded),
                      label: Text(context.l10n.navHome),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // Pop back to Billing screen for a new bill
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: Text(context.l10n.newSale),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
