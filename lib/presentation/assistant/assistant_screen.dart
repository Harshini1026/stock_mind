import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import '../../data/database/database_seeder.dart';
import '../../data/repositories/providers.dart';
import '../../domain/voice/voice.dart';
import 'settings/assistant_settings_screen.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/large_mic_button.dart';
import 'widgets/suggestion_chips_bar.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSubmitText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final notifier = ref.read(assistantNotifierProvider.notifier);
    notifier.processUserQuery(text);

    _textController.clear();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final state = ref.watch(assistantNotifierProvider);
    final notifier = ref.read(assistantNotifierProvider.notifier);

    // Auto-scroll when messages length changes or active listening begins
    ref.listen(assistantNotifierProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length ||
          (prev?.status != AssistantStatus.listening &&
              next.status == AssistantStatus.listening)) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistant'),
        actions: [
          // Mute / Unmute TTS Toggle
          IconButton(
            tooltip: state.isMuted ? 'Unmute voice' : 'Mute voice',
            icon: Icon(
              state.isMuted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
            ),
            onPressed: notifier.toggleMute,
          ),

          // Language Selector Chip (Tamil vs English/Tanglish)
          _buildLanguageSelector(state, notifier),

          // Menu popup
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'settings') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AssistantSettingsScreen(),
                  ),
                );
              } else if (value == 'theme') {
                _showThemeSelector(context);
              } else if (value == 'voice_test') {
                _showVoiceTestDialog(context, notifier);
              } else if (value == 'clear') {
                notifier.clearChat();
              } else if (value == 'reload_today') {
                _confirmReloadToday();
              } else if (value == 'reset_demo') {
                _confirmResetDemo();
              }
            },
            itemBuilder: (ctx) {
              return [
                const PopupMenuItem<String>(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('AI Settings'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'theme',
                  child: Row(
                    children: [
                      Icon(Icons.palette_outlined, size: 20),
                      SizedBox(width: 8),
                      Text('Appearance'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'voice_test',
                  child: Row(
                    children: [
                      Icon(Icons.record_voice_over_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('Voice Test'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'clear',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('Clear Chat'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem<String>(
                  value: 'reload_today',
                  child: Row(
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      const Text("Reload Today's Sales"),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'reset_demo',
                  child: Row(
                    children: [
                      Icon(
                        Icons.restore_rounded,
                        size: 20,
                        color: semantics.error,
                      ),
                      const SizedBox(width: 8),
                      const Text('Reset Demo Data'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Tamil voice missing banner
            if (state.tamilVoiceBanner != null)
              _buildTamilVoiceBanner(state),

            // Warning banners for missing locales/voices if any
            if (state.localeWarning != null || state.ttsWarning != null)
              _buildWarningBanner(state),

            // Error banner if state is error
            if (state.status == AssistantStatus.error &&
                state.errorMessage != null)
              _buildErrorBanner(state, notifier),

            // Chat area or Empty State Hero
            Expanded(
              child:
                  state.messages.isEmpty &&
                      state.status != AssistantStatus.listening
                  ? _buildEmptyStateHero(notifier)
                  : _buildChatList(state, notifier),
            ),

            // Suggestion chips bar
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: SuggestionChipsBar(
                chips: state.suggestedChips,
                onChipSelected: (chip) {
                  notifier.processUserQuery(chip);
                  _scrollToBottom();
                },
              ),
            ),

            // Bottom control bar with Mic, Text Fallback & Replay
            _buildBottomControls(state, notifier),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(
    AssistantState state,
    AssistantNotifier notifier,
  ) {
    final colors = Theme.of(context).colorScheme;

    return PopupMenuButton<AppLanguage>(
      tooltip: 'Select language',
      initialValue: state.currentLanguage,
      onSelected: (lang) => notifier.setLanguage(lang),
      itemBuilder: (context) => [
        for (final lang in AppLanguage.values)
          PopupMenuItem<AppLanguage>(
            value: lang,
            child: Row(
              children: [
                if (state.currentLanguage == lang)
                  Icon(Icons.check_rounded, size: 18, color: colors.primary)
                else
                  const SizedBox(width: 18),
                const SizedBox(width: 8),
                Text(
                  lang.displayName,
                  style: TextStyle(
                    fontWeight: state.currentLanguage == lang
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: state.currentLanguage == lang
                        ? colors.primary
                        : colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: colors.primaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.primary.withValues(alpha: 0.4),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.translate_rounded, size: 15, color: colors.primary),
            const SizedBox(width: 4),
            Text(
              state.currentLanguage.displayName,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down_rounded, size: 16, color: colors.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildTamilVoiceBanner(AssistantState state) {
    final semantics = context.semanticColors;
    return Container(
      width: double.infinity,
      color: semantics.warningContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: semantics.onWarningContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              state.tamilVoiceBanner ?? '',
              style: TextStyle(
                fontSize: 12,
                color: semantics.onWarningContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _showTamilVoiceHelpDialog(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(40, 30),
            ),
            child: Text(
              'How to install',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: semantics.onWarningContainer,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningBanner(AssistantState state) {
    final semantics = context.semanticColors;
    final msg = state.localeWarning ?? state.ttsWarning ?? '';
    return Container(
      width: double.infinity,
      color: semantics.warningContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: semantics.onWarningContainer,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: TextStyle(
                fontSize: 12,
                color: semantics.onWarningContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(AssistantState state, AssistantNotifier notifier) {
    final semantics = context.semanticColors;
    final reason = state.errorReason;
    final isPermDenied = reason == AssistantErrorReason.permissionDenied;
    final isPermPermanent =
        reason == AssistantErrorReason.permissionPermanentlyDenied;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: semantics.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: semantics.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: semantics.error,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.errorMessage ?? 'Unexpected error occurred',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: semantics.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          if (isPermDenied || isPermPermanent) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isPermDenied)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: semantics.error,
                      foregroundColor: semantics.onError,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(Icons.mic, size: 16),
                    label: const Text('Allow Mic'),
                    onPressed: () => notifier.startListening(),
                  ),
                if (isPermPermanent)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: semantics.error,
                      foregroundColor: semantics.onError,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(Icons.settings, size: 16),
                    label: const Text('Open Settings'),
                    onPressed: () => notifier.openAppSettingsAction(),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyStateHero(AssistantNotifier notifier) {
    final colors = Theme.of(context).colorScheme;
    const examples = [
      (
        label: 'Tanglish Stock Check',
        query: 'Sugar evlo irukku?',
        icon: Icons.inventory_2_outlined,
      ),
      (
        label: 'Tamil Script Reorder',
        query: 'இன்னைக்கு என்ன வாங்கணும்?',
        icon: Icons.shopping_cart_outlined,
      ),
      (
        label: 'English Sales Query',
        query: 'How much sales today?',
        icon: Icons.payments_outlined,
      ),
      (
        label: 'Tanglish Multi-item Bill',
        query: '2 packet sugar, 1 oil bill podu',
        icon: Icons.receipt_long_outlined,
      ),
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 36,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pesunga, naan kekkuren',
              style: AppTextStyles.headlineMedium.copyWith(
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Sales, stock, billing pathi ethuvum kelunga.\nMic-ah thottu pesalam, illana try an example below:',
              style: AppTextStyles.bodyMedium.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // 4 Example command cards
            ...examples.map(
              (ex) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => notifier.processUserQuery(ex.query),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.outline.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(ex.icon, size: 18, color: colors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.query,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ex.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatList(AssistantState state, AssistantNotifier notifier) {
    final colors = Theme.of(context).colorScheme;
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      itemCount:
          state.messages.length +
          (state.status == AssistantStatus.listening ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < state.messages.length) {
          return ChatBubble(
            message: state.messages[index],
            onActionPressed: (actionText) {
              notifier.processUserQuery(actionText);
              _scrollToBottom();
            },
          );
        }

        // Live listening transcript bubble
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 12.0),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.primary, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    state.currentPartialTranscript.isEmpty
                        ? 'Kettukitu irukken... (Pesunga)'
                        : state.currentPartialTranscript,
                    style: TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Cancel listening',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: notifier.cancelListening,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomControls(
    AssistantState state,
    AssistantNotifier notifier,
  ) {
    final colors = Theme.of(context).colorScheme;
    final canReplay =
        state.lastSpokenReply != null &&
        state.lastSpokenReply!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: colors.surface,
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Centered large mic button (80dp)
          Center(
            child: LargeMicButton(status: state.status, onTap: notifier.tapMic),
          ),
          const SizedBox(height: 12),

          // Text fallback input row with Replay button
          Row(
            children: [
              // Replay last answer button
              IconButton(
                tooltip: 'Replay last answer',
                icon: const Icon(Icons.replay_rounded),
                color: canReplay ? colors.primary : colors.outline,
                onPressed: canReplay ? notifier.replayLastAnswer : null,
              ),

              // Text input field
              Expanded(
                child: TextField(
                  controller: _textController,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _handleSubmitText(),
                  decoration: InputDecoration(
                    hintText: 'Type your message (or use mic)...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    filled: true,
                    fillColor: colors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Send button
              IconButton.filled(
                tooltip: 'Send message',
                icon: Icon(
                  Icons.send_rounded,
                  size: 20,
                  color: colors.onPrimary,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: colors.primary,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: _handleSubmitText,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmResetDemo() async {
    final semantics = context.semanticColors;
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Demo Data?'),
        content: const Text(
          'This will drop all current shop data and restore the original 15 seeded products, 30-day sales history, and expenses for a clean demo repeat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: semantics.error),
            child: const Text('Reset Demo'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await DatabaseSeeder(db).resetDatabase();
      ref.read(assistantNotifierProvider.notifier).clearChat();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Demo data reset to original seed successfully.'),
          backgroundColor: colors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmReloadToday() async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Reload Today's Sales?"),
        content: const Text(
          "This will regenerate today's sales transactions to ensure today's sales are non-zero and slightly higher than yesterday.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: colors.primary),
            child: const Text('Reload'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await DatabaseSeeder(db).reloadTodaySales();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Today's sales reloaded successfully."),
          backgroundColor: colors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showThemeSelector(BuildContext context) {
    final currentMode = ref.read(themeModeProvider);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => SimpleDialog(
        title: const Text('Appearance (Theme)'),
        children: [
          // ignore: deprecated_member_use
          RadioListTile<ThemeMode>(
            title: const Text('Light (Default)'),
            secondary: const Icon(Icons.light_mode_rounded),
            value: ThemeMode.light,
            // ignore: deprecated_member_use
            groupValue: currentMode,
            // ignore: deprecated_member_use
            onChanged: (mode) {
              if (mode != null) {
                ref.read(themeModeProvider.notifier).setThemeMode(mode);
                Navigator.of(dialogCtx).pop();
              }
            },
          ),
          // ignore: deprecated_member_use
          RadioListTile<ThemeMode>(
            title: const Text('Dark'),
            secondary: const Icon(Icons.dark_mode_rounded),
            value: ThemeMode.dark,
            // ignore: deprecated_member_use
            groupValue: currentMode,
            // ignore: deprecated_member_use
            onChanged: (mode) {
              if (mode != null) {
                ref.read(themeModeProvider.notifier).setThemeMode(mode);
                Navigator.of(dialogCtx).pop();
              }
            },
          ),
          // ignore: deprecated_member_use
          RadioListTile<ThemeMode>(
            title: const Text('System'),
            secondary: const Icon(Icons.brightness_auto_rounded),
            value: ThemeMode.system,
            // ignore: deprecated_member_use
            groupValue: currentMode,
            // ignore: deprecated_member_use
            onChanged: (mode) {
              if (mode != null) {
                ref.read(themeModeProvider.notifier).setThemeMode(mode);
                Navigator.of(dialogCtx).pop();
              }
            },
          ),
        ],
      ),
    );
  }

  void _showTamilVoiceHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.record_voice_over_rounded),
            SizedBox(width: 8),
            Text('Install Tamil Voice'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Google TTS provides natural Tamil pronunciation on Android:',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 12),
            Text('1. Open Phone Settings > Accessibility > Text-to-speech output.'),
            SizedBox(height: 6),
            Text('2. Tap Gear (⚙) next to "Preferred Engine: Speech Services by Google".'),
            SizedBox(height: 6),
            Text('3. Tap "Install voice data" > Select "Tamil (India)".'),
            SizedBox(height: 6),
            Text('4. Download the Tamil voice pack (~15 MB).'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showVoiceTestDialog(
    BuildContext context,
    AssistantNotifier notifier,
  ) async {
    final info = await notifier.getTtsInfo();
    if (!context.mounted) return;

    final engineName = info['engine'] ?? 'System TTS';
    final voiceName = info['voice'] ?? 'Default';
    final hasTamil = info['hasTamil'] ?? 'Unknown';

    showDialog(
      context: context,
      builder: (ctx) {
        final colors = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.record_voice_over_rounded),
              SizedBox(width: 8),
              Text('TTS Voice Test'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Engine: $engineName', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Voice: $voiceName', style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('Tamil Pack: $hasTamil', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('Tap a button to test speech output:', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: const Text('Test English (en-IN)'),
                  onPressed: () => notifier.runVoiceTest(AppLanguage.english),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: const Text('Test Tamil (தமிழ் ta-IN)'),
                  onPressed: () => notifier.runVoiceTest(AppLanguage.tamil),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: const Text('Test Tanglish (ta-IN voice)'),
                  onPressed: () => notifier.runVoiceTest(AppLanguage.tanglish),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}
