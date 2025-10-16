import 'package:flutter/material.dart';

class PulsingMicButtonFilled extends StatefulWidget {
  final bool isRecording;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final Color? pulseColor;
  final double iconSize;
  final double size;

  const PulsingMicButtonFilled({
    super.key,
    required this.isRecording,
    this.onPressed,
    this.iconColor,
    this.pulseColor,
    required this.iconSize,
    required this.size,
  });

  @override
  State<PulsingMicButtonFilled> createState() => _PulsingMicButtonFilledState();
}

class _PulsingMicButtonFilledState extends State<PulsingMicButtonFilled> with TickerProviderStateMixin {
  late List<AnimationController> _pulseControllers;
  late List<Animation<double>> _scaleAnimations;
  late List<Animation<double>> _opacityAnimations;

  final int _pulseCount = 3;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _pulseControllers = List.generate(
      _pulseCount,
      (index) => AnimationController(
        duration: const Duration(milliseconds: 1800),
        vsync: this,
      ),
    );

    _scaleAnimations = _pulseControllers.map((controller) {
      return Tween<double>(begin: 1.0, end: 2.2).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeOut),
      );
    }).toList();

    _opacityAnimations = _pulseControllers.map((controller) {
      return Tween<double>(begin: 0.4, end: 0.0).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeOut),
      );
    }).toList();

    if (widget.isRecording) {
      _startPulseAnimation();
    }
  }

  void _startPulseAnimation() {
    for (int i = 0; i < _pulseControllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 500), () {
        if (mounted && widget.isRecording) {
          _pulseControllers[i].repeat();
        }
      });
    }
  }

  void _stopPulseAnimation() {
    for (var controller in _pulseControllers) {
      controller.stop();
      controller.reset();
    }
  }

  @override
  void didUpdateWidget(PulsingMicButtonFilled oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording != oldWidget.isRecording) {
      if (widget.isRecording) {
        _startPulseAnimation();
      } else {
        _stopPulseAnimation();
      }
    }
  }

  @override
  void dispose() {
    for (var controller in _pulseControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: widget.onPressed,
      child: SizedBox(
        width: widget.iconSize * 3,
        height: widget.iconSize * 3,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Pulsing filled circles (only visible when recording)
            if (widget.isRecording)
              ...List.generate(_pulseCount, (index) {
                return AnimatedBuilder(
                  animation: _pulseControllers[index],
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _scaleAnimations[index].value,
                      child: Opacity(
                        opacity: _opacityAnimations[index].value,
                        child: Container(
                          width: widget.iconSize + 20,
                          height: widget.iconSize + 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (widget.pulseColor ?? colorScheme.error).withOpacity(0.3),
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),

            // Main icon button
            Container(
              width: widget.size + 20,
              height: widget.size + 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.error,
              ),
              child: Icon(
                widget.isRecording ? Icons.stop : Icons.mic_rounded,
                size: widget.iconSize,
                color: widget.iconColor ?? (colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
