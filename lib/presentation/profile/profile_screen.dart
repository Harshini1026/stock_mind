import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/services/metrics_service.dart';
import '../common/common.dart';
import '../settings/settings_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(shopProfileProvider);
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final salesAsync = ref.watch(allSalesStreamProvider);
    final currentLang = context.appLanguage;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Calculate today's bills count
    final now = DateTime.now();
    final todayBillsCount = salesAsync.value?.where((sale) {
          final dt = sale.createdAt;
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        }).length ??
        0;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // 1. Navy Gradient Card Header with profile_cover AppImage overlay & rounded bottom
          SliverToBoxAdapter(
            child: _ProfileHeader(
              profile: profile,
              onEditTap: () => _showEditProfileSheet(context, ref, profile),
            ),
          ),

          // 2. Body Content
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 3 stats in columns separated by thin dividers
                _ShopGlanceCard(
                  metricsAsync: metricsAsync,
                  todayBillsCount: todayBillsCount,
                ),

                const SizedBox(height: 16),

                // Preferences Card (Language toggle & Dark Mode switch)
                _PreferencesCard(
                  currentLang: currentLang,
                  isDark: isDark,
                  onLanguageChanged: (lang) {
                    ref.read(appLanguageProvider.notifier).setLanguage(lang);
                  },
                  onThemeToggled: (enableDark) {
                    ref.read(themeModeProvider.notifier).setThemeMode(
                          enableDark ? ThemeMode.dark : ThemeMode.light,
                        );
                  },
                ),

                const SizedBox(height: 16),

                // Menu List with IconBadges and Chevrons
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: IconBadge(
                          icon: Icons.settings_outlined,
                          color: colors.primary,
                        ),
                        title: Text(
                          context.l10n.settingsTitle,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                      ),
                      Divider(
                        height: 1,
                        indent: 64,
                        color: colors.outline.withValues(alpha: 0.15),
                      ),
                      ListTile(
                        leading: IconBadge(
                          icon: Icons.info_outline_rounded,
                          color: colors.secondary,
                        ),
                        title: Text(
                          context.l10n.aboutStockMind,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                        onTap: () => _showAboutDialog(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Privacy Note Container
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(
                      color: colors.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge(
                        icon: Icons.shield_outlined,
                        color: colors.primary,
                        size: 34,
                        iconSize: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.allDataStaysOnPhone,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.l10n.privacyNote,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProfileSheet(
    BuildContext context,
    WidgetRef ref,
    ShopProfile profile,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditProfileSheet(profile: profile),
    );
  }

  void _showAboutDialog(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(10),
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
                'StockMind',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.appVersion,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.offlineNote,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.privacyNote,
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final ShopProfile profile;
  final VoidCallback onEditTap;

  const _ProfileHeader({
    required this.profile,
    required this.onEditTap,
  });

  String _getShopTypeLabel(String? type, UiStringsResolver l10n) {
    switch (type?.toLowerCase()) {
      case 'provision':
        return l10n.shopTypeProvision;
      case 'bakery':
        return l10n.shopTypeBakery;
      case 'other':
        return l10n.shopTypeOther;
      case 'grocery':
      default:
        return l10n.shopTypeGrocery;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.appLanguage;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final hasCustomName =
        (profile.customOwnerName != null &&
            profile.customOwnerName!.trim().isNotEmpty) ||
        (profile.customShopName != null &&
            profile.customShopName!.trim().isNotEmpty);

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: Stack(
          children: [
            // Background Image with gradient fallback & overlay
            Positioned.fill(
              child: AppImage(
                assetPath: AppAssets.profileCover,
                fallbackGradient: HeroGradient.of(context),
                overlayGradient: LinearGradient(
                  colors: [
                    AppColors.midnight.withValues(alpha: 0.55),
                    AppColors.navy.withValues(alpha: 0.92),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),

            // Content on top of background
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Bar: Back button, Title, and Edit Icon button
                    Row(
                      children: [
                        CircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          iconColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          tooltip: l10n.close,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.profileTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        CircleIconButton(
                          icon: Icons.edit_outlined,
                          iconColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          tooltip: l10n.editProfile,
                          onTap: onEditTap,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Avatar, Names & Shop Type Chip
                    Row(
                      children: [
                        // Large circular avatar with initials on gradient (storefront fallback)
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                AppColors.deepBlue,
                                AppColors.lightBlue,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: hasCustomName
                              ? Text(
                                  profile.initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                )
                              : const Icon(
                                  Icons.storefront_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.getOwnerName(lang),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.getShopName(lang),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),

                              // Shop type chip
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.35),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      _getShopTypeLabel(profile.shopType, l10n),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (profile.phone != null &&
                                      profile.phone!.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                      child: Text(
                                        profile.phone!,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.9),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopGlanceCard extends StatelessWidget {
  final AsyncValue<DashboardMetrics> metricsAsync;
  final int todayBillsCount;

  const _ShopGlanceCard({
    required this.metricsAsync,
    required this.todayBillsCount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: l10n.shopAtAGlance,
          ),
          const SizedBox(height: 12),
          metricsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, _) => Text(
              l10n.failedToLoadDashboard,
              style: TextStyle(color: colors.error, fontSize: 13),
            ),
            data: (metrics) {
              return IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _GlanceStatColumn(
                        icon: Icons.inventory_2_outlined,
                        label: l10n.totalProducts,
                        value: '${metrics.totalProducts}',
                        color: colors.primary,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      indent: 8,
                      endIndent: 8,
                      color: colors.outline.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _GlanceStatColumn(
                        icon: Icons.trending_up_rounded,
                        label: l10n.statTodaySales,
                        value: formatRupees(metrics.todaySales),
                        color: colors.secondary,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      indent: 8,
                      endIndent: 8,
                      color: colors.outline.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _GlanceStatColumn(
                        icon: Icons.receipt_long_rounded,
                        label: l10n.todayBills,
                        value: '$todayBillsCount',
                        color: colors.tertiary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GlanceStatColumn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _GlanceStatColumn({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(
            icon: icon,
            color: color,
            size: 36,
            iconSize: 18,
            radius: 10,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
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

class _PreferencesCard extends StatelessWidget {
  final AppLanguage currentLang;
  final bool isDark;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final ValueChanged<bool> onThemeToggled;

  const _PreferencesCard({
    required this.currentLang,
    required this.isDark,
    required this.onLanguageChanged,
    required this.onThemeToggled,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: l10n.preferences,
          ),
          const SizedBox(height: 16),

          // Language Selector Row
          Row(
            children: [
              IconBadge(
                icon: Icons.translate_rounded,
                color: colors.primary,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.languageSection,
                  style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                ),
              ),
              SegmentedButton<AppLanguage>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: AppLanguage.english,
                    label: Text('English', style: TextStyle(fontSize: 12)),
                  ),
                  ButtonSegment(
                    value: AppLanguage.tamil,
                    label: Text('தமிழ்', style: TextStyle(fontSize: 12)),
                  ),
                ],
                selected: {currentLang},
                onSelectionChanged: (selected) {
                  if (selected.isNotEmpty) {
                    onLanguageChanged(selected.first);
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 12),
          Divider(color: colors.outline.withValues(alpha: 0.15)),
          const SizedBox(height: 4),

          // Dark Mode Switch Row
          Row(
            children: [
              IconBadge(
                icon: isDark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                color: colors.secondary,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appearanceSection,
                      style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isDark ? l10n.themeDark : l10n.themeLight,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: isDark,
                onChanged: onThemeToggled,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  final ShopProfile profile;

  const _EditProfileSheet({required this.profile});

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ownerController;
  late final TextEditingController _shopController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late String _selectedShopType;

  @override
  void initState() {
    super.initState();
    _ownerController =
        TextEditingController(text: widget.profile.customOwnerName ?? '');
    _shopController =
        TextEditingController(text: widget.profile.customShopName ?? '');
    _phoneController =
        TextEditingController(text: widget.profile.phone ?? '');
    _addressController =
        TextEditingController(text: widget.profile.address ?? '');
    _selectedShopType = widget.profile.shopType ?? 'grocery';
  }

  @override
  void dispose() {
    _ownerController.dispose();
    _shopController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    ref.read(shopProfileProvider.notifier).updateProfile(
          ownerName: _ownerController.text.trim(),
          shopName: _shopController.text.trim(),
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          shopType: _selectedShopType,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 16,
        left: 20,
        right: 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                l10n.editProfile,
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 20),

              // Owner Name Field
              TextFormField(
                controller: _ownerController,
                decoration: InputDecoration(
                  labelText: l10n.ownerNameLabel,
                  hintText: l10n.ownerNameHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              // Shop Name Field
              TextFormField(
                controller: _shopController,
                decoration: InputDecoration(
                  labelText: l10n.shopNameLabel,
                  hintText: l10n.shopNameHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.storefront_outlined),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              // Phone Field (10 Digits, optional)
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.phoneLabel,
                  hintText: l10n.phoneHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return null;
                  final trimmed = val.trim();
                  if (!RegExp(r'^\d{10}$').hasMatch(trimmed)) {
                    return l10n.invalidPhone;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Address Field
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.addressLabel,
                  hintText: l10n.addressHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // Shop Type Selector
              Text(
                l10n.shopTypeLabel,
                style: AppTextStyles.labelMedium.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.shopTypeGrocery),
                    selected: _selectedShopType == 'grocery',
                    onSelected: (sel) {
                      if (sel) setState(() => _selectedShopType = 'grocery');
                    },
                  ),
                  ChoiceChip(
                    label: Text(l10n.shopTypeProvision),
                    selected: _selectedShopType == 'provision',
                    onSelected: (sel) {
                      if (sel) setState(() => _selectedShopType = 'provision');
                    },
                  ),
                  ChoiceChip(
                    label: Text(l10n.shopTypeBakery),
                    selected: _selectedShopType == 'bakery',
                    onSelected: (sel) {
                      if (sel) setState(() => _selectedShopType = 'bakery');
                    },
                  ),
                  ChoiceChip(
                    label: Text(l10n.shopTypeOther),
                    selected: _selectedShopType == 'other',
                    onSelected: (sel) {
                      if (sel) setState(() => _selectedShopType = 'other');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Save Button
              FilledButton.icon(
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n.save),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
