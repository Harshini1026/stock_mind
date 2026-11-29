import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../../domain/voice/voice_models.dart';
import '../../common/common.dart';
import '../../shell/app_shell.dart';

/// A glowing sphere drawn with gradients and [CustomPainter].
///
/// Transitions visually between idle (slow floating, gentle pulse),
/// listening (larger, pulsing with expanding translucent rings),
/// processing (rotating gradient shimmer), and speaking (rhythmic scale pulse).
class VoiceOrb extends ConsumerStatefulWidget {
  final AssistantStatus status;
  final double size;
  final VoidCallback? onTap;
  final bool showEyes;

  const VoiceOrb({
    super.key,
    required this.status,
    this.size = 150.0,
    this.onTap,
    this.showEyes = true,
  });

  @override
  ConsumerState<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends ConsumerState<VoiceOrb>
    with TickerProviderStateMixin {
  late final AnimationController _floatController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _updatePulseAnimation();
  }

  void _updatePulseAnimation() {
    switch (widget.status) {
      case AssistantStatus.listening:
        _pulseController.duration = const Duration(milliseconds: 1400);
        if (!_pulseController.isAnimating) {
          _pulseController.repeat();
        }
      case AssistantStatus.speaking:
        _pulseController.duration = const Duration(milliseconds: 600);
        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      case AssistantStatus.processing:
        _pulseController.duration = const Duration(milliseconds: 2200);
        if (!_pulseController.isAnimating) {
          _pulseController.repeat();
        }
      case AssistantStatus.idle:
      case AssistantStatus.error:
        _pulseController.stop();
        _pulseController.reset();
    }
  }

  @override
  void didUpdateWidget(VoiceOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _updatePulseAnimation();
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAssistantTab = ref.watch(selectedTabProvider) == 2;

    // Pause heavy ticker animations when Assistant tab is not active
    if (!isAssistantTab) {
      if (_floatController.isAnimating) _floatController.stop();
      if (_pulseController.isAnimating) _pulseController.stop();
    } else {
      if (!_floatController.isAnimating) _floatController.repeat(reverse: true);
      if (!_pulseController.isAnimating &&
          widget.status != AssistantStatus.idle &&
          widget.status != AssistantStatus.error) {
        _updatePulseAnimation();
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget orb = AnimatedBuilder(
      animation: Listenable.merge([_floatController, _pulseController]),
      builder: (context, _) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _OrbCustomPainter(
            floatVal: _floatController.value,
            pulseVal: _pulseController.value,
            status: widget.status,
            showEyes: widget.showEyes,
            isDark: isDark,
          ),
        );
      },
    );

    if (widget.onTap != null) {
      orb = PressableScale(
        onTap: widget.onTap,
        child: orb,
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Center(child: orb),
    );
  }
}

class _OrbCustomPainter extends CustomPainter {
  final double floatVal;
  final double pulseVal;
  final AssistantStatus status;
  final bool showEyes;
  final bool isDark;

  _OrbCustomPainter({
    required this.floatVal,
    required this.pulseVal,
    required this.status,
    required this.showEyes,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerW = size.width / 2;
    final centerH = size.height / 2;

    // Floating vertical offset (idle only)
    final floatY = status == AssistantStatus.idle
        ? (floatVal - 0.5) * (size.height * 0.05)
        : 0.0;
    final center = Offset(centerW, centerH + floatY);

    // Compute base radius
    final baseRadius = size.width * 0.36;
    double radius = baseRadius;

    switch (status) {
      case AssistantStatus.listening:
        radius = baseRadius * (1.12 + 0.05 * sin(pulseVal * 2 * pi));
      case AssistantStatus.speaking:
        radius = baseRadius * (1.0 + 0.07 * sin(pulseVal * 2 * pi));
      case AssistantStatus.processing:
        radius = baseRadius * 1.03;
      case AssistantStatus.idle:
        radius = baseRadius * (0.97 + 0.04 * floatVal);
      case AssistantStatus.error:
        radius = baseRadius * 0.98;
    }

    // 1. Listening expanding ripple rings
    if (status == AssistantStatus.listening) {
      final maxRingRadius = size.width * 0.48;
      for (int i = 0; i < 2; i++) {
        final progress = (pulseVal + (i * 0.5)) % 1.0;
        final ringR = radius + (maxRingRadius - radius) * progress;
        final alpha = (1.0 - progress).clamp(0.0, 1.0) * 0.40;

        final ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = AppColors.sky.withValues(alpha: alpha);

        canvas.drawCircle(center, ringR, ringPaint);
      }
    }

    // 2. Soft outer glow
    final glowColor = switch (status) {
      AssistantStatus.listening => AppColors.sky,
      AssistantStatus.speaking => AppColors.lightBlue,
      AssistantStatus.processing => AppColors.midBlue,
      AssistantStatus.error => Colors.redAccent,
      AssistantStatus.idle => AppColors.deepBlue,
    };

    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: isDark ? 0.35 : 0.25)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.38);

    canvas.drawCircle(center, radius * 1.15, glowPaint);

    // 3. Sphere Gradient Body
    Offset focalOffset;
    if (status == AssistantStatus.processing) {
      final angle = pulseVal * 2 * pi;
      focalOffset = center + Offset(cos(angle) * (radius * 0.4), sin(angle) * (radius * 0.4));
    } else {
      focalOffset = center + Offset(-radius * 0.35, -radius * 0.35);
    }

    final sphereGradient = RadialGradient(
      center: Alignment(
        (focalOffset.dx - center.dx) / radius,
        (focalOffset.dy - center.dy) / radius,
      ),
      radius: 0.95,
      colors: const [
        AppColors.sky,
        AppColors.lightBlue,
        AppColors.deepBlue,
        AppColors.navy,
      ],
      stops: const [0.0, 0.42, 0.78, 1.0],
    );

    final spherePaint = Paint()
      ..shader = sphereGradient.createShader(
        Rect.fromCircle(center: center, radius: radius),
      );

    canvas.drawCircle(center, radius, spherePaint);

    // 4. Specular Highlight (soft top-left reflection)
    final highlightCenter = center + Offset(-radius * 0.32, -radius * 0.32);
    final highlightPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.65),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: highlightCenter, radius: radius * 0.45),
      );

    canvas.drawCircle(highlightCenter, radius * 0.45, highlightPaint);

    // 5. Two cute white eyes (if showEyes and large enough)
    if (showEyes && radius >= 22) {
      final eyeWidth = radius * 0.12;
      double eyeHeight;

      switch (status) {
        case AssistantStatus.listening:
          eyeHeight = radius * 0.24; // Wide open
        case AssistantStatus.speaking:
          eyeHeight = radius * 0.16 + radius * 0.07 * sin(pulseVal * 4 * pi);
        case AssistantStatus.processing:
          eyeHeight = radius * 0.06; // Squinting
        case AssistantStatus.idle:
        case AssistantStatus.error:
          eyeHeight = radius * 0.18;
      }

      final eyePaint = Paint()..color = Colors.white;
      final eyeRadius = Radius.circular(eyeWidth / 2);

      // Left Eye
      final leftEyeRect = Rect.fromCenter(
        center: center + Offset(-radius * 0.22, -radius * 0.04),
        width: eyeWidth,
        height: eyeHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(leftEyeRect, eyeRadius),
        eyePaint,
      );

      // Right Eye
      final rightEyeRect = Rect.fromCenter(
        center: center + Offset(radius * 0.22, -radius * 0.04),
        width: eyeWidth,
        height: eyeHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rightEyeRect, eyeRadius),
        eyePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbCustomPainter oldDelegate) {
    return oldDelegate.floatVal != floatVal ||
        oldDelegate.pulseVal != pulseVal ||
        oldDelegate.status != status ||
        oldDelegate.isDark != isDark;
  }
}
