import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/services/domain_providers.dart';
import '../insights_voice_notifier.dart';

class InsightsHeader extends ConsumerWidget {
  const InsightsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantics = context.semanticColors;
    final selectedDays = ref.watch(insightsBestSellerDaysProvider);
    final voiceState = ref.watch(insightsVoiceNotifierProvider);
    final suggestionsAsync = ref.watch(businessSuggestionsProvider);

    final isSpeakingAll =
        voiceState.isSpeaking &&
        voiceState.activeCardId == 'explain_everything';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.insightsTitle,
                  style: AppTextStyles.headlineMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.insightsSubtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            // Explain Everything Button
            ElevatedButton.icon(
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

                if (isSpeakingAll) {
                  ref.read(insightsVoiceNotifierProvider.notifier).stop();
                  return;
                }

                final suggestions = suggestionsAsync.value ?? [];
                if (suggestions.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.l10n.noSuggestionsAvailable),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  return;
                }

                final topTexts = suggestions
                    .take(3)
                    .map(
                      (s) =>
                          '${s.title}: ${s.explanationFor(context.appLanguage)}',
                    )
                    .toList();

                ref
                    .read(insightsVoiceNotifierProvider.notifier)
                    .speakEverything(topTexts);
              },
              icon: Icon(
                isSpeakingAll
                    ? Icons.stop_rounded
                    : Icons.record_voice_over_rounded,
                size: 16,
              ),
              label: Text(
                isSpeakingAll
                    ? context.l10n.stopAudio
                    : context.l10n.explainAll,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isSpeakingAll
                    ? semantics.error
                    : colors.primaryContainer,
                foregroundColor: isSpeakingAll
                    ? semantics.onError
                    : colors.onPrimaryContainer,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Period filter chip row: 7 Days | 30 Days
        Row(
          children: [
            Text(
              'Best Sellers Period:',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(context.l10n.days7),
              selected: selectedDays == 7,
              selectedColor: colors.primaryContainer,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selectedDays == 7
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onSelected: (selected) {
                if (selected) {
                  ref.read(insightsBestSellerDaysProvider.notifier).setDays(7);
                }
              },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(context.l10n.days30),
              selected: selectedDays == 30,
              selectedColor: colors.primaryContainer,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selectedDays == 30
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onSelected: (selected) {
                if (selected) {
                  ref.read(insightsBestSellerDaysProvider.notifier).setDays(30);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}
