import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../data/ai/gemini_providers.dart';
import '../../data/database/database_seeder.dart';
import '../../data/repositories/providers.dart';
import '../../domain/services/domain_providers.dart';
import '../../domain/services/metrics_service.dart';
import '../../domain/voice/voice_models.dart';
import '../../domain/voice/voice_providers.dart';
import '../assistant/settings/assistant_settings_screen.dart';

enum SpeechSpeedOption {
  slow(0.38),
  normal(0.48),
  fast(0.60);

  final double rate;
  const SpeechSpeedOption(this.rate);
}

class SpeechSpeedNotifier extends Notifier<SpeechSpeedOption> {
  @override
  SpeechSpeedOption build() => SpeechSpeedOption.normal;

  void setSpeed(SpeechSpeedOption speed) => state = speed;
}

final speechSpeedProvider =
    NotifierProvider<SpeechSpeedNotifier, SpeechSpeedOption>(
      SpeechSpeedNotifier.new,
    );

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _shopNameController;
  late TextEditingController _ownerNameController;
  Object? _lastError;
  StackTrace? _lastStack;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(shopProfileProvider);
    _shopNameController = TextEditingController(text: profile.shopName);
    _ownerNameController = TextEditingController(text: profile.ownerName);
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _ownerNameController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    ref
        .read(shopProfileProvider.notifier)
        .updateProfile(
          shopName: _shopNameController.text,
          ownerName: _ownerNameController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: _lastError != null
          ? _buildErrorView(context)
          : _buildSafeBody(context),
    );
  }

  Widget _buildSafeBody(BuildContext context) {
    try {
      return _buildSettingsList(context);
    } catch (e, stack) {
      debugPrint('SettingsScreen build error: $e\n$stack');
      setState(() {
        _lastError = e;
        _lastStack = stack;
      });
      return _buildErrorView(context);
    }
  }

  Widget _buildErrorView(BuildContext context) {
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Card(
          color: semantics.errorContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: semantics.error,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.appLanguage == AppLanguage.tamil
                            ? 'அமைப்புகள் பக்கத்தில் பிழை ஏற்பட்டது'
                            : 'Settings Screen Error',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: semantics.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '$_lastError',
                  style: TextStyle(
                    fontSize: 13,
                    color: semantics.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_lastStack != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '$_lastStack',
                    style: TextStyle(
                      fontSize: 11,
                      color: semantics.onErrorContainer,
                    ),
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _lastError = null;
                      _lastStack = null;
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final currentLang = ref.watch(appLanguageProvider);
    final currentTheme = ref.watch(themeModeProvider);
    final assistantState = ref.watch(assistantNotifierProvider);
    final isGeminiOn = ref.watch(geminiEnabledProvider);
    final speedOption = ref.watch(speechSpeedProvider);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // =====================================================================
        // 1. LANGUAGE (Grouped Card with full-width Segmented selector)
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.languageSection,
          Icons.translate_rounded,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.languageDescription,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<AppLanguage>(
                    segments: [
                      ButtonSegment(
                        value: AppLanguage.english,
                        label: Text(AppLanguage.english.displayName),
                        icon: const Icon(Icons.language_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: AppLanguage.tamil,
                        label: Text(AppLanguage.tamil.displayName),
                        icon: const Icon(Icons.translate_rounded, size: 18),
                      ),
                    ],
                    selected: {currentLang},
                    onSelectionChanged: (set) {
                      final newLang = set.first;
                      ref
                          .read(appLanguageProvider.notifier)
                          .setLanguage(newLang);
                      ref
                          .read(assistantNotifierProvider.notifier)
                          .setLanguage(newLang);
                    },
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: colors.primaryContainer,
                      selectedForegroundColor: colors.onPrimaryContainer,
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // =====================================================================
        // 2. SHOP PROFILE (Grouped Card)
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.shopProfileSection,
          Icons.storefront_rounded,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _shopNameController,
                  decoration: InputDecoration(
                    labelText: l10n.shopNameLabel,
                    prefixIcon: const Icon(Icons.store_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (_) => _saveProfile(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ownerNameController,
                  decoration: InputDecoration(
                    labelText: l10n.ownerNameLabel,
                    prefixIcon: const Icon(Icons.person_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (_) => _saveProfile(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // =====================================================================
        // 3. APPEARANCE (Grouped Card with full-width Segmented selector)
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.appearanceSection,
          Icons.palette_outlined,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(l10n.themeLight),
                        icon: const Icon(Icons.light_mode_outlined, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(l10n.themeDark),
                        icon: const Icon(Icons.dark_mode_outlined, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(l10n.themeSystem),
                        icon: const Icon(
                          Icons.brightness_auto_outlined,
                          size: 18,
                        ),
                      ),
                    ],
                    selected: {currentTheme},
                    onSelectionChanged: (set) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(set.first);
                    },
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: colors.primaryContainer,
                      selectedForegroundColor: colors.onPrimaryContainer,
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // =====================================================================
        // 4. VOICE & ASSISTANT (Vertical layout: full-width segmented speed)
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.voiceSection,
          Icons.record_voice_over_rounded,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.volume_off_rounded),
                  title: Text(l10n.muteVoice),
                  subtitle: Text(
                    l10n.muteVoiceDesc,
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: assistantState.isMuted,
                  onChanged: (_) {
                    ref.read(assistantNotifierProvider.notifier).toggleMute();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.mic_none_rounded),
                  title: Text(l10n.autoListen),
                  subtitle: Text(
                    l10n.autoListenDesc,
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: assistantState.autoListenAfterQuestions,
                  onChanged: (_) {
                    ref
                        .read(assistantNotifierProvider.notifier)
                        .toggleAutoListen();
                  },
                ),
                const Divider(height: 1),

                // Speech Speed in full-width vertical layout below title
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.speed_rounded,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            l10n.speechSpeed,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<SpeechSpeedOption>(
                          segments: [
                            ButtonSegment(
                              value: SpeechSpeedOption.slow,
                              label: Text(l10n.speechSpeedSlow),
                            ),
                            ButtonSegment(
                              value: SpeechSpeedOption.normal,
                              label: Text(l10n.speechSpeedNormal),
                            ),
                            ButtonSegment(
                              value: SpeechSpeedOption.fast,
                              label: Text(l10n.speechSpeedFast),
                            ),
                          ],
                          selected: {speedOption},
                          onSelectionChanged: (set) {
                            ref
                                .read(speechSpeedProvider.notifier)
                                .setSpeed(set.first);
                          },
                          style: SegmentedButton.styleFrom(
                            selectedBackgroundColor: colors.primaryContainer,
                            selectedForegroundColor: colors.onPrimaryContainer,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Tamil Voice Status
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            assistantState.hasTamilVoice
                                ? Icons.check_circle_rounded
                                : Icons.warning_rounded,
                            color: assistantState.hasTamilVoice
                                ? semantics.success
                                : semantics.error,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tamilVoiceStatus,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  assistantState.hasTamilVoice
                                      ? l10n.voiceInstalled
                                      : l10n.voiceMissing,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: assistantState.hasTamilVoice
                                        ? semantics.success
                                        : semantics.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            ref
                                .read(assistantNotifierProvider.notifier)
                                .openAppSettingsAction();
                          },
                          child: Text(l10n.openTtsSettings),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Voice Test
                ListTile(
                  leading: const Icon(Icons.hearing_rounded),
                  title: Text(l10n.voiceTest),
                  subtitle: Text(
                    l10n.voiceTestDesc,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: ElevatedButton.icon(
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(l10n.voiceTest),
                    onPressed: () => _showVoiceTestDialog(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // =====================================================================
        // 5. AI ENGINE (Gemini)
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.aiSection,
          Icons.auto_awesome_rounded,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            leading: Icon(
              Icons.smart_toy_rounded,
              color: isGeminiOn ? colors.primary : colors.onSurfaceVariant,
            ),
            title: Text(
              isGeminiOn ? l10n.aiStatusEnabled : l10n.aiStatusDisabled,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              context.appLanguage == AppLanguage.tamil
                  ? 'இயற்கையான பேச்சு மற்றும் உரையாடலுக்கு Gemini 2.5 Flash பயன்படுத்துகிறது'
                  : 'Uses Gemini 2.5 Flash for natural speech and complex dialogue',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AssistantSettingsScreen(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),

        // =====================================================================
        // 6. DANGER ZONE / DATA MANAGEMENT (Grouped Card with Warning Header)
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.dataSection,
          Icons.warning_amber_rounded,
          headerColor: semantics.warning,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: semantics.warning.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  Icons.restart_alt_rounded,
                  color: semantics.warning,
                ),
                title: Text(
                  l10n.resetDemoData,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.resetDemoDesc,
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: _confirmResetDemo,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.sync_rounded, color: colors.primary),
                title: Text(
                  l10n.reloadTodaySales,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.reloadTodayDesc,
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: _confirmReloadToday,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // =====================================================================
        // 7. ABOUT & PRIVACY
        // =====================================================================
        _buildSectionHeader(
          context,
          l10n.aboutSection,
          Icons.info_outline_rounded,
        ),
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appVersion,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          l10n.demoSubtitle,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colors.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.offlineSafeDesc,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.offlineNote,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.security_rounded,
                            size: 16,
                            color: semantics.success,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.privacySafeDesc,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: semantics.success,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.privacyNote,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon, {
    Color? headerColor,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = headerColor ?? colors.primary;

    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTextStyles.titleMedium.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _showVoiceTestDialog(BuildContext context) {
    final notifier = ref.read(assistantNotifierProvider.notifier);
    final l10n = context.l10n;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.voiceTest),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.volume_up_rounded),
              label: Text(l10n.testEnglish),
              onPressed: () => notifier.runVoiceTest(AppLanguage.english),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.volume_up_rounded),
              label: Text(l10n.testTamil),
              onPressed: () => notifier.runVoiceTest(AppLanguage.tamil),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmResetDemo() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.resetDemoData),
        content: Text(l10n.resetDemoConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final db = ref.read(appDatabaseProvider);
    await DatabaseSeeder(db).resetDatabase();

    // Invalidate all stream and calculation providers so Home, Insights, and Reports update immediately
    ref.invalidate(allProductsStreamProvider);
    ref.invalidate(allSalesStreamProvider);
    ref.invalidate(allSaleItemsStreamProvider);
    ref.invalidate(allExpensesStreamProvider);
    ref.invalidate(dashboardMetricsProvider);
    ref.invalidate(sevenDaySalesTrendProvider);
    ref.invalidate(bestSellersInsightsProvider);
    ref.invalidate(salesComparisonProvider);
    ref.invalidate(businessSuggestionsProvider);
    ref.invalidate(reorderSuggestionsProvider);

    if (mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.resetDemoSuccess)));
    }
  }

  Future<void> _confirmReloadToday() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.reloadTodaySales),
        content: Text(l10n.reloadTodayDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final db = ref.read(appDatabaseProvider);
    await DatabaseSeeder(db).reloadTodaySales();

    // Invalidate all stream and calculation providers so Home, Insights, and Reports update immediately
    ref.invalidate(allProductsStreamProvider);
    ref.invalidate(allSalesStreamProvider);
    ref.invalidate(allSaleItemsStreamProvider);
    ref.invalidate(allExpensesStreamProvider);
    ref.invalidate(dashboardMetricsProvider);
    ref.invalidate(sevenDaySalesTrendProvider);
    ref.invalidate(bestSellersInsightsProvider);
    ref.invalidate(salesComparisonProvider);
    ref.invalidate(businessSuggestionsProvider);
    ref.invalidate(reorderSuggestionsProvider);

    if (mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.reloadTodaySuccess)));
    }
  }
}
