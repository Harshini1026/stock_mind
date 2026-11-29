import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/services/metrics_service.dart';
import '../../reports/reports_screen.dart';
import '../../shell/app_shell.dart';

/// 3-slide auto-advancing promotional & status banner carousel on the Home screen.
class HomeBanner extends ConsumerStatefulWidget {
  final DashboardMetrics metrics;

  const HomeBanner({super.key, required this.metrics});

  @override
  ConsumerState<HomeBanner> createState() => _HomeBannerState();
}

class _HomeBannerState extends ConsumerState<HomeBanner> {
  late final PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;
  bool _isUserTouching = false;

  static const int _slideCount = 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _isUserTouching) return;
      final nextPage = (_currentPage + 1) % _slideCount;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;

    final gradientColors = isDark
        ? [colors.surfaceContainer, colors.primaryContainer]
        : [colors.onPrimaryContainer, colors.primary];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          onPointerDown: (_) => _isUserTouching = true,
          onPointerUp: (_) => _isUserTouching = false,
          onPointerCancel: (_) => _isUserTouching = false,
          child: SizedBox(
            height: 154,
            child: PageView(
              controller: _pageController,
              onPageChanged: (page) => setState(() => _currentPage = page),
              children: [
                // Slide 1: Voice Assistant promo
                _BannerSlide(
                  gradientColors: gradientColors,
                  title: l10n.bannerSlide1Title,
                  subtitle: l10n.bannerSlide1Sub,
                  buttonLabel: l10n.bannerSlide1Btn,
                  onTap: () {
                    ref.read(selectedTabProvider.notifier).setTab(2);
                  },
                ),

                // Slide 2: Low Stock & Restock Orders
                _BannerSlide(
                  gradientColors: gradientColors,
                  title: widget.metrics.lowStockCount > 0
                      ? l10n.bannerSlide2LowStock(widget.metrics.lowStockCount)
                      : l10n.bannerSlide2Stocked,
                  subtitle: l10n.bannerSlide2Sub,
                  buttonLabel: l10n.bannerSlide2Btn,
                  onTap: () {
                    ref
                        .read(reportsTabSelectionProvider.notifier)
                        .selectTab(ReportsTabSelection.orders);
                    ref.read(selectedTabProvider.notifier).setTab(4);
                  },
                ),

                // Slide 3: Daily Report & Profit
                _BannerSlide(
                  gradientColors: gradientColors,
                  title: l10n.bannerSlide3Title,
                  subtitle: l10n.bannerSlide3Sub(
                    widget.metrics.todayEstimatedProfit.toInr(),
                  ),
                  buttonLabel: l10n.bannerSlide3Btn,
                  onTap: () {
                    ref
                        .read(reportsTabSelectionProvider.notifier)
                        .selectTab(ReportsTabSelection.reports);
                    ref.read(selectedTabProvider.notifier).setTab(4);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Page Indicator Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slideCount, (index) {
            final isSelected = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isSelected ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: isSelected
                    ? colors.primary
                    : colors.outline.withValues(alpha: 0.35),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _BannerSlide extends StatelessWidget {
  final List<Color> gradientColors;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onTap;

  const _BannerSlide({
    required this.gradientColors,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.3 : 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Faint Background Circles
                Positioned(
                  right: -25,
                  top: -25,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.onPrimary.withValues(alpha: 0.05),
                    ),
                  ),
                ),
                Positioned(
                  right: 35,
                  bottom: -35,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.onPrimary.withValues(alpha: 0.04),
                    ),
                  ),
                ),

                // Large Faint Microphone Icon
                Positioned(
                  right: 12,
                  bottom: -8,
                  child: Icon(
                    Icons.mic_rounded,
                    size: 96,
                    color: colors.onPrimary.withValues(alpha: 0.09),
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.onPrimary.withValues(alpha: 0.88),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.onPrimary,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: colors.shadow.withValues(alpha: 0.15),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                buttonLabel,
                                style: TextStyle(
                                  color: isDark
                                      ? colors.surface
                                      : colors.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: isDark
                                  ? colors.surface
                                  : colors.onPrimaryContainer,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
