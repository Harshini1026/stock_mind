import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_date_formatter.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/app_database.dart';
import '../../domain/services/metrics_service.dart';
import '../../domain/voice/voice_providers.dart';
import '../billing/billing_screen.dart';
import '../common/common.dart';
import '../inventory/inventory_screen.dart';
import '../inventory/product_detail_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import '../shell/app_shell.dart';
import 'all_transactions_screen.dart';
import 'widgets/home_banner.dart';
import 'widgets/sale_detail_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(dashboardMetricsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: metricsAsync.when(
          loading: () => const _HomeLoadingState(),
          error: (err, stack) => _HomeErrorState(
            error: err.toString(),
            onRetry: () => ref.refresh(dashboardMetricsProvider),
          ),
          data: (metrics) => _HomeDashboardContent(metrics: metrics),
        ),
      ),
    );
  }
}

class _HomeDashboardContent extends ConsumerWidget {
  final DashboardMetrics metrics;

  const _HomeDashboardContent({required this.metrics});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final lang = ref.watch(appLanguageProvider);
    final profile = ref.watch(shopProfileProvider);
    final salesAsync = ref.watch(allSalesStreamProvider);
    final formattedDate =
        AppDateFormatter.formatHeaderDate(now, language: lang);

    final todayBillsCount = salesAsync.value?.where((sale) {
          final dt = sale.createdAt;
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        }).length ??
        0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, kNavBarBottomPadding),
      children: [
        // 1. HEADER (avatar, greeting + owner name, gear button, date)
        FadeSlideIn(
          offset: const Offset(0, 0.04),
          child: _HomeHeader(
            profile: profile,
            dateString: formattedDate,
          ),
        ),

        const SizedBox(height: 16),

        // 2. HERO CARD (navy gradient, shop_voice image blend, huge sales, trend chip, 56dp New Bill button)
        FadeSlideIn(
          offset: const Offset(0, 0.05),
          child: _HomeHeroCard(metrics: metrics),
        ),

        const SizedBox(height: 16),

        // 3. OVERVIEW CARD (sky tinted, 3 columns: Profit, Bills, Low Stock)
        FadeSlideIn(
          offset: const Offset(0, 0.06),
          child: _HomeOverviewCard(
            metrics: metrics,
            todayBillsCount: todayBillsCount,
          ),
        ),

        const SizedBox(height: 16),

        // 4. QUICK ACCESS (4 circular buttons: New Bill, Add stock, Restock, Reports)
        const FadeSlideIn(
          offset: Offset(0, 0.07),
          child: _HomeQuickAccessCard(),
        ),

        const SizedBox(height: 16),

        // 5. TALK CARD (sparkle icon badge, hint, gradient Start Talking pill)
        const FadeSlideIn(
          offset: Offset(0, 0.08),
          child: _HomeTalkCard(),
        ),

        const SizedBox(height: 16),

        // 6. BANNER CAROUSEL (3 slides, 170dp, radius 24, dots, touch pause)
        FadeSlideIn(
          offset: const Offset(0, 0.09),
          child: HomeBanner(metrics: metrics),
        ),

        const SizedBox(height: 20),

        // 7. LOW STOCK ALERTS (horizontal list max 5, navy first, View All opens inventory low-stock)
        const FadeSlideIn(
          offset: Offset(0, 0.10),
          child: _LowStockAlertsSection(),
        ),

        const SizedBox(height: 20),

        // 8. SALES TREND (smooth curved line chart with gradient fill, highlighted today, touch tooltip)
        FadeSlideIn(
          offset: const Offset(0, 0.11),
          child: _SalesTrendLineChartCard(salesPoints: metrics.salesLast7Days),
        ),

        const SizedBox(height: 20),

        // 9. RECENT TRANSACTIONS (latest 3 with icon tiles, View all opens All Transactions)
        FadeSlideIn(
          offset: const Offset(0, 0.12),
          child: _RecentTransactionsSection(
            transactions: metrics.recentTransactions,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 1. HEADER
// =============================================================================
class _HomeHeader extends StatelessWidget {
  final ShopProfile profile;
  final String dateString;

  const _HomeHeader({
    required this.profile,
    required this.dateString,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final lang = context.appLanguage;
    final hasName = (profile.customOwnerName != null &&
            profile.customOwnerName!.trim().isNotEmpty) ||
        (profile.customShopName != null &&
            profile.customShopName!.trim().isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar (opens Profile)
            PressableScale(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.primary,
                      colors.tertiary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: hasName
                    ? Text(
                        profile.initials,
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      )
                    : Icon(
                        Icons.storefront_rounded,
                        color: colors.onPrimary,
                        size: 24,
                      ),
              ),
            ),
            const SizedBox(width: 12),

            // Greeting + Owner Name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.greetingSubtitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    profile.getOwnerName(lang),
                    style: AppTextStyles.headlineLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      fontSize: 20,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Gear CircleIconButton (opens Settings)
            CircleIconButton(
              icon: Icons.settings_outlined,
              tooltip: l10n.settingsTitle,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Date below in small text
        Padding(
          padding: const EdgeInsets.only(left: 60),
          child: Text(
            dateString,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 2. HERO CARD
// =============================================================================
class _HomeHeroCard extends StatelessWidget {
  final DashboardMetrics metrics;

  const _HomeHeroCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final diff = metrics.todaySales - metrics.yesterdaySales;
    final isPositive = diff >= 0;
    final pctString = metrics.yesterdaySales > 0
        ? '${((diff.abs() / metrics.yesterdaySales) * 100).toStringAsFixed(0)}%'
        : (diff > 0 ? '+100%' : '0%');
    final trendLabel = l10n.trendVsYesterday(pctString);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        child: Stack(
          children: [
            // Background & Right-half blended image
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: HeroGradient.of(context),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 170,
              child: AppImage(
                assetPath: AppAssets.shopVoice,
                fallbackGradient: HeroGradient.of(context),
                overlayGradient: LinearGradient(
                  colors: [
                    AppColors.navy.withValues(alpha: 0.98),
                    AppColors.navy.withValues(alpha: 0.45),
                    Colors.transparent,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),

            // Content padding inside hero card
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Label & Trend
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.statTodaySales,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      StatTrendChip(
                        label: trendLabel,
                        isPositive: isPositive,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Huge Amount
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatRupees(metrics.todaySales),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Full-width light "New Bill" button (56dp, white bg, navy text, arrow icon)
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BillingScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.navy,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.point_of_sale_rounded,
                                size: 22,
                                color: AppColors.navy,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.newBillButton,
                                style: const TextStyle(
                                  color: AppColors.navy,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.navy.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 3. OVERVIEW CARD
// =============================================================================
class _HomeOverviewCard extends StatelessWidget {
  final DashboardMetrics metrics;
  final int todayBillsCount;

  const _HomeOverviewCard({
    required this.metrics,
    required this.todayBillsCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final profitColor = metrics.todayEstimatedProfit >= 0
        ? semantics.success
        : semantics.error;

    return TintedCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.insights_rounded,
                color: colors.primary,
                size: 28,
                iconSize: 16,
                radius: 8,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.todaysOverview,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              children: [
                // Estimated Profit
                Expanded(
                  child: _OverviewColumn(
                    icon: Icons.trending_up_rounded,
                    iconColor: profitColor,
                    value: formatRupees(metrics.todayEstimatedProfit),
                    valueColor: profitColor,
                    label: l10n.statEstimatedProfit,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 4,
                  endIndent: 4,
                  color: colors.outline.withValues(alpha: 0.2),
                ),
                // Bills Today
                Expanded(
                  child: _OverviewColumn(
                    icon: Icons.receipt_long_rounded,
                    iconColor: colors.primary,
                    value: '$todayBillsCount',
                    valueColor: colors.onSurface,
                    label: l10n.todayBills,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 4,
                  endIndent: 4,
                  color: colors.outline.withValues(alpha: 0.2),
                ),
                // Low Stock Count
                Expanded(
                  child: _OverviewColumn(
                    icon: Icons.warning_amber_rounded,
                    iconColor: metrics.lowStockCount > 0
                        ? semantics.error
                        : colors.primary,
                    value: '${metrics.lowStockCount}',
                    valueColor: metrics.lowStockCount > 0
                        ? semantics.error
                        : colors.onSurface,
                    label: l10n.statLowStockAlerts,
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

class _OverviewColumn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final Color valueColor;
  final String label;

  const _OverviewColumn({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.valueColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(
            icon: icon,
            color: iconColor,
            size: 32,
            iconSize: 16,
            radius: 8,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. QUICK ACCESS
// =============================================================================
class _HomeQuickAccessCard extends ConsumerWidget {
  const _HomeQuickAccessCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.flash_on_rounded,
                color: colors.primary,
                size: 28,
                iconSize: 16,
                radius: 8,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.quickAccess,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _QuickActionItem(
                icon: Icons.point_of_sale_rounded,
                label: l10n.newBillButton,
                color: colors.primary,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BillingScreen()),
                  );
                },
              ),
              _QuickActionItem(
                icon: Icons.mic_rounded,
                label: l10n.addStockVoice,
                color: colors.secondary,
                onTap: () {
                  ref.read(selectedTabProvider.notifier).setTab(2);
                },
              ),
              _QuickActionItem(
                icon: Icons.inventory_rounded,
                label: l10n.restockOrders,
                color: colors.tertiary,
                onTap: () {
                  ref.read(selectedTabProvider.notifier).setTab(4);
                },
              ),
              _QuickActionItem(
                icon: Icons.bar_chart_rounded,
                label: l10n.reportsTab,
                color: colors.primary,
                onTap: () {
                  ref.read(selectedTabProvider.notifier).setTab(4);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: PressableScale(
        onTap: onTap,
        child: Column(
          children: [
            CircleIconButton(
              icon: icon,
              iconColor: color,
              backgroundColor: color.withValues(alpha: 0.12),
              size: 48,
              iconSize: 22,
              onTap: onTap,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 5. TALK CARD
// =============================================================================
class _HomeTalkCard extends ConsumerWidget {
  const _HomeTalkCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconBadge(
            icon: Icons.auto_awesome_rounded,
            color: colors.primary,
            size: 44,
            iconSize: 22,
            radius: 12,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.talkToStockMind,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.talkHint,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PressableScale(
            onTap: () {
              ref.read(selectedTabProvider.notifier).setTab(2);
              ref.read(assistantNotifierProvider.notifier).tapMic();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: HeroGradient.of(context),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.mic_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.startTalking,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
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

// =============================================================================
// 7. LOW STOCK ALERTS
// =============================================================================
class _LowStockAlertsSection extends ConsumerWidget {
  const _LowStockAlertsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(allProductsStreamProvider);
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    return productsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (products) {
        final lowStockProducts = products
            .where((p) => p.stock <= p.safetyStock)
            .take(5)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitleRow(
              title: l10n.statLowStockAlerts,
              trailing: TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () {
                  ref
                      .read(inventoryFilterProvider.notifier)
                      .setFilter('low_stock');
                  ref.read(selectedTabProvider.notifier).setTab(1);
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
            const SizedBox(height: 10),
            if (lowStockProducts.isEmpty)
              TintedCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconBadge(
                      icon: Icons.check_circle_rounded,
                      color: context.semanticColors.success,
                      size: 36,
                      iconSize: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.allStockedUp,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 146,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: lowStockProducts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (ctx, i) {
                    final product = lowStockProducts[i];
                    return _LowStockCompactCard(
                      product: product,
                      isNavy: i == 0,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailScreen(productId: product.id),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LowStockCompactCard extends StatelessWidget {
  final Product product;
  final bool isNavy;
  final VoidCallback onTap;

  const _LowStockCompactCard({
    required this.product,
    required this.isNavy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isNavy
        ? AppColors.navy
        : (isDark ? colors.surfaceContainer : AppColors.lightSurfaceContainer);
    final textColor = isNavy ? Colors.white : colors.onSurface;
    final subtextColor =
        isNavy ? Colors.white.withValues(alpha: 0.8) : colors.onSurfaceVariant;

    final progress = product.safetyStock > 0
        ? (product.stock / (product.safetyStock * 1.5))
            .clamp(0.0, 1.0)
            .toDouble()
        : 0.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Container(
          width: 165,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(
              color: isNavy
                  ? Colors.white.withValues(alpha: 0.15)
                  : colors.outline.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top: Product Name & Alert Badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: semantics.error.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          '${product.stock.toStringAsFixed(0)} left',
                          style: TextStyle(
                            color: semantics.error,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.warning_amber_rounded,
                        color: semantics.error,
                        size: 16,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),

              // Bottom: Safety Stock & Progress Bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${product.stock.toStringAsFixed(0)} / ${product.safetyStock.toStringAsFixed(0)} ${product.unit}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: subtextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: isNavy
                          ? Colors.white.withValues(alpha: 0.2)
                          : colors.outline.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress < 0.33 ? semantics.error : semantics.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 8. SALES TREND (Curved LineChart with gradient fill & today highlighted)
// =============================================================================
class _SalesTrendLineChartCard extends StatelessWidget {
  final List<DailySalesPoint> salesPoints;

  const _SalesTrendLineChartCard({required this.salesPoints});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final lang = context.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (salesPoints.isEmpty) {
      return AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(l10n.noTransactionsYet)),
      );
    }

    double maxVal = 0.0;
    for (final p in salesPoints) {
      if (p.amount > maxVal) maxVal = p.amount;
    }
    final maxY = maxVal > 0 ? (maxVal * 1.3) : 1000.0;

    final spots = List.generate(
      salesPoints.length,
      (i) => FlSpot(i.toDouble(), salesPoints[i].amount),
    );

    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: Icons.show_chart_rounded,
                    color: colors.primary,
                    size: 28,
                    iconSize: 16,
                    radius: 8,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.salesTrend7Days,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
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
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                maxY: maxY,
                minY: 0,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => isDark
                        ? colors.surfaceContainerHighest
                        : colors.inverseSurface,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final point = salesPoints[spot.spotIndex];
                        final localizedDay = AppDateFormatter.weekdayNameShort(
                          point.date.weekday,
                          lang,
                        );
                        return LineTooltipItem(
                          '$localizedDay\n${formatRupees(point.amount)}',
                          TextStyle(
                            color: colors.onInverseSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 3,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: colors.outline.withValues(alpha: 0.15),
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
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
                          style: TextStyle(
                            fontSize: 9,
                            color: colors.onSurfaceVariant,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= salesPoints.length) {
                          return const SizedBox.shrink();
                        }
                        final point = salesPoints[index];
                        final dayLabel = AppDateFormatter.weekdayNameShort(
                          point.date.weekday,
                          lang,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Text(
                            dayLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: point.isToday
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: point.isToday
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: colors.primary,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          colors.primary.withValues(alpha: 0.28),
                          colors.primary.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final isToday = index == salesPoints.length - 1 ||
                            salesPoints[index].isToday;
                        if (isToday) {
                          return FlDotCirclePainter(
                            radius: 6,
                            color: colors.primary,
                            strokeWidth: 3,
                            strokeColor: Colors.white,
                          );
                        }
                        return FlDotCirclePainter(
                          radius: 3,
                          color: colors.primary.withValues(alpha: 0.7),
                          strokeWidth: 1,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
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

// =============================================================================
// 9. RECENT TRANSACTIONS
// =============================================================================
class _RecentTransactionsSection extends ConsumerWidget {
  final List<RecentTransactionItem> transactions;

  const _RecentTransactionsSection({required this.transactions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    if (transactions.isEmpty) {
      return AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: colors.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noTransactionsYet,
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
      );
    }

    final previewTransactions = transactions.take(3).toList();
    final timeFormatter = DateFormat('h:mm a');

    return AppCard(
      margin: EdgeInsets.zero,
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
          Divider(color: colors.outline.withValues(alpha: 0.15)),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: previewTransactions.length,
            separatorBuilder: (_, _) =>
                Divider(color: colors.outline.withValues(alpha: 0.12)),
            itemBuilder: (ctx, i) {
              final tx = previewTransactions[i];
              final isVoice = tx.sale.source.toLowerCase() == 'voice';

              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                onTap: () => showSaleDetailSheet(context, ref, tx.sale),
                leading: IconBadge(
                  icon: isVoice
                      ? Icons.record_voice_over_rounded
                      : Icons.point_of_sale_rounded,
                  color: isVoice ? colors.primary : colors.secondary,
                  size: 40,
                  iconSize: 20,
                  radius: 10,
                ),
                title: Text(
                  '${l10n.salePrefix}${tx.sale.id}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${timeFormatter.format(tx.sale.createdAt)} • ${tx.itemCount} ${l10n.itemsLabel} • ${l10n.formatPaymentMode(tx.sale.paymentMode)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                trailing: Text(
                  formatRupees(tx.sale.totalAmount),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: colors.onSurface,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// LOADING & ERROR STATES
// =============================================================================
class _HomeLoadingState extends StatelessWidget {
  const _HomeLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _HomeErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _HomeErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: colors.error),
            const SizedBox(height: 12),
            Text(
              l10n.failedToLoadDashboard,
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
