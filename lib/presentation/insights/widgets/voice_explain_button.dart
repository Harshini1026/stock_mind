import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../insights_voice_notifier.dart';

class VoiceExplainButton extends ConsumerWidget {
  final String cardId;
  final dynamic textToSpeak;
  final String tooltip;

  const VoiceExplainButton({
    super.key,
    required this.cardId,
    required this.textToSpeak,
    this.tooltip = 'Explain by voice',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final voiceState = ref.watch(insightsVoiceNotifierProvider);
    final isThisCardSpeaking =
        voiceState.isSpeaking && voiceState.activeCardId == cardId;

    return IconButton(
      tooltip: isThisCardSpeaking ? 'Stop speaking' : tooltip,
      icon: isThisCardSpeaking
          ? Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.volume_up_rounded,
                color: colors.primary,
                size: 20,
              ),
            )
          : Icon(
              Icons.volume_up_outlined,
              color: colors.onSurfaceVariant,
              size: 20,
            ),
      onPressed: () {
        if (voiceState.isMuted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Assistant is muted. Unmute in Assistant tab to hear voice explanations.',
              ),
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }

        ref
            .read(insightsVoiceNotifierProvider.notifier)
            .speakCard(cardId, textToSpeak);
      },
    );
  }
}
