import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/services/metrics_service.dart';
import '../../domain/voice/voice.dart';
import '../billing/billing_screen.dart';
import '../common/common.dart';
import '../settings/settings_screen.dart';
import '../shell/app_shell.dart';
import 'all_transactions_screen.dart';
import 'widgets/home_banner.dart';
import 'widgets/sale_detail_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isAtTop = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final isTop = _scrollController.offset <= 20;
    if (isTop != _isAtTop) {
      setState(() => _isAtTop = isTop);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(dashboardMetricsProvider);

    return Scaffold(
      body: SafeArea(
        child: metricsAsync.when(
          loading: () => const _HomeLoadingState(),
          error: (err, stack) => _HomeErrorState(
            error: err.toString(),
            onRetry: () => ref.refresh(dashboardMetricsProvider),
          ),
          data: (metrics) => _HomeDashboardContent(
            metrics: metrics,
            scrollController: _scrollController,
          ),
        ),
      ),
      floatingActionButton: _ModernVoiceFab(isExpanded: _isAtTop),
    );
  }
}

class _HomeDashboardContent extends ConsumerWidget {
  final DashboardMetrics metrics;
  final ScrollController scrollController;

  const _HomeDashboardContent({
    required this.metrics,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final lang = ref.watch(appLanguageProvider);
    final profile = ref.watch(shopProfileProvider);
    final formattedDate = AppDateFormatter.formatHeaderDate(now, language: lang);
    final l10n = context.l10n;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: [
        // 1. Greeting Header with Owner/Shop Name, Date & Settings Button
        _GreetingHeader(
          greeting: l10n.ownerGreeting(profile.getOwnerName(lang)),
          dateString: formattedDate,
        ),

        const SizedBox(height: 12),

        // Prominent New Bill Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('home_new_bill_button'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BillingScreen()),
              );
            },
            icon: const Icon(Icons.point_of_sale_rounded, size: 22),
            label: Text(
              l10n.newBillButton,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // 2. Promotional & Status Carousel Banner
        HomeBanner(metrics: metrics),

        const SizedBox(height: 16),

        // 3. AI Daily Summary Card (Bilingual localized text)
        _AiSummaryCard(aiSummary: metrics.localizedSummary.forLanguage(lang)),

        const SizedBox(height: 20),

        // 4. Stat Cards in 2-Column Grid
        Text(
          l10n.keyMetrics,
          style: AppTextStyles.titleMedium,
        ),
        const SizedBox(height: 10),
        _MetricsGrid(metrics: metrics),

        const SizedBox(height: 24),

        // 5. 7-Day Sales Bar Chart with fl_chart
        _WeeklySalesChartCard(salesPoints: metrics.salesLast7Days),

        const SizedBox(height: 24),

        // 6. Recent Transactions List (Latest 3 Preview + "View all")
        _RecentTransactionsSection(transactions: metrics.recentTransactions),
      ],
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  final String greeting;
  final String dateString;

  const _GreetingHeader({
    required this.greeting,
    required this.dateString,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row 1: Store icon + greeting (full width) + Settings icon
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.storefront_rounded,
                color: colors.onPrimaryContainer,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                greeting,
                style: AppTextStyles.headlineLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                  fontSize: 20,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: l10n.settingsTitle,
              icon: Icon(Icons.settings_outlined, color: colors.onSurfaceVariant),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Row 2: Formatted date + offline pill
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                dateString,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.outline.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: semantics.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.offlineStore,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AiSummaryCard extends StatelessWidget {
  final String aiSummary;

  const _AiSummaryCard({required this.aiSummary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 0,
      color: isDark ? colors.surfaceContainer : colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark ? colors.primaryContainer : colors.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: colors.onPrimaryContainer,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  context.l10n.dailyStorePulse,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              aiSummary,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  final DashboardMetrics metrics;

  const _MetricsGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final hasLowStock = metrics.lowStockCount > 0;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;

    final containerBg = isDark
        ? colors.surfaceContainerHigh
        : colors.primaryContainer.withValues(alpha: 0.45);

    return Column(
      children: [
        // Row 1: Today's Sales & Total Revenue
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.today_rounded,
                iconColor: colors.primary,
                iconBgColor: containerBg,
                title: l10n.statTodaySales,
                value: metrics.todaySales.toInrCompact(),
                subtitle: l10n.vsYesterday,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.account_balance_wallet_rounded,
                iconColor: colors.secondary,
                iconBgColor: containerBg,
                title: l10n.totalRevenue,
                value: metrics.totalRevenue.toInrCompact(),
                subtitle: l10n.thirtyDayRecorded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Row 2: Estimated Profit & Total Products
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.trending_up_rounded,
                iconColor: semantics.success,
                iconBgColor: semantics.successContainer,
                title: l10n.statEstimatedProfit,
                value: metrics.todayEstimatedProfit.toInrCompact(),
                subtitle: l10n.afterCostExpenses,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.inventory_2_rounded,
                iconColor: colors.tertiary,
                iconBgColor: containerBg,
                title: l10n.totalProducts,
                value: '${metrics.totalProducts} Items',
                subtitle: l10n.activeInventory,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Row 3: Low-Stock Products with StatusChip
        _MetricCard(
          icon: Icons.warning_amber_rounded,
          iconColor: hasLowStock ? semantics.error : semantics.success,
          iconBgColor: hasLowStock ? semantics.errorContainer : semantics.successContainer,
          title: l10n.lowStockProducts,
          value: '${metrics.lowStockCount} Products',
          subtitle: hasLowStock ? l10n.requiresRestocking : l10n.allHealthyStock,
          accentColor: hasLowStock ? semantics.error : null,
          badge: hasLowStock
              ? StatusChip.lowStock(label: '${metrics.lowStockCount} ${l10n.needRestock}', isCompact: true)
              : StatusChip.ok(label: l10n.allHealthy, isCompact: true),
        ),
      ],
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
  final Color? accentColor;
  final Widget? badge;

  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.value,
    required this.subtitle,
    this.accentColor,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(
          color: accentColor != null
              ? accentColor!.withValues(alpha: 0.5)
              : colors.outline.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                ?badge,
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: accentColor ?? colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.headlineMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: accentColor ?? colors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklySalesChartCard extends StatelessWidget {
  final List<DailySalesPoint> salesPoints;

  const _WeeklySalesChartCard({required this.salesPoints});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (salesPoints.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(child: Text(l10n.noTransactionsYet)),
        ),
      );
    }

    double maxVal = 0.0;
    for (final p in salesPoints) {
      if (p.amount > maxVal) maxVal = p.amount;
    }
    final maxY = maxVal > 0 ? (maxVal * 1.25) : 1000.0;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.salesTrend7Days,
                      style: AppTextStyles.titleMedium.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.salesTrend7Days,
                      style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    l10n.today,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) => isDark ? colors.surfaceContainerHighest : colors.inverseSurface,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final point = salesPoints[groupIndex];
                        final localizedDay = AppDateFormatter.weekdayNameShort(
                          point.date.weekday,
                          context.appLanguage,
                        );
                        return BarTooltipItem(
                          '$localizedDay\n${point.amount.toInrCompact()}',
                          TextStyle(
                            color: colors.onInverseSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (value, meta) {
                          if (value == 0 || value >= maxY * 0.95) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            '₹${(value / 1000).toStringAsFixed(1)}k',
                            style: TextStyle(fontSize: 9, color: colors.onSurfaceVariant),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= salesPoints.length) {
                            return const SizedBox.shrink();
                          }
                          final point = salesPoints[index];
                          final localizedDay = AppDateFormatter.weekdayNameShort(
                            point.date.weekday,
                            context.appLanguage,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              localizedDay,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: point.isToday ? FontWeight.w800 : FontWeight.w500,
                                color: point.isToday ? colors.primary : colors.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 3,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: colors.outline.withValues(alpha: 0.25),
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(salesPoints.length, (i) {
                    final point = salesPoints[i];
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: point.amount,
                          color: point.isToday ? colors.primary : colors.secondary.withValues(alpha: 0.45),
                          width: 20,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentTransactionsSection extends ConsumerWidget {
  final List<RecentTransactionItem> transactions;

  const _RecentTransactionsSection({required this.transactions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;

    if (transactions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Icon(Icons.receipt_long_outlined,
                  size: 40,
                  color: colors.onSurfaceVariant.withValues(alpha: 0.4)),
              const SizedBox(height: 8),
              Text(
                l10n.noTransactionsYet,
                style: AppTextStyles.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    final previewTransactions = transactions.take(3).toList();
    final timeFormatter = DateFormat('h:mm a');
    final lang = context.appLanguage;

    return Card(
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitleRow(
              title: l10n.recentTransactions,
              trailing: TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AllTransactionsScreen(),
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.viewAllShort,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: previewTransactions.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = previewTransactions[index];
                final isToday = MetricsService.isSameDay(
                    item.sale.createdAt, DateTime.now());
                final timeDisplay = isToday
                    ? '${l10n.today}, ${timeFormatter.format(item.sale.createdAt)}'
                    : AppDateFormatter.formatDateTime(item.sale.createdAt,
                        language: lang);

                final isVoice = item.sale.source == 'voice';
                final paymentMode = l10n.formatPaymentMode(item.sale.paymentMode);

                return ListTile(
                  onTap: () => showSaleDetailSheet(context, ref, item.sale),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isVoice
                          ? colors.primaryContainer
                          : colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isVoice ? Icons.mic_rounded : Icons.receipt_rounded,
                      color: isVoice ? colors.primary : colors.onSurfaceVariant,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    '${l10n.salePrefix}${item.sale.id}',
                    style: AppTextStyles.titleMedium.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '$timeDisplay • ${l10n.itemsCount(item.itemCount)} • $paymentMode',
                    style: AppTextStyles.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    item.sale.totalAmount.toInr(),
                    style: AppTextStyles.titleMedium.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ModernVoiceFab extends ConsumerStatefulWidget {
  final bool isExpanded;

  const _ModernVoiceFab({required this.isExpanded});

  @override
  ConsumerState<_ModernVoiceFab> createState() => _ModernVoiceFabState();
}

class _ModernVoiceFabState extends ConsumerState<_ModernVoiceFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOutSine,
    );
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;

    // Pause pulsing animation when Home tab is not visible
    final currentTab = ref.watch(selectedTabProvider);
    final isHomeVisible = currentTab == 0;
    if (isHomeVisible) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
      }
    }

    final gradientColors = isDark
        ? [colors.primary, colors.primaryContainer]
        : [colors.primary, colors.onPrimaryContainer];

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final pulseVal = _pulseAnimation.value;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: colors.primary
                    .withValues(alpha: 0.28 * (1.0 - pulseVal * 0.45)),
                blurRadius: 10 + pulseVal * 10,
                spreadRadius: 2 + pulseVal * 4,
              ),
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(32),
        child: InkWell(
          borderRadius: BorderRadius.circular(32),
          onTap: () {
            if (ref.read(autoStartVoiceOnHomeMicTapProvider)) {
              ref.read(autoStartVoiceOnAssistantTabProvider.notifier).trigger();
            }
            ref.read(selectedTabProvider.notifier).setTab(2);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            height: 64,
            padding: EdgeInsets.symmetric(
              horizontal: widget.isExpanded ? 20 : 18,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.mic_rounded,
                  size: 28,
                  color: colors.onPrimary,
                ),
                if (widget.isExpanded) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.askStockMind,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colors.onPrimary,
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
    );
  }
}

class _HomeLoadingState extends StatelessWidget {
  const _HomeLoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(context.l10n.loadingDashboard, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }
}

class _HomeErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _HomeErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: context.semanticColors.error),
            const SizedBox(height: 12),
            Text(context.l10n.failedToLoadDashboard, style: AppTextStyles.headlineMedium),
            const SizedBox(height: 8),
            Text(error, style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
