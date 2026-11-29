import 'package:flutter/material.dart';
import '../../core/theme/app_text_styles.dart';

/// A robust row displaying a label on the left and a value on the right.
/// Prevents overflows on narrow screens by giving the label flex 3 and the
/// value flex 2 with ellipsis, instead of two unconstrained bare Texts.
class LabelValueRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final Widget? valueWidget;
  final EdgeInsetsGeometry padding;

  const LabelValueRow({
    super.key,
    required this.label,
    this.value = '',
    this.labelStyle,
    this.valueStyle,
    this.valueWidget,
    this.padding = const EdgeInsets.symmetric(vertical: 6.0),
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: labelStyle ??
                  AppTextStyles.bodyMedium.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: valueWidget ??
                  Text(
                    value,
                    style: valueStyle ??
                        AppTextStyles.titleMedium.copyWith(
                          fontSize: 14,
                          color: colors.onSurface,
                        ),
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A section title row with a trailing action or widget.
/// The title is Expanded (maxLines 2, ellipsis), and the trailing widget is
/// Flexible so it can shrink. When the available width is narrow or the
/// trailing text is long, it wraps cleanly onto the next line using Wrap.
class SectionTitleRow extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final TextStyle? titleStyle;
  final EdgeInsetsGeometry padding;

  const SectionTitleRow({
    super.key,
    required this.title,
    this.trailing,
    this.titleStyle,
    this.padding = const EdgeInsets.symmetric(vertical: 4.0),
  });

  @override
  Widget build(BuildContext context) {
    if (trailing == null) {
      return Padding(
        padding: padding,
        child: Text(
          title,
          style: titleStyle ?? AppTextStyles.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 340) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: titleStyle ?? AppTextStyles.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  fit: FlexFit.loose,
                  child: trailing!,
                ),
              ],
            );
          }

          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                title,
                style: titleStyle ?? AppTextStyles.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing!,
            ],
          );
        },
      ),
    );
  }
}

/// Displays two fields side-by-side on wide screens (>= 520dp)
/// and stacked vertically full-width on mobile phones (< 520dp).
class ResponsiveFieldPair extends StatelessWidget {
  final Widget left;
  final Widget right;
  final double spacing;
  final double breakpoint;

  const ResponsiveFieldPair({
    super.key,
    required this.left,
    required this.right,
    this.spacing = 16.0,
    this.breakpoint = 520.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              SizedBox(width: spacing),
              Expanded(child: right),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            left,
            SizedBox(height: spacing),
            right,
          ],
        );
      },
    );
  }
}
