import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/domain_providers.dart';
import '../common/common.dart';
import '../shell/app_shell.dart';
import 'draft_detail_screen.dart';
import 'orders_providers.dart';

/// State notifier for order status filter ('all', 'draft', 'approved', 'received', 'discarded')
class OrderFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) => state = filter;
}

final orderFilterProvider =
    NotifierProvider<OrderFilterNotifier, String>(OrderFilterNotifier.new);

/// Orders Segment (D6 Section 2):
/// - 3 tinted summary tiles in a row (Draft, Approved, Received counts) acting as filters
/// - Horizontally scrollable pill filter chips (All, Draft, Approved, Received, Discarded)
/// - Full-width gradient pill button with sparkle icon: "Generate from low stock"
/// - White rounded draft cards with soft shadow, IconBadge, localized Order #X,
///   formatted date, status chip, item count, large bold estimated total, and chevron
/// - Friendly empty state
class OrdersTabView extends ConsumerWidget {
  const OrdersTabView({super.key});

  Future<void> _generateDraftFromSuggestions(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final draftService = ref.read(purchaseDraftServiceProvider);
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    try {
      final draftId = await draftService.createFromSuggestions();
      if (draftId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.noProductsNeedOrdering),
              backgroundColor: colors.primary,
            ),
          );
        }
      } else {
        ref.invalidate(allPurchaseDraftsProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.draftCreatedNotification(draftId),
              ),
              backgroundColor: colors.primary,
            ),
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DraftDetailScreen(draftId: draftId),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating draft: $e'),
            backgroundColor: semantics.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftsAsync = ref.watch(allPurchaseDraftsProvider);
    final selectedFilter = ref.watch(orderFilterProvider);
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return draftsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(strokeWidth: 2.5),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Error: $err',
            style: TextStyle(color: colors.error),
          ),
        ),
      ),
      data: (allDrafts) {
        // Compute counts
        final draftCount = allDrafts
            .where((d) => d.status.toLowerCase() == 'draft')
            .length;
        final approvedCount = allDrafts
            .where((d) => d.status.toLowerCase() == 'approved')
            .length;
        final receivedCount = allDrafts
            .where((d) => d.status.toLowerCase() == 'received')
            .length;

        // Apply filter
        final filteredDrafts = allDrafts.where((d) {
          if (selectedFilter == 'all') return true;
          return d.status.toLowerCase() == selectedFilter.toLowerCase();
        }).toList();

        // Sort newest first
        filteredDrafts.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            16,
            16,
            16,
            kNavBarBottomPadding + 24,
          ),
          children: [
            // 1. THREE TINTED SUMMARY TILES IN A ROW
            Row(
              children: [
                Expanded(
                  child: _OrderSummaryTile(
                    title: l10n.draftStatusDraft,
                    count: draftCount,
                    isSelected: selectedFilter == 'draft',
                    tintColor: const Color(0xFFF59E0B), // Amber
                    onTap: () {
                      final next = selectedFilter == 'draft' ? 'all' : 'draft';
                      ref.read(orderFilterProvider.notifier).setFilter(next);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _OrderSummaryTile(
                    title: l10n.draftStatusApproved,
                    count: approvedCount,
                    isSelected: selectedFilter == 'approved',
                    tintColor: const Color(0xFF38BDF8), // Sky / Light blue
                    onTap: () {
                      final next =
                          selectedFilter == 'approved' ? 'all' : 'approved';
                      ref.read(orderFilterProvider.notifier).setFilter(next);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _OrderSummaryTile(
                    title: l10n.draftStatusReceived,
                    count: receivedCount,
                    isSelected: selectedFilter == 'received',
                    tintColor: const Color(0xFF10B981), // Green
                    onTap: () {
                      final next =
                          selectedFilter == 'received' ? 'all' : 'received';
                      ref.read(orderFilterProvider.notifier).setFilter(next);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 2. HORIZONTALLY SCROLLABLE PILL FILTER CHIPS
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChipPill(
                    label: l10n.filterAll,
                    isSelected: selectedFilter == 'all',
                    onTap: () =>
                        ref.read(orderFilterProvider.notifier).setFilter('all'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    label: l10n.draftStatusDraft,
                    isSelected: selectedFilter == 'draft',
                    onTap: () => ref
                        .read(orderFilterProvider.notifier)
                        .setFilter('draft'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    label: l10n.draftStatusApproved,
                    isSelected: selectedFilter == 'approved',
                    onTap: () => ref
                        .read(orderFilterProvider.notifier)
                        .setFilter('approved'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    label: l10n.draftStatusReceived,
                    isSelected: selectedFilter == 'received',
                    onTap: () => ref
                        .read(orderFilterProvider.notifier)
                        .setFilter('received'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipPill(
                    label: l10n.draftStatusDiscarded,
                    isSelected: selectedFilter == 'discarded',
                    onTap: () => ref
                        .read(orderFilterProvider.notifier)
                        .setFilter('discarded'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 3. FULL-WIDTH GRADIENT PILL BUTTON: "Generate from low stock"
            PressableScale(
              onTap: () => _generateDraftFromSuggestions(context, ref),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: HeroGradient.of(context),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        l10n.generateFromLowStock,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // 4. DRAFT CARDS OR FRIENDLY EMPTY STATE
            if (filteredDrafts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconBadge(
                        icon: Icons.inventory_2_outlined,
                        size: 64,
                        iconSize: 32,
                        radius: 20,
                        color: colors.primary,
                        backgroundColor:
                            colors.primary.withValues(alpha: 0.12),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.noOrdersFound,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.noProductsNeedOrdering,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              ...filteredDrafts.map((draft) {
                return _OrderDraftCard(
                  draft: draft,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DraftDetailScreen(draftId: draft.id),
                      ),
                    );
                  },
                );
              }),
          ],
        );
      },
    );
  }
}

/// Small tinted summary tile in a 3-column row
class _OrderSummaryTile extends StatelessWidget {
  final String title;
  final int count;
  final bool isSelected;
  final Color tintColor;
  final VoidCallback onTap;

  const _OrderSummaryTile({
    required this.title,
    required this.count,
    required this.isSelected,
    required this.tintColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = isDark
        ? AppColors.darkSurfaceContainerHigh
        : AppColors.lightSurfaceContainer;

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? tintColor
                : tintColor.withValues(alpha: isDark ? 0.25 : 0.40),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: tintColor.withValues(alpha: 0.20),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: tintColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? tintColor : theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Filter chip pill
class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: isSelected
                ? colors.primary
                : colors.outline.withValues(alpha: 0.20),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }
}

/// Draft Card (white rounded, soft shadow, IconBadge, localized Order #X, chevron)
class _OrderDraftCard extends ConsumerWidget {
  final PurchaseDraft draft;
  final VoidCallback onTap;

  const _OrderDraftCard({
    required this.draft,
    required this.onTap,
  });

  Color _getStatusColor(BuildContext context, String status) {
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    switch (status.toLowerCase()) {
      case 'draft':
        return semantics.warning;
      case 'approved':
        return semantics.info;
      case 'received':
        return semantics.success;
      case 'discarded':
        return colors.onSurfaceVariant;
      default:
        return colors.onSurfaceVariant;
    }
  }

  String _localizedStatus(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return context.l10n.draftStatusDraft;
      case 'approved':
        return context.l10n.draftStatusApproved;
      case 'received':
        return context.l10n.draftStatusReceived;
      case 'discarded':
        return context.l10n.draftStatusDiscarded;
      default:
        return status.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(purchaseDraftDetailProvider(draft.id));
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final statusColor = _getStatusColor(context, draft.status);
    final statusLabel = _localizedStatus(context, draft.status);

    final formattedDate = AppDateFormatter.formatDateTime(
      draft.createdAt,
      language: context.appLanguage,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: IconBadge, Order Title & Status Chip
            Row(
              children: [
                IconBadge(
                  icon: Icons.receipt_long_rounded,
                  color: colors.primary,
                  backgroundColor: colors.primary.withValues(alpha: 0.12),
                  size: 38,
                  iconSize: 20,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.orderNumberTitle(draft.id),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: colors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: colors.outline.withValues(alpha: 0.15),
            ),
            const SizedBox(height: 12),

            // Bottom Row: Item count & Large bold estimated total + Chevron
            detailAsync.when(
              loading: () => const SizedBox(
                height: 24,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('...', style: TextStyle(fontSize: 13)),
                ),
              ),
              error: (_, _) => const SizedBox.shrink(),
              data: (detail) {
                if (detail == null) return const SizedBox.shrink();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.itemsCount(detail.itemCount),
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          formatRupees(detail.totalEstimatedCost),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
