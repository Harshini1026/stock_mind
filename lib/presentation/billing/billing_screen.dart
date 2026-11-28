import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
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
  final bool autoStartVoice;

  const BillingScreen({
    super.key,
    this.initialItems,
    this.autoStartVoice = false,
  });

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
      if (widget.autoStartVoice) {
        final products = ref.read(allProductsStreamProvider).value ?? [];
        if (products.isNotEmpty && mounted) {
          VoiceItemEntrySheet.show(context, products);
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyInitialItems() {
    if (widget.initialItems == null || widget.initialItems!.isEmpty) return;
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
        SnackBar(
          content: Text(stockError),
          backgroundColor: AppColors.alertRed,
        ),
      );
    } else if (added > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$added items prefilled into bill!'),
          backgroundColor: AppColors.primaryGreen,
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
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Confirm Bill Checkout', style: AppTextStyles.titleMedium),
              const SizedBox(height: 12),
              Text(
                'Total ${cartState.itemCount} items (${cartState.totalUnits.toStringAsFixed(0)} units)',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Payment Mode:'),
                  Text(
                    cartState.paymentMode,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total:'),
                  Text(
                    formatRupees(cartState.totalAmount),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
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
                      child: const Text('Cancel'),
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
                                builder: (_) => BillReceiptScreen(result: result),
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
                                backgroundColor: AppColors.alertRed,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Confirm & Print'),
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
    final productsAsync = ref.watch(allProductsStreamProvider);
    final cartState = ref.watch(cartNotifierProvider);
    final cartNotifier = ref.read(cartNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Bill', style: AppTextStyles.titleMedium),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!cartState.isEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.alertRed),
              tooltip: 'Clear Cart',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear Bill?'),
                    content: const Text('Are you sure you want to remove all items from this bill?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          cartNotifier.clear();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Clear', style: TextStyle(color: AppColors.alertRed)),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      backgroundColor: AppColors.surfaceCardAlt,
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Error loading products: $err', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.refresh(allProductsStreamProvider),
                child: const Text('Retry'),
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
                color: Colors.white,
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
                          prefixIcon: const Icon(Icons.search_rounded),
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
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceCardAlt,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () => VoiceItemEntrySheet.show(context, products),
                      icon: const Icon(Icons.mic_rounded, color: Colors.white),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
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
                color: Colors.white,
                child: filteredProducts.isEmpty
                    ? const Center(
                        child: Text('No products match search', style: AppTextStyles.bodySmall),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                                        e.toString().replaceFirst('Bad state: ', ''),
                                      ),
                                      backgroundColor: AppColors.alertRed,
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

              const Divider(height: 1),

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
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Bill is empty',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap products above or use mic to add items.',
                              style: AppTextStyles.bodySmall,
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
                                      e.toString().replaceFirst('Bad state: ', ''),
                                    ),
                                    backgroundColor: AppColors.alertRed,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            onDecrease: () => cartNotifier.decrease(item.product),
                            onRemove: () => cartNotifier.remove(item.product.id),
                          );
                        },
                      ),
              ),

              // Sticky Checkout Bottom Bar
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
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
                                '${cartState.itemCount} items • ${cartState.totalUnits.toStringAsFixed(0)} units',
                                style: AppTextStyles.bodySmall,
                              ),
                              Text(
                                formatRupees(cartState.totalAmount),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                          // Payment mode toggle
                          Row(
                            children: [
                              ChoiceChip(
                                label: const Text('Cash'),
                                selected: cartState.paymentMode == 'Cash',
                                onSelected: (sel) {
                                  if (sel) cartNotifier.setPaymentMode('Cash');
                                },
                                selectedColor: AppColors.surfaceGreenContainer,
                                labelStyle: TextStyle(
                                  color: cartState.paymentMode == 'Cash'
                                      ? AppColors.primaryGreen
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('UPI'),
                                selected: cartState.paymentMode == 'UPI',
                                onSelected: (sel) {
                                  if (sel) cartNotifier.setPaymentMode('UPI');
                                },
                                selectedColor: Colors.blue.withValues(alpha: 0.15),
                                labelStyle: TextStyle(
                                  color: cartState.paymentMode == 'UPI'
                                      ? Colors.blue.shade800
                                      : AppColors.textSecondary,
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
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            cartState.isEmpty
                                ? 'Add Items to Confirm'
                                : 'Confirm Bill (${formatRupees(cartState.totalAmount)})',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
