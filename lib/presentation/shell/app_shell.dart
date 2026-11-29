import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/ui_strings.dart';
import '../assistant/assistant_screen.dart';
import '../common/common.dart';
import '../home/home_screen.dart';
import '../insights/insights_screen.dart';
import '../inventory/inventory_screen.dart';
import '../reports/reports_screen.dart';

/// Height of the floating navigation bar widget itself.
const double kNavBarHeight = 64.0;

/// Bottom margin of the floating navigation bar.
const double kNavBarMargin = 12.0;

/// Standard bottom padding for scrollable screens so content clears the floating bar.
const double kNavBarBottomPadding = kNavBarHeight + kNavBarMargin + 24.0; // 100.0

/// Notifier for managing active navigation tab index in Riverpod.
class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) {
    state = index;
  }
}

final selectedTabProvider = NotifierProvider<SelectedTabNotifier, int>(
  SelectedTabNotifier.new,
);

/// Modern 5-tab application shell with a floating rounded pill navigation bar.
///
/// Only the active tab displays a filled navy (primary) pill with icon and label;
/// inactive tabs show only outlined icons with accessible tap targets.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  static const List<Widget> _screens = [
    HomeScreen(),
    InventoryScreen(),
    AssistantScreen(),
    InsightsScreen(),
    ReportsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(selectedTabProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: currentIndex, children: _screens),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, kNavBarMargin),
          child: Container(
            height: kNavBarHeight,
            decoration: BoxDecoration(
              color: isDark ? colors.surfaceContainer : colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.hero),
              border: Border.all(
                color: colors.outline.withValues(alpha: isDark ? 0.25 : 0.2),
                width: 1,
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: colors.shadow.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _FloatingPillNavItem(
                    index: 0,
                    selectedIndex: currentIndex,
                    outlinedIcon: Icons.home_outlined,
                    filledIcon: Icons.home_rounded,
                    label: l10n.navHome,
                    onTap: () =>
                        ref.read(selectedTabProvider.notifier).setTab(0),
                  ),
                  _FloatingPillNavItem(
                    index: 1,
                    selectedIndex: currentIndex,
                    outlinedIcon: Icons.inventory_2_outlined,
                    filledIcon: Icons.inventory_2_rounded,
                    label: l10n.navInventory,
                    onTap: () =>
                        ref.read(selectedTabProvider.notifier).setTab(1),
                  ),
                  _FloatingPillNavItem(
                    index: 2,
                    selectedIndex: currentIndex,
                    outlinedIcon: Icons.mic_none_rounded,
                    filledIcon: Icons.mic_rounded,
                    label: l10n.navAssistant,
                    onTap: () =>
                        ref.read(selectedTabProvider.notifier).setTab(2),
                  ),
                  _FloatingPillNavItem(
                    index: 3,
                    selectedIndex: currentIndex,
                    outlinedIcon: Icons.auto_graph_outlined,
                    filledIcon: Icons.auto_graph_rounded,
                    label: l10n.navInsights,
                    onTap: () =>
                        ref.read(selectedTabProvider.notifier).setTab(3),
                  ),
                  _FloatingPillNavItem(
                    index: 4,
                    selectedIndex: currentIndex,
                    outlinedIcon: Icons.receipt_long_outlined,
                    filledIcon: Icons.receipt_long_rounded,
                    label: l10n.navOrders,
                    onTap: () =>
                        ref.read(selectedTabProvider.notifier).setTab(4),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingPillNavItem extends StatelessWidget {
  final int index;
  final int selectedIndex;
  final IconData outlinedIcon;
  final IconData filledIcon;
  final String label;
  final VoidCallback onTap;

  const _FloatingPillNavItem({
    required this.index,
    required this.selectedIndex,
    required this.outlinedIcon,
    required this.filledIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedIndex == index;
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: label,
      selected: isSelected,
      button: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 48,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                padding: isSelected
                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
                    : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isSelected ? filledIcon : outlinedIcon,
                      size: 22,
                      color: isSelected
                          ? colors.onPrimary
                          : colors.onSurfaceVariant,
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
