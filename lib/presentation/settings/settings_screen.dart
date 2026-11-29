import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_language.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../data/ai/gemini_providers.dart';
import '../../data/database/database_seeder.dart';
import '../../data/repositories/providers.dart';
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;

    final currentLang = ref.watch(appLanguageProvider);
    final currentTheme = ref.watch(themeModeProvider);
    final assistantState = ref.watch(assistantNotifierProvider);
    final isGeminiOn = ref.watch(geminiEnabledProvider);
    final speedOption = ref.watch(speechSpeedProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 1. SHOP PROFILE
          _buildSectionHeader(
            context,
            l10n.shopProfileSection,
            Icons.storefront_rounded,
          ),
          Card(
            elevation: 0.5,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _shopNameController,
                    decoration: InputDecoration(
                      labelText: l10n.shopNameLabel,
                      prefixIcon: const Icon(Icons.store_rounded),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveProfile(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _ownerNameController,
                    decoration: InputDecoration(
                      labelText: l10n.ownerNameLabel,
                      prefixIcon: const Icon(Icons.person_rounded),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveProfile(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 2. LANGUAGE
          _buildSectionHeader(
            context,
            l10n.languageSection,
            Icons.translate_rounded,
          ),
          Card(
            elevation: 0.5,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 8.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 4.0,
                    ),
                    child: Text(
                      l10n.languageDescription,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Divider(),
                  for (final lang in AppLanguage.values)
                    RadioListTile<AppLanguage>(
                      title: Text(
                        lang.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        lang == AppLanguage.english
                            ? 'English UI & standard speech'
                            : 'தமிழ் வடிவமைப்பு & பேச்சு',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      value: lang,
                      groupValue: currentLang,
                      onChanged: (newLang) {
                        if (newLang != null) {
                          ref
                              .read(appLanguageProvider.notifier)
                              .setLanguage(newLang);
                          ref
                              .read(assistantNotifierProvider.notifier)
                              .setLanguage(newLang);
                        }
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 3. APPEARANCE
          _buildSectionHeader(
            context,
            l10n.appearanceSection,
            Icons.palette_outlined,
          ),
          Card(
            elevation: 0.5,
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: Text(l10n.themeLight),
                  subtitle: Text(l10n.themeLightDesc, style: const TextStyle(fontSize: 12)),
                  value: ThemeMode.light,
                  groupValue: currentTheme,
                  onChanged: (mode) {
                    if (mode != null) {
                      ref.read(themeModeProvider.notifier).setThemeMode(mode);
                    }
                  },
                ),
                RadioListTile<ThemeMode>(
                  title: Text(l10n.themeDark),
                  subtitle: Text(l10n.themeDarkDesc, style: const TextStyle(fontSize: 12)),
                  value: ThemeMode.dark,
                  groupValue: currentTheme,
                  onChanged: (mode) {
                    if (mode != null) {
                      ref.read(themeModeProvider.notifier).setThemeMode(mode);
                    }
                  },
                ),
                RadioListTile<ThemeMode>(
                  title: Text(l10n.themeSystem),
                  subtitle: Text(l10n.themeSystemDesc, style: const TextStyle(fontSize: 12)),
                  value: ThemeMode.system,
                  groupValue: currentTheme,
                  onChanged: (mode) {
                    if (mode != null) {
                      ref.read(themeModeProvider.notifier).setThemeMode(mode);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 4. VOICE & SPEECH
          _buildSectionHeader(
            context,
            l10n.voiceSection,
            Icons.record_voice_over_rounded,
          ),
          Card(
            elevation: 0.5,
            child: Column(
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
                ListTile(
                  leading: const Icon(Icons.speed_rounded),
                  title: Text(l10n.speechSpeed),
                  trailing: SegmentedButton<SpeechSpeedOption>(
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
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    assistantState.hasTamilVoice
                        ? Icons.check_circle_rounded
                        : Icons.warning_rounded,
                    color: assistantState.hasTamilVoice
                        ? semantics.success
                        : semantics.error,
                  ),
                  title: Text(l10n.tamilVoiceStatus),
                  subtitle: Text(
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
                  trailing: OutlinedButton(
                    onPressed: () {
                      ref
                          .read(assistantNotifierProvider.notifier)
                          .openAppSettingsAction();
                    },
                    child: Text(l10n.openTtsSettings),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.hearing_rounded),
                  title: Text(l10n.voiceTest),
                  subtitle: Text(l10n.voiceTestDesc, style: const TextStyle(fontSize: 12)),
                  trailing: ElevatedButton.icon(
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(l10n.voiceTest),
                    onPressed: () => _showVoiceTestDialog(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 5. AI ENGINE
          _buildSectionHeader(
            context,
            l10n.aiSection,
            Icons.auto_awesome_rounded,
          ),
          Card(
            elevation: 0.5,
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
                'Uses Gemini 2.5 Flash for natural speech rewrites and complex parsing',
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

          // 6. DATA MANAGEMENT
          _buildSectionHeader(context, l10n.dataSection, Icons.storage_rounded),
          Card(
            elevation: 0.5,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.restart_alt_rounded,
                    color: semantics.warning,
                  ),
                  title: Text(l10n.resetDemoData),
                  subtitle: Text(l10n.resetDemoDesc, style: const TextStyle(fontSize: 12)),
                  onTap: () => _confirmResetDemo(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.sync_rounded, color: colors.primary),
                  title: Text(l10n.reloadTodaySales),
                  subtitle: Text(l10n.reloadTodayDesc, style: const TextStyle(fontSize: 12)),
                  onTap: () => _confirmReloadToday(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 7. ABOUT
          _buildSectionHeader(
            context,
            l10n.aboutSection,
            Icons.info_outline_rounded,
          ),
          Card(
            elevation: 0.5,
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
                          Text(l10n.demoSubtitle, style: const TextStyle(fontSize: 12)),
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
                            Text(l10n.offlineSafeDesc, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colors.primary)),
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
                            Text(l10n.privacySafeDesc, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: semantics.success)),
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
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTextStyles.titleMedium.copyWith(
              color: colors.primary,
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

  Future<void> _confirmResetDemo(BuildContext context) async {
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

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await DatabaseSeeder(db).resetDatabase();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.resetDemoSuccess)),
        );
      }
    }
  }

  Future<void> _confirmReloadToday(BuildContext context) async {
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

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await DatabaseSeeder(db).reloadTodaySales();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.reloadTodaySuccess)),
        );
      }
    }
  }
}
