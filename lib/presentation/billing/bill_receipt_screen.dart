import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/billing/cart_models.dart';
import '../../domain/voice/voice.dart';
import '../common/common.dart';
import '../shell/app_shell.dart';

/// Redesigned Bill Receipt Screen (Section 5):
/// - Gradient hero with animated check circle (scale and fade, plays once, controller disposed)
/// - "Bill ready" title, bill number (salePrefix), date/time via AppDateFormatter, payment mode chip
/// - White receipt card with dashed divider, line items with LabelValueRow, grand total, and "Estimated profit" chip
/// - "Updated stock" card with sold products, new stock, progress bar vs safety stock, red chip if low
/// - Bottom buttons: "New bill" and "Back to home"
/// - Spoken confirmation retained; dismiss/back does not repeat sale.
class BillReceiptScreen extends ConsumerStatefulWidget {
  final BillCheckoutResult result;

  const BillReceiptScreen({super.key, required this.result});

  @override
  ConsumerState<BillReceiptScreen> createState() => _BillReceiptScreenState();
}

class _BillReceiptScreenState extends ConsumerState<BillReceiptScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeOutBack,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.easeIn,
    );

    _checkController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _speakConfirmation();
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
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

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'staples':
      case 'pulses':
        return Icons.grain_rounded;
      case 'oils':
        return Icons.water_drop_rounded;
      case 'beverages':
        return Icons.emoji_food_beverage_rounded;
      case 'snacks':
        return Icons.bakery_dining_rounded;
      case 'dairy':
        return Icons.egg_rounded;
      case 'personal care':
        return Icons.spa_rounded;
      case 'household care':
        return Icons.cleaning_services_rounded;
      case 'spices':
        return Icons.soup_kitchen_rounded;
      case 'instant food':
        return Icons.ramen_dining_rounded;
      default:
        return Icons.storefront_rounded;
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
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.surface,
      body: CustomScrollView(
        slivers: [
          // Gradient Hero Header with Animated Check Circle
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                gradient: HeroGradient.of(context),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    children: [
                      // Top Row: shop name and close icon button
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shopProfile.getShopName(lang),
                              style: AppTextStyles.titleSmall.copyWith(
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          CircleIconButton(
                            icon: Icons.close_rounded,
                            iconColor: Colors.white,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            size: 36,
                            iconSize: 18,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Animated Checkmark Circle
                      ScaleTransition(
                        scale: _scaleAnimation,
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: semantics.successContainer.withValues(
                                alpha: 0.35,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: semantics.success.withValues(alpha: 0.6),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: semantics.success.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 18,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.check_circle_rounded,
                                color: semantics.success,
                                size: 54,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // "Bill ready" Title
                      Text(
                        context.l10n.billReady,
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),

                      // Sale prefix & date/time
                      Text(
                        '${context.l10n.salePrefix}${result.saleId} • $formattedTime',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // Payment Mode Chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              result.paymentMode.toLowerCase() == 'upi'
                                  ? Icons.qr_code_rounded
                                  : Icons.payments_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              context.l10n.formatPaymentMode(
                                result.paymentMode,
                              ),
                              style: AppTextStyles.labelMedium.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Content Sliver: Receipt Card, Updated Stock Card, and Action Buttons
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.paddingOf(context).bottom + 28,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // White Receipt Card
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          IconBadge(
                            icon: Icons.receipt_long_rounded,
                            backgroundColor: colors.primaryContainer.withValues(
                              alpha: 0.6,
                            ),
                            color: colors.primary,
                            size: 34,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shopProfile.getShopName(lang),
                                  style: AppTextStyles.titleSmall.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colors.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  context.l10n.itemsCount(result.items.length),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Dashed Divider
                      _DashedDivider(
                        color: colors.outline.withValues(
                          alpha: isDark ? 0.3 : 0.4,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Line Items List
                      ...result.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.product.name,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurface,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              LabelValueRow(
                                padding: const EdgeInsets.only(
                                  top: 2,
                                  bottom: 4,
                                ),
                                label:
                                    '${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.product.unit} × ₹${item.unitPrice.toStringAsFixed(0)}',
                                value: formatRupees(item.lineTotal),
                                valueStyle: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 8),
                      // Dashed Divider before totals
                      _DashedDivider(
                        color: colors.outline.withValues(
                          alpha: isDark ? 0.3 : 0.4,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Grand Total Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              context.l10n.netTotal,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatRupees(result.totalAmount),
                              style: AppTextStyles.headlineSmall.copyWith(
                                fontWeight: FontWeight.w900,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Estimated Profit Chip
                      if (result.estimatedProfit > 0) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: semantics.successContainer.withValues(
                                alpha: 0.5,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: semantics.success.withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.trending_up_rounded,
                                  size: 16,
                                  color: semantics.success,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${context.l10n.statEstimatedProfit}: +${formatRupees(result.estimatedProfit)}',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: semantics.success,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Updated Stock Card
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconBadge(
                            icon: Icons.inventory_2_rounded,
                            backgroundColor: colors.primaryContainer.withValues(
                              alpha: 0.6,
                            ),
                            color: colors.primary,
                            size: 34,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.l10n.updatedStock,
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      ...result.items.map((item) {
                        final newStock =
                            result.newStockMap[item.product.id] ?? 0.0;
                        final safetyStock = item.product.safetyStock;
                        final isLow = newStock <= safetyStock;
                        final progress = safetyStock > 0
                            ? (newStock / (safetyStock * 2)).clamp(0.0, 1.0)
                            : (newStock > 0 ? 1.0 : 0.0);
                        final barColor = isLow
                            ? semantics.error
                            : (newStock <= safetyStock * 1.5
                                ? semantics.warning
                                : semantics.success);

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  IconBadge(
                                    icon: _categoryIcon(item.product.category),
                                    size: 30,
                                    iconSize: 15,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.product.name,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurface,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${newStock.toStringAsFixed(newStock % 1 == 0 ? 0 : 1)} ${item.product.unit}',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isLow
                                          ? semantics.error
                                          : colors.onSurface,
                                    ),
                                  ),
                                  if (isLow) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: semantics.errorContainer
                                            .withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: semantics.error.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        context.l10n.lowStockFilter,
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: semantics.error,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 10,
                                            ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 4,
                                  backgroundColor:
                                      colors.surfaceContainerHighest,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(barColor),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Bottom Buttons: "New bill" and "Back to home"
                Row(
                  children: [
                    // Back to home button (Secondary outlined)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          ref.read(selectedTabProvider.notifier).setTab(0);
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                        },
                        icon: const Icon(Icons.home_rounded, size: 20),
                        label: Text(
                          context.l10n.backToHome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(
                            color: colors.outline.withValues(alpha: 0.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // New bill button (Primary gradient/pill)
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: HeroGradient.of(context),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: colors.primary.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          icon: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                          label: Text(
                            context.l10n.newBillButton,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple clean dashed divider
class _DashedDivider extends StatelessWidget {
  final Color color;

  const _DashedDivider({
    this.color = const Color(0x33000000),
  });

  @override
  Widget build(BuildContext context) {
    const double dashWidth = 5.0;
    const double dashSpace = 4.0;
    const double height = 1.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        if (boxWidth <= 0 || !boxWidth.isFinite) {
          return Divider(height: height, color: color);
        }
        final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
        if (dashCount <= 0) {
          return Divider(height: height, color: color);
        }
        return SizedBox(
          width: boxWidth,
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(dashCount, (_) {
              return SizedBox(
                width: dashWidth,
                height: height,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: color),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
