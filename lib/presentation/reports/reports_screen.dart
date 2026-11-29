import 'package:flutter/material.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/app_text_styles.dart';
import '../orders/orders_tab_view.dart';
import 'reports_tab_view.dart';

enum ReportsTabSelection {
  orders,
  reports,
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportsTabSelection _currentTab = ReportsTabSelection.orders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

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
                selected: {_currentTab},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _currentTab = newSelection.first;
                  });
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
      body: _currentTab == ReportsTabSelection.orders
          ? const OrdersTabView()
          : const ReportsTabView(),
    );
  }
}
