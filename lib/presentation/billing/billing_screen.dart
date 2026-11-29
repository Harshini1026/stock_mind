import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_display_formatters.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/assistant/nlp/multi_item_parser.dart';
import '../../domain/services/metrics_service.dart';
import '../common/common.dart';
import 'bill_receipt_screen.dart';
import 'cart_notifier.dart';
import 'widgets/voice_item_entry_sheet.dart';

/// Redesigned Billing Screen (D7):
/// 1) Hero Header: gradient with back button, "New Bill", live summary ("3 items" + total),
///    embedded search field + circular voice button
/// 2) Horizontally scrollable category pills
/// 3) 2-column product grid with Category IconBadge, product name, bold price, stock chip,
///    tap to add with scale, navy quantity pill stepper when in cart, out-of-stock disabled state
/// 4) Sticky checkout bar at bottom (above safe area) that smoothly slides in/out
/// 5) Review bill cart modal sheet + confirmation dialog
class BillingScreen extends ConsumerStatefulWidget {
  final List<ParsedBillItem>? initialItems;

  const BillingScreen({super.key, this.initialItems});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'all';

  static const List<String> _categories = [
    'all',
    'Staples',
    'Oils',
    'Pulses',
    'Beverages',
    'Snacks',
    'Dairy',
    'Personal Care',
    'Household Care',
    'Spices',
    'Instant Food',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyInitialItems();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyInitialItems() {
    if (widget.initialItems == null || widget.initialItems!.isEmpty) return;
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    final cartNotifier = ref.read(cartNotifierProvider.notifier);
    String? stockError;
    int added = 0;

    for (final item in widget.initialItems!) {
      if (item.hasResolvedProduct) {
        try {
          cartNotifier.addItem(item.product!, quantity: item.quantity);
          added++;
        } catch (e) {
          stockError = e.toString().replaceFirst('Bad state: ', '');
        }
      }
    }

    if (stockError != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(stockError), backgroundColor: semantics.error),
      );
    } else if (added > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.appLanguage == AppLanguage.tamil
                ? '$added பொருட்கள் பில்லில் சேர்க்கப்பட்டன!'
                : '$added items prefilled into bill!',
          ),
          backgroundColor: colors.primary,
        ),
      );
    }
  }

  List<Product> _filterProducts(List<Product> products) {
    return products.where((p) {
      if (_selectedCategory != 'all' &&
          p.category.toLowerCase() != _selectedCategory.toLowerCase()) {
        return false;
      }
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.aliases.toLowerCase().contains(q);
    }).toList();
  }

  void _showCartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CartSheet(
        onConfirmBill: () {
          Navigator.pop(ctx);
          _showConfirmationDialog();
        },
      ),
    );
  }

  void _showConfirmationDialog() {
    final cartState = ref.read(cartNotifierProvider);
    final l10n = context.l10n;
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    bool isCheckingOut = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            title: Text(
              l10n.confirmBill,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelValueRow(
                  label: l10n.itemsLabel,
                  value: l10n.itemsCount(cartState.itemCount),
                ),
                LabelValueRow(
                  label: l10n.paymentMode,
                  value: l10n.formatPaymentMode(cartState.paymentMode),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.netTotal,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      formatRupees(cartState.totalAmount),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isCheckingOut ? null : () => Navigator.pop(dialogCtx),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                onPressed: isCheckingOut
                    ? null
                    : () async {
                        setDialogState(() => isCheckingOut = true);
                        try {
                          final result = await ref
                              .read(cartNotifierProvider.notifier)
                              .checkout(source: 'manual');
                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx);
                          }
                          if (context.mounted) {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BillReceiptScreen(result: result),
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isCheckingOut = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.toString().replaceFirst('Bad state: ', ''),
                                ),
                                backgroundColor: semantics.error,
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: isCheckingOut
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(l10n.confirmBill),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final productsAsync = ref.watch(allProductsStreamProvider);
    final cartState = ref.watch(cartNotifierProvider);
    final cartNotifier = ref.read(cartNotifierProvider.notifier);
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // 1. GRADIENT HERO HEADER WITH EMBEDDED SEARCH & VOICE BUTTON
              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: HeroGradient.of(context),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppRadii.hero),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    topPadding + 8,
                    16,
                    18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Back button, Title & Live Running Total
                      Row(
                        children: [
                          CircleIconButton(
                            icon: Icons.arrow_back_rounded,
                            size: 38,
                            iconSize: 20,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            iconColor: Colors.white,
                            onTap: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.newBillButton,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  cartState.isEmpty
                                      ? l10n.cartEmpty
                                      : '${l10n.itemsCount(cartState.itemCount)} • ${formatRupees(cartState.totalAmount)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (!cartState.isEmpty)
                            CircleIconButton(
                              icon: Icons.delete_sweep_rounded,
                              size: 36,
                              iconSize: 18,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.16),
                              iconColor: const Color(0xFFFCA5A5),
                              tooltip: l10n.clearCart,
                              onTap: () {
                                cartNotifier.clear();
                              },
                            ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Embedded Rounded Search Field with Circular Voice Button
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.10),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              color: AppColors.navy.withValues(alpha: 0.6),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                style: const TextStyle(
                                  color: AppColors.navy,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                onChanged: (val) {
                                  setState(() => _searchQuery = val);
                                },
                                decoration: InputDecoration(
                                  hintText: l10n.searchProductOrName,
                                  hintStyle: TextStyle(
                                    color: AppColors.navy.withValues(alpha: 0.45),
                                    fontSize: 13.5,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                color: AppColors.navy.withValues(alpha: 0.6),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              ),
                            const SizedBox(width: 4),
                            // Circular Voice Button inside Search Field
                            productsAsync.maybeWhen(
                              data: (prods) => CircleIconButton(
                                icon: Icons.mic_rounded,
                                size: 34,
                                iconSize: 18,
                                backgroundColor: AppColors.navy,
                                iconColor: Colors.white,
                                tooltip: 'Voice Entry',
                                onTap: () =>
                                    VoiceItemEntrySheet.show(context, prods),
                              ),
                              orElse: () => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. HORIZONTALLY SCROLLABLE CATEGORY PILL CHIPS
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 8),
                  child: SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _categories.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = _categories[index];
                        final isSelected = _selectedCategory == cat;
                        final label = cat == 'all'
                            ? l10n.filterAll
                            : context.formatCategory(cat);

                        return PressableScale(
                          onTap: () => setState(() => _selectedCategory = cat),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colors.primary
                                  : colors.surfaceContainerHighest
                                      .withValues(alpha: 0.45),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                              border: Border.all(
                                color: isSelected
                                    ? colors.primary
                                    : colors.outline.withValues(alpha: 0.18),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected
                                    ? colors.onPrimary
                                    : colors.onSurface,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

              // 3. 2-COLUMN PRODUCT GRID
              productsAsync.when(
                loading: () => SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.88,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Container(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest
                              .withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(AppRadii.card),
                        ),
                      ),
                      childCount: 6,
                    ),
                  ),
                ),
                error: (err, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Center(child: Text('Error: $err')),
                  ),
                ),
                data: (products) {
                  final filtered = _filterProducts(products);

                  if (filtered.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 48),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: colors.onSurfaceVariant
                                    .withValues(alpha: 0.4),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.noProductsMatch,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.82,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = filtered[index];
                          final cartItem = cartState.items[product.id];
                          final inCartQty = cartItem?.quantity ?? 0.0;

                          return _BillingProductCard(
                            product: product,
                            inCartQuantity: inCartQty,
                            onAdd: () {
                              try {
                                cartNotifier.addItem(product, quantity: 1.0);
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.onlyStockLeft(
                                        product.name,
                                        product.stock.toInt(),
                                        context.formatUnit(product.unit),
                                      ),
                                    ),
                                    backgroundColor: semantics.warning,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            onIncrease: () {
                              try {
                                cartNotifier.increase(product);
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.onlyStockLeft(
                                        product.name,
                                        product.stock.toInt(),
                                        context.formatUnit(product.unit),
                                      ),
                                    ),
                                    backgroundColor: semantics.warning,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            onDecrease: () {
                              cartNotifier.decrease(product);
                            },
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          // 4. STICKY CHECKOUT BAR (SLIDES IN / OUT)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOutCubic,
              offset: cartState.isEmpty ? const Offset(0, 1.2) : Offset.zero,
              child: _StickyCheckoutBar(
                cartState: cartState,
                onReviewBill: () => _showCartSheet(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2-Column Product Card
class _BillingProductCard extends StatelessWidget {
  final Product product;
  final double inCartQuantity;
  final VoidCallback onAdd;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  const _BillingProductCard({
    required this.product,
    required this.inCartQuantity,
    required this.onAdd,
    required this.onIncrease,
    required this.onDecrease,
  });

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
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final isOutOfStock = product.stock <= 0;
    final isLowStock =
        product.stock > 0 && product.stock <= product.safetyStock;
    final inCart = inCartQuantity > 0;

    return Opacity(
      opacity: isOutOfStock ? 0.55 : 1.0,
      child: AppCard(
        padding: const EdgeInsets.all(12),
        onTap: isOutOfStock || inCart ? null : onAdd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top: Category Icon Badge & Stock Chip
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconBadge(
                  icon: _categoryIcon(product.category),
                  size: 32,
                  iconSize: 17,
                  radius: 9,
                  color: colors.primary,
                  backgroundColor: colors.primary.withValues(alpha: 0.12),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isOutOfStock
                        ? semantics.error.withValues(alpha: 0.12)
                        : (isLowStock
                            ? semantics.warning.withValues(alpha: 0.14)
                            : colors.surfaceContainerHighest
                                .withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    isOutOfStock
                        ? l10n.statusOutOfStock
                        : '${product.stock.toInt()} ${context.formatUnit(product.unit)}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: isOutOfStock
                          ? semantics.error
                          : (isLowStock
                              ? semantics.warning
                              : colors.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // Middle: Product Name
            Expanded(
              child: Text(
                product.name,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(height: 4),

            // Bottom: Price & Stepper / Add button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    formatRupees(product.sellingPrice),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: isOutOfStock
                          ? colors.onSurfaceVariant
                          : colors.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (inCart)
                  Container(
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: onDecrease,
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.remove_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '${inCartQuantity.toInt()}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: onIncrease,
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  PressableScale(
                    onTap: isOutOfStock ? null : onAdd,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isOutOfStock
                            ? colors.surfaceContainerHighest
                            : colors.primary,
                        shape: BoxShape.circle,
                        boxShadow: isOutOfStock
                            ? null
                            : [
                                BoxShadow(
                                  color: colors.primary.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.add_rounded,
                        size: 20,
                        color: isOutOfStock
                            ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                            : Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Sticky Checkout Bar fixed at the bottom
class _StickyCheckoutBar extends StatelessWidget {
  final CartState cartState;
  final VoidCallback onReviewBill;

  const _StickyCheckoutBar({
    required this.cartState,
    required this.onReviewBill,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(18, 12, 18, bottomPadding + 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: N items & Grand Total
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.itemsCount(cartState.itemCount),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatRupees(cartState.totalAmount),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: colors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          // Right: "Review bill" Primary Pill Button
          PressableScale(
            onTap: onReviewBill,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: HeroGradient.of(context),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.reviewBill,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cart Sheet Modal (Section 3)
class _CartSheet extends ConsumerWidget {
  final VoidCallback onConfirmBill;

  const _CartSheet({required this.onConfirmBill});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final cartState = ref.watch(cartNotifierProvider);
    final cartNotifier = ref.read(cartNotifierProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pull handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),

              // Header: Review Bill, Items Count & Clear Text Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.reviewBill,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        l10n.itemsCount(cartState.itemCount),
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () {
                      cartNotifier.clear();
                      Navigator.pop(context);
                    },
                    icon: Icon(Icons.delete_sweep_rounded,
                        size: 16, color: semantics.error),
                    label: Text(
                      l10n.clearCart,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: semantics.error,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              Divider(height: 1, color: colors.outline.withValues(alpha: 0.15)),
              const SizedBox(height: 12),

              // Scrollable Items List
              Expanded(
                child: cartState.isEmpty
                    ? Center(child: Text(l10n.cartEmpty))
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: cartState.itemList.length,
                        itemBuilder: (ctx, i) {
                          final item = cartState.itemList[i];
                          final product = item.product;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '₹${item.unitPrice.toStringAsFixed(0)} / ${context.formatUnit(product.unit)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          formatRupees(item.lineTotal),
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                            color: colors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Quantity Stepper
                                  Container(
                                    decoration: BoxDecoration(
                                      color: colors.surfaceContainerHighest
                                          .withValues(alpha: 0.5),
                                      borderRadius:
                                          BorderRadius.circular(AppRadii.pill),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 2),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleIconButton(
                                          icon: Icons.remove_rounded,
                                          size: 28,
                                          iconSize: 15,
                                          backgroundColor: Colors.transparent,
                                          onTap: () =>
                                              cartNotifier.decrease(product),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8),
                                          child: Text(
                                            '${item.quantity.toInt()}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        CircleIconButton(
                                          icon: Icons.add_rounded,
                                          size: 28,
                                          iconSize: 15,
                                          backgroundColor: Colors.transparent,
                                          iconColor: colors.primary,
                                          onTap: () {
                                            try {
                                              cartNotifier.increase(product);
                                            } catch (e) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    l10n.onlyStockLeft(
                                                      product.name,
                                                      product.stock.toInt(),
                                                      context.formatUnit(
                                                          product.unit),
                                                    ),
                                                  ),
                                                  backgroundColor:
                                                      semantics.warning,
                                                  duration: const Duration(
                                                      seconds: 2),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  CircleIconButton(
                                    icon: Icons.delete_outline_rounded,
                                    size: 32,
                                    iconSize: 18,
                                    backgroundColor: Colors.transparent,
                                    iconColor: colors.onSurfaceVariant,
                                    onTap: () =>
                                        cartNotifier.remove(product.id),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 12),

              // Payment Mode: Two Large Selectable Pill Cards
              Row(
                children: [
                  Expanded(
                    child: PressableScale(
                      onTap: () => cartNotifier.setPaymentMode('Cash'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: cartState.paymentMode == 'Cash'
                              ? colors.primary.withValues(alpha: 0.12)
                              : colors.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cartState.paymentMode == 'Cash'
                                ? colors.primary
                                : colors.outline.withValues(alpha: 0.2),
                            width: cartState.paymentMode == 'Cash' ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.payments_rounded,
                              size: 18,
                              color: cartState.paymentMode == 'Cash'
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.cash,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: cartState.paymentMode == 'Cash'
                                  ? colors.primary
                                  : colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PressableScale(
                      onTap: () => cartNotifier.setPaymentMode('UPI'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: cartState.paymentMode == 'UPI'
                              ? colors.primary.withValues(alpha: 0.12)
                              : colors.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cartState.paymentMode == 'UPI'
                                ? colors.primary
                                : colors.outline.withValues(alpha: 0.2),
                            width: cartState.paymentMode == 'UPI' ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.qr_code_rounded,
                              size: 18,
                              color: cartState.paymentMode == 'UPI'
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.upi,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: cartState.paymentMode == 'UPI'
                                  ? colors.primary
                                  : colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Summary Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.netTotal,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${l10n.itemsCount(cartState.itemCount)} (${cartState.totalUnits.toInt()} ${context.appLanguage == AppLanguage.tamil ? 'அளவுகள்' : 'units'})',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatRupees(cartState.totalAmount),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 56dp Primary Button "Confirm Bill"
              PressableScale(
                onTap: cartState.isEmpty ? null : onConfirmBill,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: HeroGradient.of(context),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.30),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${l10n.confirmBill} (${formatRupees(cartState.totalAmount)})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
