import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/app_text_styles.dart';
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

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentTab = ref.watch(reportsTabSelectionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.reportsTabOrdersReports, style: AppTextStyles.titleMedium),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<ReportsTabSelection>(
                segments: [
                  ButtonSegment(
                    value: ReportsTabSelection.orders,
                    label: Text(context.l10n.ordersTab),
                    icon: const Icon(Icons.inventory_2_outlined),
                  ),
                  ButtonSegment(
                    value: ReportsTabSelection.reports,
                    label: Text(context.l10n.reportsTab),
                    icon: const Icon(Icons.bar_chart_rounded),
                  ),
                ],
                selected: {currentTab},
                onSelectionChanged: (newSelection) {
                  ref
                      .read(reportsTabSelectionProvider.notifier)
                      .selectTab(newSelection.first);
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: colors.primaryContainer,
                  selectedForegroundColor: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
      body: currentTab == ReportsTabSelection.orders
          ? const OrdersTabView()
          : const ReportsTabView(),
    );
  }
}
