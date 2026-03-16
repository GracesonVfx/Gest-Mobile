import 'package:flutter/material.dart';

class SiriWaveAnimation extends StatefulWidget {
  final bool isActive;
  final double size;

  const SiriWaveAnimation({
    super.key,
    required this.isActive,
    this.size = 200.0,
  });

  @override
  State<SiriWaveAnimation> createState() => _SiriWaveAnimationState();
}

class _SiriWaveAnimationState extends State<SiriWaveAnimation> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.8, end: 1.2), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.8), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine));

    _fadeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.3, end: 0.8), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.8, end: 0.3), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    if (widget.isActive) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SiriWaveAnimation oldWidget) {
    if (widget.isActive && !oldWidget.isActive) {
      _controller.repeat();
    } else if (!widget.isActive && oldWidget.isActive) {
      _controller.stop();
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Center(
            child: Container(
              width: widget.size * _scaleAnimation.value,
              height: widget.size * _scaleAnimation.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF06b6d4).withAlpha((_fadeAnimation.value * 255).toInt()), // Cyan
                    const Color(0xFFa855f7).withAlpha(0), // Purple fading out
                  ],
                  stops: const [0.3, 1.0],
                ),
                boxShadow: [
                  if (widget.isActive)
                    BoxShadow(
                      color: const Color(0xFF06b6d4).withAlpha((_fadeAnimation.value * 0.5 * 255).toInt()),
                      blurRadius: 40.0,
                      spreadRadius: 20.0,
                    ),
                  if (widget.isActive)
                    BoxShadow(
                      color: const Color(0xFFa855f7).withAlpha((_fadeAnimation.value * 0.5 * 255).toInt()),
                      blurRadius: 60.0,
                      spreadRadius: 10.0,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
