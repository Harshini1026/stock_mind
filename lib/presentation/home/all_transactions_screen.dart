import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../domain/services/metrics_service.dart';
import 'widgets/sale_detail_sheet.dart';

/// Full screen paginated list of all sales transactions, grouped by date.
class AllTransactionsScreen extends ConsumerStatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  ConsumerState<AllTransactionsScreen> createState() =>
      _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends ConsumerState<AllTransactionsScreen> {
  static const int _pageSize = 30;

  final ScrollController _scrollController = ScrollController();
  final List<Sale> _sales = [];
  final Map<int, int> _itemCountMap = {};

  bool _isLoading = false;
  bool _hasMore = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchPage(offset: 0);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 250 &&
        !_isLoading &&
        _hasMore) {
      _fetchPage(offset: _sales.length);
    }
  }

  Future<void> _fetchPage({required int offset}) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      if (offset == 0) _errorMessage = null;
    });

    try {
      final salesRepo = ref.read(salesRepositoryProvider);
      final newSales =
          await salesRepo.getSalesPaged(limit: _pageSize, offset: offset);

      // Fetch line item counts for these sales
      for (final sale in newSales) {
        if (!_itemCountMap.containsKey(sale.id)) {
          final items = await salesRepo.getItemsForSale(sale.id);
          _itemCountMap[sale.id] = items.length;
        }
      }

      if (!mounted) return;

      setState(() {
        if (offset == 0) {
          _sales.clear();
        }
        _sales.addAll(newSales);
        _hasMore = newSales.length == _pageSize;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final lang = context.appLanguage;
    final timeFormatter = DateFormat('h:mm a');

    // Automatically refresh if a new sale is committed anywhere
    ref.listen(allSalesStreamProvider, (prev, next) {
      if (next.hasValue &&
          prev?.value?.length != null &&
          next.value!.length > prev!.value!.length) {
        _fetchPage(offset: 0);
      }
    });

    // Group sales by date label
    final groupedItems = <_ListItem>[];
    String? lastDateHeader;

    for (final sale in _sales) {
      final header = _getDateHeader(sale.createdAt, l10n, lang);
      if (header != lastDateHeader) {
        groupedItems.add(_HeaderItem(header));
        lastDateHeader = header;
      }
      groupedItems.add(_SaleListItem(sale));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.allTransactionsTitle,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
      ),
      body: _buildBody(
        context,
        groupedItems,
        colors,
        semantics,
        l10n,
        lang,
        timeFormatter,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<_ListItem> items,
    ColorScheme colors,
    AppSemanticColors semantics,
    UiStringsResolver l10n,
    AppLanguage lang,
    DateFormat timeFormatter,
  ) {
    if (_sales.isEmpty && _isLoading) {
      return Center(
        child: CircularProgressIndicator(color: colors.primary),
      );
    }

    if (_errorMessage != null && _sales.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 48, color: semantics.error),
              const SizedBox(height: 12),
              Text(l10n.errorGeneric, style: AppTextStyles.headlineMedium),
              const SizedBox(height: 8),
              Text(_errorMessage!,
                  style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _fetchPage(offset: 0),
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (_sales.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: colors.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.noTransactionsYet,
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchPage(offset: 0),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        itemCount: items.length + (_hasMore || _isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20.0),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            );
          }

          final item = items[index];
          if (item is _HeaderItem) {
            return Padding(
              padding: const EdgeInsets.only(top: 16.0, bottom: 8.0, left: 4.0),
              child: Text(
                item.header,
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            );
          }

          final sale = (item as _SaleListItem).sale;
          final isVoice = sale.source == 'voice';
          final count = _itemCountMap[sale.id] ?? 1;
          final timeStr = timeFormatter.format(sale.createdAt);
          final paymentMode =
              sale.paymentMode.isNotEmpty ? sale.paymentMode : l10n.cash;

          return Card(
            elevation: 0.5,
            margin: const EdgeInsets.symmetric(vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => showSaleDetailSheet(context, ref, sale),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isVoice
                            ? colors.primaryContainer
                            : colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isVoice ? Icons.mic_rounded : Icons.receipt_rounded,
                        color:
                            isVoice ? colors.primary : colors.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l10n.salePrefix}${sale.id}',
                            style: AppTextStyles.titleMedium.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$timeStr • ${l10n.itemsCount(count)} • ${l10n.formatPaymentMode(paymentMode)}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      sale.totalAmount.toInr(),
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getDateHeader(
    DateTime date,
    UiStringsResolver l10n,
    AppLanguage lang,
  ) {
    final now = DateTime.now();
    if (MetricsService.isSameDay(date, now)) {
      return l10n.today;
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (MetricsService.isSameDay(date, yesterday)) {
      return l10n.yesterday;
    }
    return AppDateFormatter.formatDate(date, language: lang);
  }
}

abstract class _ListItem {}

class _HeaderItem extends _ListItem {
  final String header;
  _HeaderItem(this.header);
}

class _SaleListItem extends _ListItem {
  final Sale sale;
  _SaleListItem(this.sale);
}
