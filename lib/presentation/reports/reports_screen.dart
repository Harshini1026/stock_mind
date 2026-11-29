import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../common/common.dart';
import '../orders/orders_tab_view.dart';
import 'reports_tab_view.dart';

enum ReportsTabSelection {
  orders,
  reports,
}

class ReportsTabSelectionNotifier extends Notifier<ReportsTabSelection> {
  @override
  ReportsTabSelection build() => ReportsTabSelection.orders;

  void selectTab(ReportsTabSelection tab) {
    state = tab;
  }
}

/// Global provider controlling which segment is selected in [ReportsScreen].
final reportsTabSelectionProvider =
    NotifierProvider<ReportsTabSelectionNotifier, ReportsTabSelection>(
  ReportsTabSelectionNotifier.new,
);

/// Redesigned Orders & Reports Screen (Tab 5):
/// - Navy gradient hero header with rounded bottom corners (radius 28)
/// - Translucent pill segmented toggle (Orders | Reports) inside the header
///   with a smooth sliding selected pill
/// - Displays [OrdersTabView] or [ReportsTabView]
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(reportsTabSelectionProvider);
    final l10n = context.l10n;
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      body: Column(
        children: [
          // 1. GRADIENT HERO HEADER WITH TRANSLUCENT SLIDING PILL TOGGLE
          Container(
            decoration: BoxDecoration(
              gradient: HeroGradient.of(context),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadii.hero),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              topPadding + AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Title
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.reportsTabOrdersReports,
                        style: AppTextStyles.headlineMedium.copyWith(
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          fontSize: 22,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Translucent Pill Segmented Toggle with Sliding Indicator
                _HeaderSegmentedToggle(
                  selectedTab: currentTab,
                  onTabChanged: (tab) {
                    ref
                        .read(reportsTabSelectionProvider.notifier)
                        .selectTab(tab);
                  },
                ),
              ],
            ),
          ),

          // 2. SEGMENT BODY
          Expanded(
            child: currentTab == ReportsTabSelection.orders
                ? const OrdersTabView()
                : const ReportsTabView(),
          ),
        ],
      ),
    );
  }
}

/// Translucent pill container with a sliding selected pill
class _HeaderSegmentedToggle extends StatelessWidget {
  final ReportsTabSelection selectedTab;
  final ValueChanged<ReportsTabSelection> onTabChanged;

  const _HeaderSegmentedToggle({
    required this.selectedTab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isOrders = selectedTab == ReportsTabSelection.orders;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = (constraints.maxWidth) / 2;

          return Stack(
            children: [
              // Sliding selected pill
              AnimatedAlign(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOutCubic,
                alignment:
                    isOrders ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: pillWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),

              // Two interactive tap zones with labels
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTabChanged(ReportsTabSelection.orders),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isOrders
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isOrders
                                ? AppColors.navy
                                : Colors.white.withValues(alpha: 0.85),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: Text(l10n.ordersTab),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTabChanged(ReportsTabSelection.reports),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: !isOrders
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: !isOrders
                                ? AppColors.navy
                                : Colors.white.withValues(alpha: 0.85),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: Text(l10n.reportsTab),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
