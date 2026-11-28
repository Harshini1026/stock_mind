import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Reusable Card component with 20dp border radius, theme-aware border/surface,
/// and optional click handler with ink ripple.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.onTap,
    this.color,
    this.borderColor,
    this.elevation,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double? elevation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cardTheme = theme.cardTheme;
    final isDark = theme.brightness == Brightness.dark;

    final effectiveColor = color ?? cardTheme.color ?? (isDark ? colors.surfaceContainer : colors.surface);
    final effectiveBorderSide = BorderSide(
      color: borderColor ?? theme.colorScheme.outline.withValues(alpha: isDark ? 0.3 : 0.4),
      width: 1,
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      side: effectiveBorderSide,
    );

    Widget content = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          child: content,
        ),
      );
    }

    return Padding(
      padding: margin,
      child: Material(
        color: effectiveColor,
        elevation: elevation ?? (isDark ? 0 : 1),
        shadowColor: cardTheme.shadowColor ?? colors.shadow.withValues(alpha: 0.08),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
