import 'package:flutter/material.dart';
import 'design_helpers.dart';

/// Reusable Card component with 20dp border radius, soft shadow in light mode,
/// tonal surface container in dark mode, and optional ink ripple or pressable feedback.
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

    // Tonal surface in dark mode, crisp clean surface in light mode
    final effectiveColor = color ??
        cardTheme.color ??
        (isDark ? colors.surfaceContainer : colors.surface);

    final effectiveBorderSide = BorderSide(
      color: borderColor ??
          theme.colorScheme.outline.withValues(alpha: isDark ? 0.25 : 0.35),
      width: 1,
    );

    final borderRadius = BorderRadius.circular(AppRadii.card);
    final shape = RoundedRectangleBorder(
      borderRadius: borderRadius,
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
          borderRadius: borderRadius,
          child: content,
        ),
      );
    }

    return Padding(
      padding: margin,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: colors.shadow.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Material(
          color: effectiveColor,
          elevation: elevation ?? 0,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: content,
        ),
      ),
    );
  }
}
