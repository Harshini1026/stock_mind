import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/voice/voice_models.dart';

class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final void Function(String actionText)? onActionPressed;

  const ChatBubble({super.key, required this.message, this.onActionPressed});

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  bool _showTrace = false;

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final isUser = message.role == MessageRole.user;
    final timeStr = DateFormat('hh:mm a').format(message.createdAt);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 12.0),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primaryGreen : AppColors.surfaceLightGreen,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: isUser
              ? null
              : Border.all(
                  color: AppColors.primaryLight.withValues(alpha: 0.3),
                  width: 1,
                ),
          boxShadow: [BoxValues.subtleShadow],
        ),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            // Header with Role & AI/Offline badge
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isUser) ...[
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'StockMind AI',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: message.isAiGenerated
                          ? AppColors.primaryGreen.withValues(alpha: 0.15)
                          : Colors.grey.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      message.aiBadgeText ??
                          (message.isAiGenerated ? '✨ AI' : 'Offline mode'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: message.isAiGenerated
                            ? AppColors.primaryDark
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ] else ...[
                  const Text(
                    'You',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),

            // Main Message Text
            Text(
              message.text,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: isUser ? Colors.white : AppColors.textPrimary,
              ),
            ),

            // Inline Action Buttons (Confirm / Cancel / Clarification choices)
            if (!isUser && message.actionButtons.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8.0,
                runSpacing: 6.0,
                children: message.actionButtons.map((btn) {
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: btn.isDestructive
                          ? Colors.red.shade50
                          : (btn.isPrimary
                                ? AppColors.primaryGreen
                                : Colors.white),
                      foregroundColor: btn.isDestructive
                          ? Colors.red.shade800
                          : (btn.isPrimary
                                ? Colors.white
                                : AppColors.primaryDark),
                      elevation: 0,
                      side: BorderSide(
                        color: btn.isDestructive
                            ? Colors.red.shade300
                            : AppColors.primaryGreen,
                        width: 1,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(48, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () =>
                        widget.onActionPressed?.call(btn.actionText),
                    child: Text(
                      btn.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // Expandable Developer Parse Trace (debug builds only)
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
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _showTrace ? 'Hide Parse Trace' : 'Parse Trace',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primaryDark,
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
                    color: Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    message.parseTrace.toString(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ],

            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                fontSize: 10,
                color: isUser ? Colors.white70 : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BoxValues {
  static final subtleShadow = BoxShadow(
    color: Colors.black.withValues(alpha: 0.04),
    blurRadius: 4,
    offset: const Offset(0, 2),
  );
}
