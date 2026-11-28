import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

enum StockStatusType {
  ok,
  lowStock,
  expiring,
  expired,
  custom,
}

/// Theme-aware status badge adhering to WCAG AA contrast rules and semantic color tokens.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.type,
    this.icon,
    this.customBackgroundColor,
    this.customForegroundColor,
    this.isCompact = false,
  });

  final String label;
  final StockStatusType type;
  final IconData? icon;
  final Color? customBackgroundColor;
  final Color? customForegroundColor;
  final bool isCompact;

  factory StatusChip.ok({
    String label = 'In Stock',
    IconData? icon = Icons.check_circle_outline_rounded,
    bool isCompact = false,
  }) {
    return StatusChip(
      label: label,
      type: StockStatusType.ok,
      icon: icon,
      isCompact: isCompact,
    );
  }

  factory StatusChip.lowStock({
    String label = 'Low Stock',
    IconData? icon = Icons.warning_amber_rounded,
    bool isCompact = false,
  }) {
    return StatusChip(
      label: label,
      type: StockStatusType.lowStock,
      icon: icon,
      isCompact: isCompact,
    );
  }

  factory StatusChip.expiring({
    String label = 'Expiring Soon',
    IconData? icon = Icons.schedule_rounded,
    bool isCompact = false,
  }) {
    return StatusChip(
      label: label,
      type: StockStatusType.expiring,
      icon: icon,
      isCompact: isCompact,
    );
  }

  factory StatusChip.expired({
    String label = 'Expired',
    IconData? icon = Icons.error_outline_rounded,
    bool isCompact = false,
  }) {
    return StatusChip(
      label: label,
      type: StockStatusType.expired,
      icon: icon,
      isCompact: isCompact,
    );
  }

  factory StatusChip.custom({
    required String label,
    IconData? icon,
    Color? customBackgroundColor,
    Color? customForegroundColor,
    bool isCompact = false,
  }) {
    return StatusChip(
      label: label,
      type: StockStatusType.custom,
      icon: icon,
      customBackgroundColor: customBackgroundColor,
      customForegroundColor: customForegroundColor,
      isCompact: isCompact,
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;

    Color bg;
    Color fg;

    switch (type) {
      case StockStatusType.ok:
        bg = semantics.successContainer;
        fg = semantics.onSuccessContainer;
        break;
      case StockStatusType.lowStock:
      case StockStatusType.expiring:
        bg = semantics.warningContainer;
        fg = semantics.onWarningContainer;
        break;
      case StockStatusType.expired:
        bg = semantics.errorContainer;
        fg = semantics.onErrorContainer;
        break;
      case StockStatusType.custom:
        bg = customBackgroundColor ?? semantics.infoContainer;
        fg = customForegroundColor ?? semantics.onInfoContainer;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 10,
        vertical: isCompact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: fg.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: isCompact ? 13 : 15,
              color: fg,
            ),
            SizedBox(width: isCompact ? 4 : 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTextStyles.primaryFontFamily,
              fontFamilyFallback: AppTextStyles.fontFallbackChain,
              fontSize: isCompact ? 12 : 13,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
