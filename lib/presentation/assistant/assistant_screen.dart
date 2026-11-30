import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/ui_strings.dart';
import '../../core/profile/shop_profile.dart';
import '../../core/theme/theme.dart';
import '../../data/ai/gemini_providers.dart';
import '../../domain/voice/voice.dart';
import '../common/common.dart';
import 'settings/assistant_settings_screen.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/suggestion_chips_bar.dart';
import 'widgets/voice_orb.dart';

/// Redesigned AI Assistant screen in the style of a modern AI assistant app:
/// - Orb widget at the center representing AI state
/// - Idle layout: greeting, orb, and 2x2 suggestion tiles
/// - Listening view: enlarged orb, live transcript, and voice control bar
/// - Chat view: assistant & user bubbles, pill confirmation buttons, and speaking waveform
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  bool _hasInputText = false;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_handleTextChanged);
  }

  void _handleTextChanged() {
    final hasText = _textController.text.trim().isNotEmpty;
    if (hasText != _hasInputText) {
      setState(() => _hasInputText = hasText);
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_handleTextChanged);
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
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Auto-scroll on new message
    ref.listen(assistantNotifierProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length) {
        _scrollToBottom();
      }
    });

    final isListening = state.status == AssistantStatus.listening;
    final hasMessages = state.messages.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            VoiceOrb(
              status: state.status,
              size: 32,
              showEyes: false,
              onTap: notifier.tapMic,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                l10n.assistantTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          // AI Status Chip (AI on / AI off / AI error: <reason>)
          _buildAiStatusChip(),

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

          // Language Selector (EN | தமிழ்)
          _buildLanguageSelector(state, notifier),

          // Menu popup (Clear chat only)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'clear') {
                notifier.clearChat();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem<String>(
                value: 'clear',
                child: Row(
                  children: [
                    const Icon(Icons.delete_outline_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(l10n.clearChat),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colors.surface,
                isDark
                    ? AppColors.navy.withValues(alpha: 0.25)
                    : AppColors.sky.withValues(alpha: 0.18),
              ],
            ),
          ),
          child: Column(
            children: [
              // Tamil voice missing banner if applicable
              if (state.tamilVoiceBanner != null)
                _buildTamilVoiceBanner(state),

              // Locale or TTS warnings
              if (state.localeWarning != null || state.ttsWarning != null)
                _buildWarningBanner(state),

              // Friendly error card if state is error
              if (state.status == AssistantStatus.error &&
                  state.errorMessage != null &&
                  !isListening)
                _buildErrorBanner(state, notifier),

              // Main Content Area:
              // 1. Listening Full-screen view
              // 2. Chat messages view
              // 3. Idle Hero greeting with Orb & 2x2 grid
              Expanded(
                child: isListening
                    ? _buildListeningView(state, notifier)
                    : (hasMessages
                        ? _buildChatList(state, notifier)
                        : _buildIdleLayout(state, notifier)),
              ),

              // Suggestion chips when in chat view
              if (hasMessages && !isListening)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: SuggestionChipsBar(
                    chips: state.suggestedChips,
                    onChipSelected: (chip) {
                      notifier.processUserQuery(chip);
                      _scrollToBottom();
                    },
                  ),
                ),

              // Bottom Input Bar (hidden during active listening)
              if (!isListening)
                _buildBottomInputBar(state, notifier),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. IDLE LAYOUT (Greeting, Orb, 2x2 suggestion tiles)
  // ===========================================================================
  Widget _buildIdleLayout(AssistantState state, AssistantNotifier notifier) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final isTamil = context.appLanguage == AppLanguage.tamil;
    final ownerName = ref.watch(shopProfileProvider).ownerName;

    final suggestions = isTamil
        ? [
            (
              title: l10n.salesTodayCommand,
              query: 'இன்றைய விற்பனை எவ்வளவு?',
              icon: Icons.trending_up_rounded,
              color: colors.primary,
            ),
            (
              title: l10n.lowStockCommand,
              query: 'சர்க்கரை எவ்வளவு இருப்பு உள்ளது?',
              icon: Icons.warning_amber_rounded,
              color: Colors.orange,
            ),
            (
              title: l10n.whatToOrderCommand,
              query: 'இன்று என்ன வாங்க வேண்டும்?',
              icon: Icons.shopping_cart_outlined,
              color: colors.secondary,
            ),
            (
              title: l10n.createBillCommand,
              query: '2 சர்க்கரை 1 எண்ணெய் பில் போடு',
              icon: Icons.receipt_long_outlined,
              color: colors.tertiary,
            ),
          ]
        : [
            (
              title: l10n.salesTodayCommand,
              query: 'How much sales today?',
              icon: Icons.trending_up_rounded,
              color: colors.primary,
            ),
            (
              title: l10n.lowStockCommand,
              query: 'How much sugar is in stock?',
              icon: Icons.warning_amber_rounded,
              color: Colors.orange,
            ),
            (
              title: l10n.whatToOrderCommand,
              query: 'What should I order today?',
              icon: Icons.shopping_cart_outlined,
              color: colors.secondary,
            ),
            (
              title: l10n.createBillCommand,
              query: '2 sugar 1 oil create bill',
              icon: Icons.receipt_long_outlined,
              color: colors.tertiary,
            ),
          ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        children: [
          const SizedBox(height: 12),

          // Greeting text
          Text(
            l10n.greetingAssistant(ownerName),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.howCanIHelp,
            style: TextStyle(
              fontSize: 14,
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 28),

          // Glowing Voice Orb (Tappable to start listening)
          VoiceOrb(
            status: state.status,
            size: 160,
            onTap: notifier.tapMic,
          ),

          const SizedBox(height: 12),
          Text(
            l10n.tapToStop == 'Tap to stop' ? 'Tap orb or mic to speak' : 'பேச ஆர்ப் அல்லது மைக் தொடவும்',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),

          const SizedBox(height: 32),

          // 2x2 Grid of Suggestion Tiles
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: suggestions.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.2,
            ),
            itemBuilder: (ctx, i) {
              final item = suggestions[i];
              return _SuggestionTile(
                title: item.title,
                icon: item.icon,
                iconColor: item.color,
                onTap: () {
                  notifier.processUserQuery(item.query);
                  _scrollToBottom();
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. LISTENING VIEW (Enlarged Orb, Live Transcript, Action Bar)
  // ===========================================================================
  Widget _buildListeningView(AssistantState state, AssistantNotifier notifier) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final isTamil = context.appLanguage == AppLanguage.tamil;

    final transcript = state.currentPartialTranscript.trim();
    final hasTranscript = transcript.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),

          // Enlarged Orb
          VoiceOrb(
            status: state.status,
            size: 210,
            onTap: notifier.tapMic,
          ),

          const SizedBox(height: 28),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.listeningNow,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Live Transcript in Large Text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              hasTranscript
                  ? transcript
                  : (isTamil ? 'பேசுங்கள்...' : 'Speak now...'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: hasTranscript
                    ? colors.onSurface
                    : colors.onSurfaceVariant.withValues(alpha: 0.6),
                height: 1.35,
              ),
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          const Spacer(),

          // Bottom Controls: Cancel (X), Big Mic/Stop, Keyboard
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Cancel (X) Circle
              CircleIconButton(
                icon: Icons.close_rounded,
                iconColor: colors.onSurfaceVariant,
                backgroundColor: colors.surfaceContainerHighest,
                size: 52,
                iconSize: 24,
                onTap: notifier.cancelListening,
              ),

              // Big Mic / Stop Circle Button (68dp)
              PressableScale(
                onTap: notifier.stopListening,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    gradient: HeroGradient.of(context),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.stop_rounded,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              // Keyboard circle
              CircleIconButton(
                icon: Icons.keyboard_rounded,
                iconColor: colors.onSurfaceVariant,
                backgroundColor: colors.surfaceContainerHighest,
                size: 52,
                iconSize: 24,
                onTap: () {
                  notifier.cancelListening();
                  _focusNode.requestFocus();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. CHAT VIEW (Bubble list with waveform & replay on latest message)
  // ===========================================================================
  Widget _buildChatList(AssistantState state, AssistantNotifier notifier) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      itemCount: state.messages.length,
      itemBuilder: (context, index) {
        final msg = state.messages[index];
        final isLastAssistant =
            index == state.messages.length - 1 &&
            msg.role == MessageRole.assistant;

        return ChatBubble(
          message: msg,
          isLastAssistantMessage: isLastAssistant,
          isSpeaking: isLastAssistant && state.status == AssistantStatus.speaking,
          onStopSpeaking: () => ref.read(speechOutputServiceProvider).stop(),
          onReplay: notifier.replayLastAnswer,
          onActionPressed: (actionText) {
            notifier.processUserQuery(actionText);
            _scrollToBottom();
          },
        );
      },
    );
  }

  // ===========================================================================
  // BOTTOM INPUT BAR (Integrated, not floating)
  // ===========================================================================
  Widget _buildBottomInputBar(
    AssistantState state,
    AssistantNotifier notifier,
  ) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: isDark ? colors.surfaceContainer : AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, -3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          // Text Input Field
          Expanded(
            child: TextField(
              controller: _textController,
              focusNode: _focusNode,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _handleSubmitText(),
              decoration: InputDecoration(
                hintText: l10n.askAnythingHint,
                hintStyle: TextStyle(
                  fontSize: 13.5,
                  color: colors.onSurfaceVariant.withValues(alpha: 0.75),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                filled: true,
                fillColor: isDark
                    ? colors.surfaceContainerHigh
                    : AppColors.lightSurfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Switch between Mic Button and Send Button
          if (_hasInputText) ...[
            PressableScale(
              onTap: _handleSubmitText,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: HeroGradient.of(context),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.send_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ] else ...[
            PressableScale(
              onTap: notifier.tapMic,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: HeroGradient.of(context),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.mic_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // AI STATUS CHIP ("AI on", "AI off", "AI error: <reason>")
  // ===========================================================================
  Widget _buildAiStatusChip() {
    final aiStatus = ref.watch(aiStatusProvider);
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    Color bg;
    Color fg;
    IconData icon;

    switch (aiStatus.kind) {
      case AiStatusKind.on:
        bg = semantics.success.withValues(alpha: 0.12);
        fg = semantics.success;
        icon = Icons.auto_awesome_rounded;
        break;
      case AiStatusKind.off:
        bg = colors.surfaceContainerHighest.withValues(alpha: 0.6);
        fg = colors.onSurfaceVariant;
        icon = Icons.power_settings_new_rounded;
        break;
      case AiStatusKind.error:
        bg = semantics.error.withValues(alpha: 0.12);
        fg = semantics.error;
        icon = Icons.error_outline_rounded;
        break;
    }

    return Center(
      child: Tooltip(
        message: aiStatus.kind == AiStatusKind.error
            ? 'AI Error: ${aiStatus.errorReason}. Tap to open AI settings.'
            : (aiStatus.kind == AiStatusKind.on
                ? 'AI Gemini active'
                : 'AI offline (toggle off)'),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AssistantSettingsScreen(),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(color: fg.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: fg),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 80),
                  child: Text(
                    aiStatus.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: fg,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // LANGUAGE SELECTOR PILL (EN | தமிழ்)
  // ===========================================================================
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
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: colors.outline.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              onTap: () => notifier.setLanguage(AppLanguage.english),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: !isTamil ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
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
              borderRadius: BorderRadius.circular(AppRadii.pill),
              onTap: () => notifier.setLanguage(AppLanguage.tamil),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isTamil ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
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

  // ===========================================================================
  // ERROR & WARNING BANNERS
  // ===========================================================================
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
        borderRadius: BorderRadius.circular(16),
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
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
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
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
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
}

/// A compact rounded suggestion card with a small icon badge and short label.
class _SuggestionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _SuggestionTile({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? colors.surfaceContainer : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.outline.withValues(alpha: 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            IconBadge(
              icon: icon,
              color: iconColor,
              size: 36,
              iconSize: 18,
              radius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
