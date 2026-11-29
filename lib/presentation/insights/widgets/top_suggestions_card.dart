import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class TopSuggestionsCard extends ConsumerWidget {
  const TopSuggestionsCard({super.key});

  Color _getPriorityBg(BuildContext context, SuggestionPriority p) {
    switch (p) {
      case SuggestionPriority.high:
        return context.semanticColors.errorContainer;
      case SuggestionPriority.medium:
        return context.semanticColors.warningContainer;
      case SuggestionPriority.low:
        return context.semanticColors.infoContainer;
    }
  }

  Color _getPriorityText(BuildContext context, SuggestionPriority p) {
    switch (p) {
      case SuggestionPriority.high:
        return context.semanticColors.onErrorContainer;
      case SuggestionPriority.medium:
        return context.semanticColors.onWarningContainer;
      case SuggestionPriority.low:
        return context.semanticColors.onInfoContainer;
    }
  }

  String _getPriorityLabel(SuggestionPriority p) {
    switch (p) {
      case SuggestionPriority.high:
        return 'High Priority';
      case SuggestionPriority.medium:
        return 'Medium Priority';
      case SuggestionPriority.low:
        return 'Tip';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestionsAsync = ref.watch(businessSuggestionsProvider);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3)),
      ),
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
                    color: context.semanticColors.warningContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.lightbulb_rounded,
                    color: context.semanticColors.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.l10n.topSuggestionsCardTitle,
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                suggestionsAsync.maybeWhen(
                  data: (suggestions) {
                    if (suggestions.isEmpty) return const SizedBox.shrink();
                    final speechSummary = suggestions
                        .take(3)
                        .map((s) => '${s.title}: ${s.explanation}')
                        .join('. ');
                    return VoiceExplainButton(
                      cardId: 'card_top_suggestions',
                      textToSpeak: speechSummary,
                      tooltip: context.l10n.readAloud,
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            suggestionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24.0),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text(
                  'Error loading suggestions: $err',
                  style: TextStyle(color: context.semanticColors.error),
                ),
              ),
              data: (suggestions) {
                if (suggestions.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(
                      child: Text(
                        'No urgent suggestions. Business operations healthy!',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                final top3 = suggestions.take(3).toList();
                return Column(
                  children: [
                    for (int i = 0; i < top3.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      _buildSuggestionItem(context, top3[i]),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionItem(BuildContext context, BusinessSuggestion s) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                s.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _getPriorityBg(context, s.priority),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getPriorityLabel(s.priority),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _getPriorityText(context, s.priority),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.explanation,
          style: AppTextStyles.bodyMedium.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}
