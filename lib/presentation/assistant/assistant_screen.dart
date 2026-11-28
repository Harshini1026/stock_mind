import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme.dart';
import '../../data/database/database_seeder.dart';
import '../../data/repositories/providers.dart';
import '../../domain/assistant/nlp/multi_item_parser.dart';
import '../../domain/voice/voice.dart';
import '../billing/billing_screen.dart';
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAutoStartListening();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _checkAutoStartListening() {
    final shouldAutoStart = ref.read(autoStartVoiceOnAssistantTabProvider);
    if (shouldAutoStart) {
      ref.read(autoStartVoiceOnAssistantTabProvider.notifier).consume();
      ref.read(assistantNotifierProvider.notifier).startListening();
    }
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

    _textController.clear();
    _focusNode.unfocus();
    ref.read(assistantNotifierProvider.notifier).processUserQuery(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(assistantNotifierProvider);
    final notifier = ref.read(assistantNotifierProvider.notifier);

    // Auto-scroll when new messages arrive and handle navigation events
    ref.listen(assistantNotifierProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length ||
          prev?.status != next.status) {
        _scrollToBottom();
      }
      if (next.pendingNavigation != null) {
        final nav = next.pendingNavigation!;
        notifier.consumePendingNavigation();
        if (nav.target == 'billing') {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BillingScreen(
                initialItems: nav.args as List<ParsedBillItem>?,
              ),
            ),
          );
        }
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistant'),
        actions: [
          // New Bill Action
          IconButton(
            tooltip: 'New Bill',
            icon: Icon(Icons.point_of_sale_rounded, color: Theme.of(context).colorScheme.primary),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BillingScreen()),
              );
            },
          ),
          // Language toggle popup or segmented button
          _buildLanguageSelector(state, notifier),
          // Mute toggle
          IconButton(
            tooltip: state.isMuted ? 'Unmute Voice Reply' : 'Mute Voice Reply',
            icon: Icon(
              state.isMuted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
              color: state.isMuted
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : Theme.of(context).colorScheme.primary,
            ),
            onPressed: notifier.toggleMute,
          ),
          // More options menu
          PopupMenuButton<String>(
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) {
              if (val == 'theme') {
                _showThemeSelector(context);
              } else if (val == 'clear') {
                notifier.clearChat();
              } else if (val == 'settings') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AssistantSettingsScreen()),
                );
              } else if (val == 'reload_today') {
                _confirmReloadToday();
              } else if (val == 'reset_demo') {
                _confirmResetDemo();
              }
            },
            itemBuilder: (context) {
              return <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'theme',
                  child: Row(
                    children: [
                      Icon(Icons.palette_outlined, size: 20),
                      SizedBox(width: 8),
                      Text('Appearance (Theme)'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings_rounded, size: 20),
                      SizedBox(width: 8),
                      Text('AI Settings'),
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
                const PopupMenuItem<String>(
                  value: 'reload_today',
                  child: Row(
                    children: [
                      Icon(Icons.refresh_rounded, size: 20, color: AppColors.primaryGreen),
                      SizedBox(width: 8),
                      Text("Reload Today's Sales"),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'reset_demo',
                  child: Row(
                    children: [
                      Icon(Icons.restore_rounded, size: 20, color: AppColors.alertRed),
                      SizedBox(width: 8),
                      Text('Reset Demo Data'),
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
            // Warning banners for missing locales/voices if any
            if (state.localeWarning != null || state.ttsWarning != null)
              _buildWarningBanner(state),

            // Error banner if state is error
            if (state.status == AssistantStatus.error &&
                state.errorMessage != null)
              _buildErrorBanner(state, notifier),

            // Chat area or Empty State Hero
            Expanded(
              child: state.messages.isEmpty &&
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
      AssistantState state, AssistantNotifier notifier) {
    final isTamil = state.currentLanguage == VoiceLanguage.tamil;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      child: ActionChip(
        avatar: Icon(
          Icons.translate_rounded,
          size: 16,
          color: isTamil ? Colors.white : AppColors.primaryDark,
        ),
        label: Text(
          isTamil ? 'தமிழ்' : 'Tanglish',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isTamil ? Colors.white : AppColors.primaryDark,
          ),
        ),
        backgroundColor:
            isTamil ? AppColors.primaryGreen : AppColors.surfaceLightGreen,
        side: const BorderSide(color: AppColors.primaryGreen, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () {
          final nextLang = isTamil
              ? VoiceLanguage.englishTanglish
              : VoiceLanguage.tamil;
          notifier.setLanguage(nextLang);
        },
      ),
    );
  }

  Widget _buildWarningBanner(AssistantState state) {
    final msg = state.localeWarning ?? state.ttsWarning ?? '';
    return Container(
      width: double.infinity,
      color: AppColors.warningOrangeLight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              color: AppColors.warningOrange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(
      AssistantState state, AssistantNotifier notifier) {
    final reason = state.errorReason;
    final isPermDenied = reason == AssistantErrorReason.permissionDenied;
    final isPermPermanent =
        reason == AssistantErrorReason.permissionPermanentlyDenied;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.semanticColors.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.semanticColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.alertRed, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.errorMessage ?? 'Unexpected error occurred',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.alertRed,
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
                      backgroundColor: AppColors.alertRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    icon: const Icon(Icons.mic, size: 16),
                    label: const Text('Allow Mic'),
                    onPressed: () => notifier.startListening(),
                  ),
                if (isPermPermanent)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.alertRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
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
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surfaceGreenContainer,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGreen.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.mic_none_rounded,
                size: 44,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pesunga, naan kekkuren',
              style: AppTextStyles.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Sales, stock, billing pathi ethuvum kelunga.\nMic-ah thottu pesalam, illana try an example below:',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // 4 Example command cards
            ...examples.map((ex) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => notifier.processUserQuery(ex.query),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(ex.icon,
                              size: 18, color: AppColors.primaryGreen),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ex.query,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ex.label,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded,
                              size: 12, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildChatList(AssistantState state, AssistantNotifier notifier) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      itemCount: state.messages.length +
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
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primaryGreen,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    state.currentPartialTranscript.isEmpty
                        ? 'Kettukitu irukken... (Pesunga)'
                        : state.currentPartialTranscript,
                    style: const TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Cancel listening',
                  icon: const Icon(Icons.close_rounded, size: 18),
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
      AssistantState state, AssistantNotifier notifier) {
    final canReplay = state.lastSpokenReply != null &&
        state.lastSpokenReply!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
            child: LargeMicButton(
              status: state.status,
              onTap: notifier.tapMic,
            ),
          ),
          const SizedBox(height: 12),

          // Text fallback input row with Replay button
          Row(
            children: [
              // Replay last answer button
              IconButton(
                tooltip: 'Replay last answer',
                icon: const Icon(Icons.replay_rounded),
                color: canReplay ? AppColors.primaryDark : AppColors.textMuted,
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
                    hintStyle: const TextStyle(
                        fontSize: 13, color: AppColors.textMuted),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    filled: true,
                    fillColor: AppColors.surfaceLightGreen,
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
                icon: const Icon(Icons.send_rounded, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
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
            style: TextButton.styleFrom(foregroundColor: AppColors.alertRed),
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
        const SnackBar(
          content: Text('Demo data reset to original seed successfully.'),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmReloadToday() async {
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
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryGreen),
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
        const SnackBar(
          content: Text("Today's sales reloaded successfully."),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 2),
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
          RadioListTile<ThemeMode>(
            title: const Text('Light (Default)'),
            secondary: const Icon(Icons.light_mode_rounded),
            value: ThemeMode.light,
            groupValue: currentMode,
            onChanged: (mode) {
              if (mode != null) {
                ref.read(themeModeProvider.notifier).setThemeMode(mode);
                Navigator.of(dialogCtx).pop();
              }
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Dark'),
            secondary: const Icon(Icons.dark_mode_rounded),
            value: ThemeMode.dark,
            groupValue: currentMode,
            onChanged: (mode) {
              if (mode != null) {
                ref.read(themeModeProvider.notifier).setThemeMode(mode);
                Navigator.of(dialogCtx).pop();
              }
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('System'),
            secondary: const Icon(Icons.brightness_auto_rounded),
            value: ThemeMode.system,
            groupValue: currentMode,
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
}
