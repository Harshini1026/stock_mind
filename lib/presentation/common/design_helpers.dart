import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'responsive_layout_widgets.dart';

/// Design spacing constants (4, 8, 12, 16, 24, 32).
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const SizedBox h4 = SizedBox(height: 4);
  static const SizedBox h8 = SizedBox(height: 8);
  static const SizedBox h12 = SizedBox(height: 12);
  static const SizedBox h16 = SizedBox(height: 16);
  static const SizedBox h24 = SizedBox(height: 24);
  static const SizedBox h32 = SizedBox(height: 32);

  static const SizedBox w4 = SizedBox(width: 4);
  static const SizedBox w8 = SizedBox(width: 8);
  static const SizedBox w12 = SizedBox(width: 12);
  static const SizedBox w16 = SizedBox(width: 16);
  static const SizedBox w24 = SizedBox(width: 24);
  static const SizedBox w32 = SizedBox(width: 32);
}

/// Border radii constants: card 20, hero 28, pill 999.
class AppRadii {
  AppRadii._();

  static const double card = 20.0;
  static const double hero = 28.0;
  static const double pill = 999.0;

  static final BorderRadius cardRadius = BorderRadius.circular(card);
  static final BorderRadius heroRadius = BorderRadius.circular(hero);
  static final BorderRadius pillRadius = BorderRadius.circular(pill);
}

/// Hero gradient helper transitioning from navy to deep blue, with a dark mode variant.
class HeroGradient {
  HeroGradient._();

  static LinearGradient of(
    BuildContext context, {
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? dark(begin: begin, end: end)
        : light(begin: begin, end: end);
  }

  static LinearGradient light({
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) {
    return LinearGradient(
      colors: const [AppColors.navy, AppColors.deepBlue],
      begin: begin,
      end: end,
    );
  }

  static LinearGradient dark({
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) {
    return LinearGradient(
      colors: const [AppColors.midnight, AppColors.navy],
      begin: begin,
      end: end,
    );
  }
}

/// Translucent glass-morphism card for placement over dark hero or gradient surfaces.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.radius = AppRadii.card,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(radius);

    Widget card = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.18),
        borderRadius: borderRadius,
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.20 : 0.35),
          width: 1,
        ),
      ),
      child: child,
    );

    if (onTap != null) {
      card = InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: card,
      );
    }
    return card;
  }
}

/// 44dp circular button with a soft background and ripple feedback.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;

  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.backgroundColor,
    this.iconColor,
    this.size = 44.0,
    this.iconSize = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = backgroundColor ??
        colors.surfaceContainerHighest.withValues(alpha: 0.5);
    final fg = iconColor ?? colors.onSurface;

    Widget btn = Material(
      color: bg,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: fg),
        ),
      ),
    );

    if (tooltip != null) {
      btn = Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Light blue / sky tinted card with 20dp radius.
class TintedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final VoidCallback? onTap;
  final Color? tintColor;

  const TintedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.radius = AppRadii.card,
    this.onTap,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(radius);

    final bg = tintColor ??
        (isDark
            ? AppColors.darkSurfaceContainerHigh
            : AppColors.lightSurfaceContainer);

    final border = BorderSide(
      color: isDark
          ? AppColors.sky.withValues(alpha: 0.20)
          : AppColors.sky.withValues(alpha: 0.45),
      width: 1,
    );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: Border.fromBorderSide(border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Rounded container displaying an icon with a soft tinted background.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;
  final double radius;

  const IconBadge({
    super.key,
    required this.icon,
    this.color,
    this.backgroundColor,
    this.size = 38.0,
    this.iconSize = 20.0,
    this.radius = 12.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg = color ?? colors.primary;
    final bg = backgroundColor ?? fg.withValues(alpha: 0.12);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Small pill chip displaying positive or negative trend metrics.
class StatTrendChip extends StatelessWidget {
  final String label;
  final bool isPositive;
  final IconData? icon;

  const StatTrendChip({
    super.key,
    required this.label,
    this.isPositive = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final color = isPositive ? semantics.success : semantics.error;
    final bg = color.withValues(alpha: 0.12);
    final displayIcon = icon ??
        (isPositive
            ? Icons.trending_up_rounded
            : Icons.trending_down_rounded);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(displayIcon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Robust image helper with memory-efficient cacheWidth, gradient fallback on missing/failed
/// asset, and an optional gradient overlay for text legibility.
class AppImage extends StatelessWidget {
  final String assetPath;
  final Gradient? fallbackGradient;
  final Gradient? overlayGradient;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;
  final Widget? placeholderChild;
  final BorderRadius? borderRadius;

  const AppImage({
    super.key,
    required this.assetPath,
    this.fallbackGradient,
    this.overlayGradient,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.placeholderChild,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? BorderRadius.zero;

    Widget fallback() => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            gradient: fallbackGradient ?? HeroGradient.of(context),
            borderRadius: effectiveRadius,
          ),
          child: placeholderChild,
        );

    Widget img = Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (context, error, stackTrace) => fallback(),
    );

    if (overlayGradient != null) {
      img = Stack(
        fit: StackFit.passthrough,
        children: [
          img,
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: overlayGradient,
              ),
            ),
          ),
        ],
      );
    }

    if (effectiveRadius != BorderRadius.zero) {
      img = ClipRRect(
        borderRadius: effectiveRadius,
        child: img,
      );
    }

    return SizedBox(
      width: width,
      height: height,
      child: img,
    );
  }
}

/// Simple, cheap entrance animation using TweenAnimationBuilder (plays once on build).
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Offset offset;
  final Curve curve;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 320),
    this.offset = const Offset(0, 0.06),
    this.curve = Curves.easeOutCubic,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration,
      curve: curve,
      builder: (context, value, animChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(
                offset.dx * (1 - value) * 60, offset.dy * (1 - value) * 60),
            child: animChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Interactive container that applies a subtle scale reduction when tapped.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final Duration duration;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.97,
    this.duration = const Duration(milliseconds: 90),
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? widget.scaleDown : 1.0,
        duration: widget.duration,
        curve: Curves.easeInOut,
        child: widget.child,
      ),
    );
  }
}

/// Standard AppSectionHeader using SectionTitleRow underneath with responsive overflow safety.
class AppSectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  final TextStyle? titleStyle;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.padding = const EdgeInsets.symmetric(vertical: 6.0),
    this.titleStyle,
  });

  @override
  Widget build(BuildContext context) {
    return SectionTitleRow(
      title: title,
      trailing: action,
      padding: padding,
      titleStyle: titleStyle ?? AppTextStyles.titleMedium,
    );
  }
}
