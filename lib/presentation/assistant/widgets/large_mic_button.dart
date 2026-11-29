import 'package:flutter/material.dart';
import '../../../core/l10n/ui_strings.dart';
import '../../../core/theme/theme.dart';
import '../../../domain/voice/voice_models.dart';

class LargeMicButton extends StatefulWidget {
  final AssistantStatus status;
  final VoidCallback onTap;

  const LargeMicButton({
    super.key,
    required this.status,
    required this.onTap,
  });

  @override
  State<LargeMicButton> createState() => _LargeMicButtonState();
}

class _LargeMicButtonState extends State<LargeMicButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    if (widget.status == AssistantStatus.listening) {
      _pulseController.repeat(reverse: true);
    }

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(LargeMicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == AssistantStatus.listening) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
        _pulseController.reset();
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _getStatusLabel(BuildContext context) {
    final isTamil = context.appLanguage == AppLanguage.tamil;
    switch (widget.status) {
      case AssistantStatus.listening:
        return isTamil ? 'கேட்கிறேன்...' : 'Listening...';
      case AssistantStatus.processing:
        return isTamil ? 'யோசிக்கிறேன்...' : 'Processing...';
      case AssistantStatus.speaking:
        return isTamil ? 'பேசுகிறேன்...' : 'Speaking...';
      case AssistantStatus.error:
        return isTamil ? 'பிழை ஏற்பட்டது (மீண்டும் முயற்சி)' : 'Something went wrong (Retry)';
      case AssistantStatus.idle:
        return isTamil ? 'பேசுங்கள்' : 'Tap to speak';
    }
  }

  Color _getButtonColor(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    switch (widget.status) {
      case AssistantStatus.listening:
        return semantics.error;
      case AssistantStatus.processing:
        return colors.secondary;
      case AssistantStatus.speaking:
        return colors.primary;
      case AssistantStatus.error:
        return semantics.warning;
      case AssistantStatus.idle:
        return colors.primary;
    }
  }

  Widget _buildIcon(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    switch (widget.status) {
      case AssistantStatus.listening:
        return Icon(
          Icons.mic_rounded,
          size: 42,
          color: semantics.onError,
        );
      case AssistantStatus.processing:
        return SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(
            strokeWidth: 3.5,
            valueColor: AlwaysStoppedAnimation<Color>(colors.onSecondary),
          ),
        );
      case AssistantStatus.speaking:
        return Icon(
          Icons.volume_up_rounded,
          size: 42,
          color: colors.onPrimary,
        );
      case AssistantStatus.error:
        return Icon(
          Icons.refresh_rounded,
          size: 42,
          color: semantics.onWarning,
        );
      case AssistantStatus.idle:
        return Icon(
          Icons.mic_rounded,
          size: 42,
          color: colors.onPrimary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isListening = widget.status == AssistantStatus.listening;
    final btnColor = _getButtonColor(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            final scale = isListening ? _scaleAnimation.value : 1.0;
            return Transform.scale(
              scale: scale,
              child: child,
            );
          },
          child: Semantics(
            button: true,
            label: _getStatusLabel(context),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: widget.onTap,
                customBorder: const CircleBorder(),
                child: Ink(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: btnColor,
                    boxShadow: [
                      BoxShadow(
                        color: btnColor.withValues(alpha: isListening ? 0.45 : 0.25),
                        blurRadius: isListening ? 16 : 8,
                        spreadRadius: isListening ? 4 : 1,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _buildIcon(context),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _getStatusLabel(context),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: widget.status == AssistantStatus.listening
                ? context.semanticColors.error
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
