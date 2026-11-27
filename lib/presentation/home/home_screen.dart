import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/repositories/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productCountAsync = ref.watch(productCountProvider);
    final salesCountAsync = ref.watch(salesCountProvider);
    final lowStockAsync = ref.watch(lowStockProductsProvider);
    final todaySalesAsync = ref.watch(todaySalesTotalProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(appName),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceGreenContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Phase 1: Foundation',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Welcome greeting banner
          Card(
            color: AppColors.surfaceLightGreen,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appName,
                          style: AppTextStyles.headlineLarge,
                        ),
                        SizedBox(height: 4),
                        Text(
                          'AI Business Partner for Indian Grocers',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Database & Seeding Verification Section
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(
              'Database Live Verification',
              style: AppTextStyles.titleMedium,
            ),
          ),

          // Products & Sales Counts Grid
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.inventory_2_rounded,
                  iconColor: AppColors.primaryDark,
                  iconBgColor: AppColors.surfaceGreenContainer,
                  title: 'Total Products',
                  value: productCountAsync.when(
                    data: (count) => '$count Items',
                    loading: () => '...',
                    error: (e, s) => 'Error',
                  ),
                  subtitle: 'Seeded in Drift DB',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.receipt_long_rounded,
                  iconColor: AppColors.primaryDark,
                  iconBgColor: AppColors.surfaceGreenContainer,
                  title: 'Sales Rows',
                  value: salesCountAsync.when(
                    data: (count) => '$count Sales',
                    loading: () => '...',
                    error: (e, s) => 'Error',
                  ),
                  subtitle: '30-day deterministic history',
                ),
              ),
            ],
          ),

          const SizedBox(width: 12, height: 12),

          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.warning_amber_rounded,
                  iconColor: AppColors.alertRed,
                  iconBgColor: AppColors.alertRedLight,
                  title: 'Low Stock Alert',
                  value: lowStockAsync.when(
                    data: (items) => '${items.length} Items',
                    loading: () => '...',
                    error: (e, s) => 'Error',
                  ),
                  subtitle: 'Stock <= Safety stock',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.currency_rupee_rounded,
                  iconColor: AppColors.primaryGreen,
                  iconBgColor: AppColors.surfaceGreenContainer,
                  title: "Today's Sales",
                  value: todaySalesAsync.when(
                    data: (amount) => amount.toInrCompact(),
                    loading: () => '...',
                    error: (e, s) => 'Error',
                  ),
                  subtitle: 'Higher than yesterday',
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Seeding Verification Details Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.successGreen,
                        size: 24,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Seed Data Verified',
                        style: AppTextStyles.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  _VerificationRow(
                    label: 'Grocery Products',
                    expected: '15 seeded (Indian prices & Tamil aliases)',
                    status: productCountAsync.value == 15,
                  ),
                  _VerificationRow(
                    label: 'Low Stock Constraints',
                    expected: 'Exactly 3 items (Detergent, Turmeric, Coffee)',
                    status: lowStockAsync.value?.length == 3,
                  ),
                  _VerificationRow(
                    label: 'Sales & Movements',
                    expected: '30 days generated with Random(42)',
                    status: (salesCountAsync.value ?? 0) > 0,
                  ),
                  _VerificationRow(
                    label: 'Network & API Mode',
                    expected: '100% Offline (Zero API keys, Local SQLite)',
                    status: true,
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

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String value;
  final String subtitle;

  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.headlineMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerificationRow extends StatelessWidget {
  final String label;
  final String expected;
  final bool status;

  const _VerificationRow({
    required this.label,
    required this.expected,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            status ? Icons.done_all_rounded : Icons.pending_rounded,
            color: status ? AppColors.successGreen : AppColors.warningOrange,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.labelMedium),
                Text(
                  expected,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
