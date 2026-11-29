import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/assistant/nlp/multi_item_parser.dart';
import '../../domain/services/metrics_service.dart';
import 'bill_receipt_screen.dart';
import 'cart_notifier.dart';
import 'widgets/cart_item_tile.dart';
import 'widgets/product_tile.dart';
import 'widgets/voice_item_entry_sheet.dart';

class BillingScreen extends ConsumerStatefulWidget {
  final List<ParsedBillItem>? initialItems;

  const BillingScreen({super.key, this.initialItems});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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
    if (_searchQuery.trim().isEmpty) return products;
    final query = _searchQuery.toLowerCase();
    return products.where((p) {
      final nameMatches = p.name.toLowerCase().contains(query);
      final aliasMatches = p.aliases.toLowerCase().contains(query);
      return nameMatches || aliasMatches;
    }).toList();
  }

  void _handleConfirmBill(CartState cartState) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.appLanguage == AppLanguage.tamil
                    ? 'பில் சரிபார்த்தல்'
                    : 'Confirm Bill Checkout',
                style: AppTextStyles.titleMedium.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${context.l10n.total} ${context.l10n.itemsCount(cartState.itemCount)} (${cartState.totalUnits.toStringAsFixed(0)} ${context.appLanguage == AppLanguage.tamil ? 'அளவுகள்' : 'units'})',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Payment Mode:',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  Text(
                    cartState.paymentMode,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Grand Total:',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  Text(
                    formatRupees(cartState.totalAmount),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(context.l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        try {
                          final result = await ref
                              .read(cartNotifierProvider.notifier)
                              .checkout(source: 'manual');
                          if (mounted) {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BillReceiptScreen(result: result),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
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
                      ),
                      child: Text(context.l10n.checkout),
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final productsAsync = ref.watch(allProductsStreamProvider);
    final cartState = ref.watch(cartNotifierProvider);
    final cartNotifier = ref.read(cartNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.newBillButton, style: AppTextStyles.titleMedium),
        elevation: 0,
        actions: [
          if (!cartState.isEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep_rounded, color: semantics.error),
              tooltip: context.l10n.clearCart,
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(context.l10n.clearCart),
                    content: const Text(
                      'Are you sure you want to remove all items from this bill?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(context.l10n.cancel),
                      ),
                      TextButton(
                        onPressed: () {
                          cartNotifier.clear();
                          Navigator.pop(ctx);
                        },
                        child: Text(
                          context.l10n.delete,
                          style: TextStyle(color: semantics.error),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: productsAsync.when(
        loading: () =>
            Center(child: CircularProgressIndicator(color: colors.primary)),
        error: (err, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Error loading products: $err',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.refresh(allProductsStreamProvider),
                child: Text(context.l10n.retry),
              ),
            ],
          ),
        ),
        data: (products) {
          final filteredProducts = _filterProducts(products);

          return Column(
            children: [
              // Search & Voice Entry Bar
              Container(
                color: colors.surface,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Search items by name or alias...',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: colors.onSurfaceVariant,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.outline.withValues(alpha: 0.3),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.outline.withValues(alpha: 0.3),
                            ),
                          ),
                          filled: true,
                          fillColor: colors.surfaceContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () =>
                          VoiceItemEntrySheet.show(context, products),
                      icon: Icon(Icons.mic_rounded, color: colors.onPrimary),
                      style: IconButton.styleFrom(
                        backgroundColor: colors.primary,
                        padding: const EdgeInsets.all(12),
                      ),
                      tooltip: 'Voice Item Entry',
                    ),
                  ],
                ),
              ),

              // Horizontal Product Quick-Pick Carousel
              Container(
                height: 125,
                color: colors.surface,
                child: filteredProducts.isEmpty
                    ? Center(
                        child: Text(
                          'No products match search',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        itemCount: filteredProducts.length,
                        itemBuilder: (ctx, i) {
                          final p = filteredProducts[i];
                          return Container(
                            width: 150,
                            margin: const EdgeInsets.only(right: 8),
                            child: ProductTile(
                              product: p,
                              onAdd: () {
                                try {
                                  cartNotifier.addItem(p, quantity: 1.0);
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        e.toString().replaceFirst(
                                          'Bad state: ',
                                          '',
                                        ),
                                      ),
                                      backgroundColor: semantics.error,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),

              Divider(height: 1, color: colors.outline.withValues(alpha: 0.2)),

              // Cart Items List
              Expanded(
                child: cartState.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.shopping_cart_outlined,
                              size: 56,
                              color: colors.outline.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.cartEmpty,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: cartState.itemList.length,
                        itemBuilder: (ctx, i) {
                          final item = cartState.itemList[i];
                          return CartItemTile(
                            item: item,
                            onIncrease: () {
                              try {
                                cartNotifier.increase(item.product);
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      e.toString().replaceFirst(
                                        'Bad state: ',
                                        '',
                                      ),
                                    ),
                                    backgroundColor: semantics.error,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            onDecrease: () =>
                                cartNotifier.decrease(item.product),
                            onRemove: () =>
                                cartNotifier.remove(item.product.id),
                          );
                        },
                      ),
              ),

              // Sticky Checkout Bottom Bar
              Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Grand Total & Profit row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${context.l10n.itemsCount(cartState.itemCount)} • ${cartState.totalUnits.toStringAsFixed(0)} ${context.appLanguage == AppLanguage.tamil ? 'அளவுகள்' : 'units'}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                formatRupees(cartState.totalAmount),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: colors.primary,
                                ),
                              ),
                            ],
                          ),
                          // Payment mode toggle
                          Row(
                            children: [
                              ChoiceChip(
                                label: Text(context.l10n.cash),
                                selected: cartState.paymentMode == 'Cash',
                                onSelected: (sel) {
                                  if (sel) cartNotifier.setPaymentMode('Cash');
                                },
                                selectedColor: colors.primaryContainer,
                                labelStyle: TextStyle(
                                  color: cartState.paymentMode == 'Cash'
                                      ? colors.onPrimaryContainer
                                      : colors.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text(context.l10n.upi),
                                selected: cartState.paymentMode == 'UPI',
                                onSelected: (sel) {
                                  if (sel) cartNotifier.setPaymentMode('UPI');
                                },
                                selectedColor: colors.secondaryContainer,
                                labelStyle: TextStyle(
                                  color: cartState.paymentMode == 'UPI'
                                      ? colors.onSecondaryContainer
                                      : colors.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Confirm Bill Button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: cartState.isEmpty
                              ? null
                              : () => _handleConfirmBill(cartState),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            cartState.isEmpty
                                ? context.l10n.cartEmpty
                                : '${context.l10n.checkout} (${formatRupees(cartState.totalAmount)})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
