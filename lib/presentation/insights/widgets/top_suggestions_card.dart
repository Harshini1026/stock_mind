import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/domain_providers.dart';
import 'voice_explain_button.dart';

class TopSuggestionsCard extends ConsumerWidget {
  const TopSuggestionsCard({super.key});

  Color _getPriorityBg(SuggestionPriority p) {
    switch (p) {
      case SuggestionPriority.high:
        return AppColors.alertRedLight;
      case SuggestionPriority.medium:
        return const Color(0xFFFFF3E0);
      case SuggestionPriority.low:
        return AppColors.surfaceGreenContainer;
    }
  }

  Color _getPriorityText(SuggestionPriority p) {
    switch (p) {
      case SuggestionPriority.high:
        return AppColors.alertRed;
      case SuggestionPriority.medium:
        return Colors.orange.shade800;
      case SuggestionPriority.low:
        return AppColors.primaryGreen;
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
        side: const BorderSide(color: AppColors.border),
      ),
      color: Colors.white,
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
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.lightbulb_rounded,
                    color: Color(0xFFFFA000),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Top Suggestions',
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
                      tooltip: 'Explain top suggestions',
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
                  style: const TextStyle(color: AppColors.alertRed),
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
                          color: AppColors.textSecondary,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                s.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _getPriorityBg(s.priority),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getPriorityLabel(s.priority),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _getPriorityText(s.priority),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.explanation,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}
