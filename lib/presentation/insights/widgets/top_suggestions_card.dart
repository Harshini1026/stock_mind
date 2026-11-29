import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/models/models.dart';
import '../../../domain/services/domain_providers.dart';
import '../../common/common.dart';
import 'voice_explain_button.dart';

/// Redesigned Smart Recommendations / Top Suggestions Card:
/// - AppCard surface (white / dark tonal, radius 20, soft shadow)
/// - IconBadge (lightbulb)
/// - Priority pill chips (High, Medium, Tip)
/// - Consistent spacing and typography
/// - VoiceExplainButton integration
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

  String _getPriorityLabel(BuildContext context, SuggestionPriority p) {
    final isTamil = context.appLanguage == AppLanguage.tamil;
    switch (p) {
      case SuggestionPriority.high:
        return isTamil ? 'முக்கிய முன்னுரிமை' : 'High Priority';
      case SuggestionPriority.medium:
        return isTamil ? 'நடுத்தர முன்னுரிமை' : 'Medium Priority';
      case SuggestionPriority.low:
        return isTamil ? 'குறிப்பு' : 'Tip';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestionsAsync = ref.watch(businessSuggestionsProvider);
    final colors = Theme.of(context).colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              IconBadge(
                icon: Icons.lightbulb_rounded,
                color: context.semanticColors.warning,
                backgroundColor:
                    context.semanticColors.warning.withValues(alpha: 0.14),
                size: 40,
                iconSize: 22,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.topSuggestionsCardTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.topSuggestionsCardSubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              suggestionsAsync.maybeWhen(
                data: (suggestions) {
                  if (suggestions.isEmpty) return const SizedBox.shrink();
                  final speechSummary = suggestions
                      .take(3)
                      .map((s) =>
                          '${s.titleFor(context.appLanguage)}: ${s.explanationFor(context.appLanguage)}')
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

          const SizedBox(height: 14),

          suggestionsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                'Error: $err',
                style: TextStyle(color: context.semanticColors.error),
              ),
            ),
            data: (suggestions) {
              if (suggestions.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18.0),
                  child: Center(
                    child: Text(
                      context.appLanguage == AppLanguage.tamil
                          ? 'முக்கிய பரிந்துரைகள் எதுவும் இல்லை. செயல்பாடுகள் சீராக உள்ளன!'
                          : 'No urgent suggestions. Business operations healthy!',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final top3 = suggestions.take(3).toList();
              return Column(
                children: [
                  for (int i = 0; i < top3.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Divider(
                          height: 1,
                          color: colors.outline.withValues(alpha: 0.15),
                        ),
                      ),
                    _buildSuggestionItem(context, top3[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionItem(BuildContext context, BusinessSuggestion s) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                s.titleFor(context.appLanguage),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: _getPriorityBg(context, s.priority),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                _getPriorityLabel(context, s.priority),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _getPriorityText(context, s.priority),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.explanationFor(context.appLanguage),
          style: TextStyle(
            fontSize: 12.5,
            color: colors.onSurfaceVariant,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
