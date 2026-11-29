import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../../domain/voice/voice.dart';
import '../settings/settings_screen.dart';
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
        title: Text(context.l10n.assistantTitle),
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

          // Menu popup (Cleaned up: Language, Mute, Voice Test, Settings, Clear Chat)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'language') {
                _showLanguageSelectorDialog(context);
              } else if (value == 'mute') {
                notifier.toggleMute();
              } else if (value == 'voice_test') {
                _showVoiceTestDialog(context, notifier);
              } else if (value == 'settings') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              } else if (value == 'clear') {
                notifier.clearChat();
              }
            },
            itemBuilder: (ctx) {
              return [
                PopupMenuItem<String>(
                  value: 'language',
                  child: Row(
                    children: [
                      const Icon(Icons.translate_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(context.l10n.languageSection),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'mute',
                  child: Row(
                    children: [
                      Icon(
                        state.isMuted
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(state.isMuted ? 'Unmute voice' : 'Mute voice'),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'voice_test',
                  child: Row(
                    children: [
                      const Icon(Icons.record_voice_over_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(context.l10n.voiceTest),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'settings',
                  child: Row(
                    children: [
                      const Icon(Icons.settings_outlined, size: 20),
                      const SizedBox(width: 8),
                      Text(context.l10n.settingsTitle),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'clear',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(context.l10n.clearChat),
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
    final isTamil = state.currentLanguage == AppLanguage.tamil;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => notifier.setLanguage(AppLanguage.english),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: !isTamil ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'EN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: !isTamil ? colors.onPrimary : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => notifier.setLanguage(AppLanguage.tamil),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isTamil ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'தமிழ்',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isTamil ? colors.onPrimary : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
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
                    label: Text(context.l10n.allowMic),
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
                    label: Text(context.l10n.openSettings),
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
    final isTamil = context.appLanguage == AppLanguage.tamil;

    final examples = isTamil
        ? const [
            (
              label: 'ஸ்டாக் சரிபார்க்க',
              query: 'சர்க்கரை எவ்வளவு இருப்பு உள்ளது?',
              icon: Icons.inventory_2_outlined,
            ),
            (
              label: 'மறுஆர்டர் விபரம்',
              query: 'இன்று என்ன வாங்க வேண்டும்?',
              icon: Icons.shopping_cart_outlined,
            ),
            (
              label: 'இன்றைய விற்பனை',
              query: 'இன்றைய விற்பனை எவ்வளவு?',
              icon: Icons.payments_outlined,
            ),
            (
              label: 'பில் தயார் செய்ய',
              query: '2 சர்க்கரை 1 எண்ணெய் பில் போடு',
              icon: Icons.receipt_long_outlined,
            ),
          ]
        : const [
            (
              label: 'Check Stock',
              query: 'How much sugar is in stock?',
              icon: Icons.inventory_2_outlined,
            ),
            (
              label: 'Reorder Advice',
              query: 'What should I order today?',
              icon: Icons.shopping_cart_outlined,
            ),
            (
              label: 'Today Sales',
              query: 'How much sales today?',
              icon: Icons.payments_outlined,
            ),
            (
              label: 'Create Bill',
              query: '2 sugar 1 oil create bill',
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
              isTamil ? 'பேசுங்கள், நான் கேட்கிறேன்' : 'Speak to your assistant',
              style: AppTextStyles.headlineMedium.copyWith(
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              isTamil
                  ? 'விற்பனை, ஸ்டாக் அல்லது பில்லிங் பற்றி எதையும் கேளுங்கள்.\nமைக்கை தொட்டு பேசலாம் அல்லது கீழே உள்ளதை தேர்வு செய்யவும்:'
                  : 'Ask anything about sales, stock, or billing.\nTap the mic to speak, or try an example below:',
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
                        ? (context.appLanguage == AppLanguage.tamil
                            ? 'கேட்டுக்கொண்டு இருக்கிறேன்... (பேசுங்கள்)'
                            : 'Listening... (speak now)')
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
                  tooltip: context.l10n.cancel,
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
                tooltip: context.appLanguage == AppLanguage.tamil
                    ? 'கடைசி பதிலை மீண்டும் கேட்கவும்'
                    : 'Replay last answer',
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
                    hintText: context.l10n.typeMessageHint,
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
                tooltip: context.l10n.sendButton,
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

  void _showLanguageSelectorDialog(BuildContext context) {
    final notifier = ref.read(assistantNotifierProvider.notifier);
    final state = ref.read(assistantNotifierProvider);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => SimpleDialog(
        title: Text(context.l10n.languageSection),
        children: [
          for (final lang in AppLanguage.values)
            RadioListTile<AppLanguage>(
              title: Text(lang.displayName),
              value: lang,
              groupValue: state.currentLanguage,
              onChanged: (val) {
                if (val != null) {
                  notifier.setLanguage(val);
                  Navigator.of(dialogCtx).pop();
                }
              },
            ),
        ],
      ),
    );
  }

  void _showTamilVoiceHelpDialog(BuildContext context) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.record_voice_over_rounded),
            const SizedBox(width: 8),
            Text(l10n.installTamilVoiceTitle),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.installTamilVoiceDesc,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Text(l10n.installTamilVoiceStep1),
            const SizedBox(height: 6),
            Text(l10n.installTamilVoiceStep2),
            const SizedBox(height: 6),
            Text(l10n.installTamilVoiceStep3),
            const SizedBox(height: 6),
            Text(l10n.installTamilVoiceStep4),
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

  Future<void> _showVoiceTestDialog(
    BuildContext context,
    AssistantNotifier notifier,
  ) async {
    final info = await notifier.getTtsInfo();
    if (!context.mounted) return;

    final engineName = info['engine'] ?? 'System TTS';
    final voiceName = info['voice'] ?? 'Default';
    final hasTamil = info['hasTamil'] ?? 'Unknown';
    final l10n = context.l10n;

    showDialog(
      context: context,
      builder: (ctx) {
        final colors = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.record_voice_over_rounded),
              const SizedBox(width: 8),
              Text(l10n.ttsVoiceTestTitle),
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
              Text(l10n.ttsVoiceTestPrompt, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: Text(l10n.testEnglish),
                  onPressed: () => notifier.runVoiceTest(AppLanguage.english),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: Text(l10n.testTamil),
                  onPressed: () => notifier.runVoiceTest(AppLanguage.tamil),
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
        );
      },
    );
  }
}
