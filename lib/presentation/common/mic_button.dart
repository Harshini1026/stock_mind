import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

/// Interactive Voice Microphone Button featuring:
/// - Blue/Sky gradient circle with crisp white icon
/// - Subtle glow shadow
/// - Animated pulsing scale when `isListening` is active
class MicButton extends StatefulWidget {
  const MicButton({
    super.key,
    required this.onPressed,
    this.isListening = false,
    this.size = 64.0,
    this.tooltip = 'Voice assistant',
  });

  final VoidCallback onPressed;
  final bool isListening;
  final double size;
  final String tooltip;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.14).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 12.0, end: 28.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.isListening) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening != oldWidget.isListening) {
      if (widget.isListening) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.stop();
        _pulseController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 250),
        );
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final semantics = context.semanticColors;

    final gradientColors = widget.isListening
        ? [
            semantics.warning,
            semantics.warningContainer,
          ] // Listening amber/orange pulse
        : (isDark
              ? [colors.primaryContainer, colors.primary]
              : [colors.onPrimaryContainer, colors.primary]);

    final glowColor = widget.isListening
        ? semantics.warning
        : colors.primary;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = widget.isListening ? _scaleAnimation.value : 1.0;
        final glowRadius = widget.isListening ? _glowAnimation.value : 10.0;

        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(
                    alpha: widget.isListening ? 0.45 : 0.25,
                  ),
                  blurRadius: glowRadius,
                  spreadRadius: widget.isListening ? 3 : 1,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: widget.onPressed,
                customBorder: const CircleBorder(),
                child: Center(
                  child: Icon(
                    widget.isListening
                        ? Icons.mic_rounded
                        : Icons.mic_none_rounded,
                    color: colors.onPrimary,
                    size: widget.size * 0.48,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
