import 'package:flutter/material.dart';

/// Brand colors shared by the app icon, the splash screen and the native launch
/// screens (which hardcode [violet]). They match the app theme's primary and
/// secondary; the splash needs them fixed so it blends with the launch screen.
abstract final class LoopBrand {
  static const violet = Color(0xFF8B5CF6);
  static const indigo = Color(0xFF6366F1);
}

/// Paints the Loop "signature" mark: a handwritten l drawn as a single stroke.
///
/// [progress] (0–1) is how much of the stroke has been drawn. This path is the
/// source for the app icons too: see tool/generate_app_icon.dart.
class LoopMarkPainter extends CustomPainter {
  final Color color;
  final double progress;

  const LoopMarkPainter({required this.color, this.progress = 1});

  /// Side of the square the mark is designed in.
  static const designSize = 1024.0;

  static final Path _path = Path()
    ..moveTo(322, 700)
    ..cubicTo(450, 660, 626, 450, 626, 290)
    ..cubicTo(626, 214, 588, 172, 540, 172)
    ..cubicTo(458, 172, 424, 310, 424, 480)
    ..cubicTo(424, 690, 470, 836, 584, 836)
    ..cubicTo(642, 836, 684, 806, 712, 760);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final metric = _path.computeMetrics().single;
    canvas.scale(size.shortestSide / designSize);
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 84
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(LoopMarkPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
