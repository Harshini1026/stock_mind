import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/voice/voice_models.dart';
import '../../common/common.dart';

/// Redesigned chat bubble for the AI Assistant:
/// - Assistant bubbles on the left with a small gradient sparkle avatar
/// - User bubbles on the right in primary hero gradient with rounded 20dp corners
/// - Confirmation/action buttons as pill buttons
/// - Slim animated waveform bar with a Stop button while speaking, and a Replay icon
class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final void Function(String actionText)? onActionPressed;
  final bool isLastAssistantMessage;
  final bool isSpeaking;
  final VoidCallback? onStopSpeaking;
  final VoidCallback? onReplay;

  const ChatBubble({
    super.key,
    required this.message,
    this.onActionPressed,
    this.isLastAssistantMessage = false,
    this.isSpeaking = false,
    this.onStopSpeaking,
    this.onReplay,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  bool _showTrace = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final message = widget.message;
    final isUser = message.role == MessageRole.user;
    final timeStr = DateFormat('hh:mm a').format(message.createdAt);

    final showSpeechControls = !isUser && widget.isLastAssistantMessage;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // Assistant avatar on left
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(top: 2, right: 8),
              decoration: BoxDecoration(
                gradient: HeroGradient.of(context),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.18),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ],

          // Bubble container
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              padding: const EdgeInsets.all(14.0),
              decoration: BoxDecoration(
                gradient: isUser ? HeroGradient.of(context) : null,
                color: isUser
                    ? null
                    : (isDark
                        ? colors.surfaceContainer
                        : AppColors.white),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 20),
                ),
                border: isUser
                    ? null
                    : Border.all(
                        color: colors.outline.withValues(alpha: 0.18),
                        width: 1,
                      ),
                boxShadow: isUser
                    ? [
                        BoxShadow(
                          color: AppColors.navy.withValues(alpha: 0.20),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Column(
                crossAxisAlignment: isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  // Role / Badge Header
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isUser) ...[
                        Text(
                          'StockMind AI',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            message.aiBadgeText ??
                                (message.isAiGenerated ? '✨ AI' : 'Offline'),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ] else ...[
                        Text(
                          'You',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Message Text
                  Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: isUser ? Colors.white : colors.onSurface,
                    ),
                  ),

                  // Inline Confirmation / Action Buttons as Pill buttons
                  if (!isUser && message.actionButtons.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 6.0,
                      children: message.actionButtons.map((btn) {
                        final isDestructive = btn.isDestructive;
                        final isPrimary = btn.isPrimary;

                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDestructive
                                ? semantics.errorContainer
                                : (isPrimary ? colors.primary : colors.surface),
                            foregroundColor: isDestructive
                                ? semantics.onErrorContainer
                                : (isPrimary ? colors.onPrimary : colors.onSurface),
                            elevation: 0,
                            side: BorderSide(
                              color: isDestructive
                                  ? semantics.error
                                  : (isPrimary
                                      ? colors.primary
                                      : colors.outline.withValues(alpha: 0.35)),
                              width: 1,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            minimumSize: const Size(40, 36),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                          ),
                          onPressed: () =>
                              widget.onActionPressed?.call(btn.actionText),
                          child: Text(
                            btn.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  // Animated Waveform Bar while speaking (with stop and replay)
                  if (showSpeechControls) ...[
                    const SizedBox(height: 8),
                    _SpeakingWaveformBar(
                      isSpeaking: widget.isSpeaking,
                      onStop: widget.onStopSpeaking,
                      onReplay: widget.onReplay,
                    ),
                  ],

                  // Developer Parse Trace (debug only)
                  if (kDebugMode && !isUser && message.parseTrace != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => setState(() => _showTrace = !_showTrace),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showTrace
                                  ? Icons.expand_less_rounded
                                  : Icons.code_rounded,
                              size: 13,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _showTrace ? 'Hide Trace' : 'Trace',
                              style: TextStyle(
                                fontSize: 10,
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showTrace) ...[
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colors.outline.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          message.parseTrace.toString(),
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ],

                  // Timestamp
                  const SizedBox(height: 4),
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 10,
                      color: isUser
                          ? Colors.white.withValues(alpha: 0.70)
                          : colors.onSurfaceVariant.withValues(alpha: 0.75),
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

/// A slim animated waveform bar showing audio activity when Assistant is speaking,
/// with a Stop button and a Replay icon button.
class _SpeakingWaveformBar extends StatefulWidget {
  final bool isSpeaking;
  final VoidCallback? onStop;
  final VoidCallback? onReplay;

  const _SpeakingWaveformBar({
    required this.isSpeaking,
    this.onStop,
    this.onReplay,
  });

  @override
  State<_SpeakingWaveformBar> createState() => _SpeakingWaveformBarState();
}

class _SpeakingWaveformBarState extends State<_SpeakingWaveformBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isSpeaking) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(_SpeakingWaveformBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpeaking && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isSpeaking && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: colors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.isSpeaking) ...[
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(4, (i) {
                    final progress = (_controller.value + (i * 0.25)) % 1.0;
                    final height = 6.0 + 10.0 * (0.5 + 0.5 * sin(progress * 2 * pi));
                    return Container(
                      width: 3.5,
                      height: height,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(width: 8),
            // Stop speaking button
            InkWell(
              onTap: widget.onStop,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.stop_circle_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Stop',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],

          // Replay button
          if (widget.onReplay != null)
            InkWell(
              onTap: widget.onReplay,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Icon(
                  Icons.replay_rounded,
                  size: 18,
                  color: colors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
