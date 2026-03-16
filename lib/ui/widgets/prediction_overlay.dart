import 'package:flutter/material.dart';
import 'glass_card.dart';

class PredictionOverlay extends StatelessWidget {
  final String prediction;
  final bool animateIn;

  const PredictionOverlay({
    super.key,
    required this.prediction,
    required this.animateIn,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: animateIn ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.elasticOut,
      child: AnimatedOpacity(
        opacity: animateIn ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Translation',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 14.0,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 12.0),
              Text(
                prediction,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 84.0,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
