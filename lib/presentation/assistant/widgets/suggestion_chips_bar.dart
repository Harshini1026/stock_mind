import 'package:flutter/material.dart';
import '../../../core/theme/theme.dart';

class SuggestionChipsBar extends StatelessWidget {
  final List<String> chips;
  final ValueChanged<String> onChipSelected;

  const SuggestionChipsBar({
    super.key,
    required this.chips,
    required this.onChipSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (chips.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 48,
      child: ListView.separated(
        key: const Key('chips_list_view'),
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final chip = chips[index];
          return ActionChip(
            onPressed: () => onChipSelected(chip),
            avatar: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 16,
              color: colors.primary,
            ),
            label: Text(
              chip,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            backgroundColor: colors.surfaceContainer,
            side: BorderSide(
              color: colors.outline.withValues(alpha: 0.3),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          );
        },
      ),
    );
  }
}
