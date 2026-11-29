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

class OrdersTabView extends ConsumerWidget {
  const OrdersTabView({super.key});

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

  Color _getStatusBgColor(BuildContext context, String status) {
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    switch (status.toLowerCase()) {
      case 'draft':
        return semantics.warningContainer;
      case 'approved':
        return semantics.infoContainer;
      case 'received':
        return semantics.successContainer;
      case 'discarded':
        return colors.surfaceContainerHigh;
      default:
        return colors.surfaceContainerHigh;
    }
  }

  Future<void> _generateDraftFromSuggestions(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final draftService = ref.read(purchaseDraftServiceProvider);
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    try {
      final draftId = await draftService.createFromSuggestions();
      if (draftId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'No products need ordering right now! Stock is healthy.',
              ),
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
                context.l10n.draftCreatedNotification(draftId),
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        // Action Bar with "Generate from low stock"
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _generateDraftFromSuggestions(context, ref),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                  label: Text(
                    context.l10n.createPurchaseDraft,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Drafts List
        Expanded(
          child: draftsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (drafts) {
              if (drafts.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 64,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.noOrdersFound,
                          style: AppTextStyles.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tap "Generate from Low Stock" above to automatically create a restock order based on current sales velocity and safety stock.',
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, kNavBarBottomPadding),
                itemCount: drafts.length,
                itemBuilder: (ctx, i) {
                  final draft = drafts[i];
                  final formattedDate = AppDateFormatter.formatDateTime(
                    draft.createdAt,
                    language: ctx.appLanguage,
                  );

                  return _DraftCard(
                    draft: draft,
                    formattedDate: formattedDate,
                    statusColor: _getStatusColor(ctx, draft.status),
                    statusBgColor: _getStatusBgColor(ctx, draft.status),
                    onTap: () {
                      Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => DraftDetailScreen(draftId: draft.id),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DraftCard extends ConsumerWidget {
  final PurchaseDraft draft;
  final String formattedDate;
  final Color statusColor;
  final Color statusBgColor;
  final VoidCallback onTap;

  const _DraftCard({
    required this.draft,
    required this.formattedDate,
    required this.statusColor,
    required this.statusBgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(purchaseDraftDetailProvider(draft.id));
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outline.withValues(alpha: 0.3)),
      ),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: ID, Date, Status Chip
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: 18,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${context.l10n.draftPrefix}${draft.id}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _localizedStatus(context, draft.status),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Text(
                formattedDate,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Bottom Row: Line Count & Total Cost
              detailAsync.when(
                loading: () => Text(
                  context.l10n.loading,
                  style: AppTextStyles.bodySmall,
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (detail) {
                  if (detail == null) return const SizedBox.shrink();
                  return LabelValueRow(
                    padding: EdgeInsets.zero,
                    label: context.l10n.itemsCount(detail.itemCount),
                    value:
                        '${context.l10n.estTotal}: ${formatRupees(detail.totalEstimatedCost)}',
                    labelStyle: TextStyle(
                      fontSize: 14,
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                    valueStyle: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
