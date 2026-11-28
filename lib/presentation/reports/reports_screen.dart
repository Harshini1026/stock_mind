import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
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
    return Scaffold(
      backgroundColor: AppColors.surfaceCardAlt,
      appBar: AppBar(
        title: const Text('Orders & Reports', style: AppTextStyles.titleMedium),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<ReportsTabSelection>(
                segments: const [
                  ButtonSegment(
                    value: ReportsTabSelection.orders,
                    label: Text('Orders'),
                    icon: Icon(Icons.inventory_2_outlined),
                  ),
                  ButtonSegment(
                    value: ReportsTabSelection.reports,
                    label: Text('Reports'),
                    icon: Icon(Icons.bar_chart_rounded),
                  ),
                ],
                selected: {_currentTab},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _currentTab = newSelection.first;
                  });
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.surfaceGreenContainer,
                  selectedForegroundColor: AppColors.primaryGreen,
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
