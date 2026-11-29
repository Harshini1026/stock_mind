import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';
import '../insights_voice_notifier.dart';

/// Redesigned Insights Header:
/// - Title and subtitle
/// - Period chips (7 days, 30 days)
/// - "Explain all" tonal button that wraps below on narrow widths
class InsightsHeader extends ConsumerWidget {
  const InsightsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final l10n = context.l10n;
    final selectedDays = ref.watch(insightsBestSellerDaysProvider);
    final voiceState = ref.watch(insightsVoiceNotifierProvider);
    final suggestionsAsync = ref.watch(businessSuggestionsProvider);

    final isSpeakingAll =
        voiceState.isSpeaking &&
        voiceState.activeCardId == 'explain_everything';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title & Subtitle
        Text(
          l10n.insightsTitle,
          style: AppTextStyles.headlineMedium.copyWith(
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.insightsSubtitle,
          style: TextStyle(
            fontSize: 12.5,
            color: colors.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 14),

        // Controls: Period chips & Explain all button wrapped
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            // Period selector (7 days | 30 days)
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(
                  color: colors.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PeriodPill(
                    label: l10n.days7,
                    isSelected: selectedDays == 7,
                    onTap: () {
                      ref
                          .read(insightsBestSellerDaysProvider.notifier)
                          .setDays(7);
                    },
                  ),
                  _PeriodPill(
                    label: l10n.days30,
                    isSelected: selectedDays == 30,
                    onTap: () {
                      ref
                          .read(insightsBestSellerDaysProvider.notifier)
                          .setDays(30);
                    },
                  ),
                ],
              ),
            ),

            // "Explain all" tonal button
            PressableScale(
              onTap: () {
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
                      content: Text(l10n.noSuggestionsAvailable),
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
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSpeakingAll
                      ? semantics.error
                      : colors.primaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(
                    color: isSpeakingAll
                        ? semantics.error
                        : colors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSpeakingAll
                          ? Icons.stop_rounded
                          : Icons.record_voice_over_rounded,
                      size: 16,
                      color: isSpeakingAll
                          ? semantics.onError
                          : colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isSpeakingAll ? l10n.stopAudio : l10n.explainAll,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: isSpeakingAll
                            ? semantics.onError
                            : colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PeriodPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
