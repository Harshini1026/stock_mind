import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/domain_providers.dart';
import 'draft_detail_screen.dart';
import 'orders_providers.dart';

class OrdersTabView extends ConsumerWidget {
  const OrdersTabView({super.key});

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return Colors.orange.shade700;
      case 'approved':
        return Colors.blue.shade700;
      case 'received':
        return AppColors.primaryGreen;
      case 'discarded':
        return Colors.grey.shade600;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return Colors.orange.withValues(alpha: 0.12);
      case 'approved':
        return Colors.blue.withValues(alpha: 0.12);
      case 'received':
        return AppColors.surfaceGreenContainer;
      case 'discarded':
        return Colors.grey.withValues(alpha: 0.15);
      default:
        return Colors.grey.shade100;
    }
  }

  Future<void> _generateDraftFromSuggestions(
      BuildContext context, WidgetRef ref) async {
    final draftService = ref.read(purchaseDraftServiceProvider);

    try {
      final draftId = await draftService.createFromSuggestions();
      if (draftId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No products need ordering right now! Stock is healthy.'),
              backgroundColor: AppColors.primaryGreen,
            ),
          );
        }
      } else {
        ref.invalidate(allPurchaseDraftsProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Draft #$draftId created with reorder suggestions!'),
              backgroundColor: AppColors.primaryGreen,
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
            backgroundColor: AppColors.alertRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftsAsync = ref.watch(allPurchaseDraftsProvider);

    return Column(
      children: [
        // Action Bar with "Generate from low stock"
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _generateDraftFromSuggestions(context, ref),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                  label: const Text(
                    'Generate from Low Stock',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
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
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No Purchase Drafts Yet',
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
                padding: const EdgeInsets.all(16),
                itemCount: drafts.length,
                itemBuilder: (ctx, i) {
                  final draft = drafts[i];
                  final formattedDate =
                      DateFormat('dd MMM yyyy, hh:mm a').format(draft.createdAt);

                  return _DraftCard(
                    draft: draft,
                    formattedDate: formattedDate,
                    statusColor: _getStatusColor(draft.status),
                    statusBgColor: _getStatusBgColor(draft.status),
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

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: ID, Date, Status Chip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceGreenContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          size: 18,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Draft #${draft.id}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      draft.status.toUpperCase(),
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
              Text(formattedDate, style: AppTextStyles.bodySmall),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Bottom Row: Line Count & Total Cost
              detailAsync.when(
                loading: () => const Text('Loading details...', style: AppTextStyles.bodySmall),
                error: (_, _) => const SizedBox.shrink(),
                data: (detail) {
                  if (detail == null) return const SizedBox.shrink();
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${detail.itemCount} items',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        'Est. Total: ${formatRupees(detail.totalEstimatedCost)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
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
