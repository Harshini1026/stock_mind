import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../domain/voice/voice.dart';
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

/// Modern 5-tab application shell with a floating rounded navigation bar
/// and a raised circular gradient center mic button.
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
    final assistantState = ref.watch(assistantNotifierProvider);
    final isListening = assistantState.status == AssistantStatus.listening;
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
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              // Floating rounded bar
              Container(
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
                child: Row(
                  children: [
                    _NavBarItem(
                      index: 0,
                      selectedIndex: currentIndex,
                      outlinedIcon: Icons.home_outlined,
                      filledIcon: Icons.home_rounded,
                      label: l10n.navHome,
                      onTap: () => ref.read(selectedTabProvider.notifier).setTab(0),
                    ),
                    _NavBarItem(
                      index: 1,
                      selectedIndex: currentIndex,
                      outlinedIcon: Icons.inventory_2_outlined,
                      filledIcon: Icons.inventory_2_rounded,
                      label: l10n.navInventory,
                      onTap: () => ref.read(selectedTabProvider.notifier).setTab(1),
                    ),
                    // Center mic spacer
                    const SizedBox(width: 64),
                    _NavBarItem(
                      index: 3,
                      selectedIndex: currentIndex,
                      outlinedIcon: Icons.auto_graph_outlined,
                      filledIcon: Icons.auto_graph_rounded,
                      label: l10n.navInsights,
                      onTap: () => ref.read(selectedTabProvider.notifier).setTab(3),
                    ),
                    _NavBarItem(
                      index: 4,
                      selectedIndex: currentIndex,
                      outlinedIcon: Icons.receipt_long_outlined,
                      filledIcon: Icons.receipt_long_rounded,
                      label: l10n.navOrders,
                      onTap: () => ref.read(selectedTabProvider.notifier).setTab(4),
                    ),
                  ],
                ),
              ),

              // Raised Center Gradient Mic Button (64dp)
              Positioned(
                top: -12,
                child: PressableScale(
                  onTap: () {
                    if (currentIndex == 2) {
                      ref.read(assistantNotifierProvider.notifier).tapMic();
                    } else {
                      ref.read(selectedTabProvider.notifier).setTab(2);
                    }
                  },
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: HeroGradient.of(context),
                      boxShadow: [
                        BoxShadow(
                          color: (isListening ? context.semanticColors.error : colors.primary)
                              .withValues(alpha: 0.38),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      border: Border.all(
                        color: isListening
                            ? context.semanticColors.error
                            : (currentIndex == 2
                                ? colors.primaryContainer
                                : Colors.white.withValues(alpha: 0.2)),
                        width: currentIndex == 2 ? 2.5 : 1.5,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        isListening ? Icons.mic : Icons.mic_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final int index;
  final int selectedIndex;
  final IconData outlinedIcon;
  final IconData filledIcon;
  final String label;
  final VoidCallback onTap;

  const _NavBarItem({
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

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? filledIcon : outlinedIcon,
                size: 22,
                color: isSelected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? colors.primary : colors.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isSelected ? 14 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
