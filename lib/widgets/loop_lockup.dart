import 'package:flutter/material.dart';
import 'package:vivapro/widgets/loop_mark.dart';

/// The mark above the app name, white, as shown on the splash and welcome
/// screens. Both use it so one can fade into the other without a jump.
class LoopLockup extends StatelessWidget {
  final Animation<double> draw;
  final Animation<double> name;

  const LoopLockup({
    super.key,
    this.draw = kAlwaysCompleteAnimation,
    this.name = kAlwaysCompleteAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loop',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: draw,
            builder: (context, _) => CustomPaint(
              size: const Size.square(176),
              painter: LoopMarkPainter(color: Colors.white, progress: draw.value),
            ),
          ),
          FadeTransition(
            opacity: name,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(name),
              child: Text(
                'Loop',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
