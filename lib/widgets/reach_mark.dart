import 'package:flutter/material.dart';

/// Brand colors shared by the app icon, the splash screen and the native launch
/// screens (which hardcode [violet]). They match the app theme; the splash
/// needs them fixed so it blends with the launch screen.
abstract final class ReachBrand {
  static const violet = Color(0xFF8B5CF6);
  static const indigo = Color(0xFF6366F1);
  static const amber = Color(0xFFFBBF24);
}

/// The "Fingertip" r: an arm reaching out to a dot, the person who matters.
/// Drawn in the wordmark's coordinates, with its baseline at y = 762.
class ReachLetterR {
  final double weight;
  final Offset dot;
  final double dotRadius;

  /// Radius cleared around the dot, so the arm stops just short of it.
  final double clearRadius;

  const ReachLetterR({
    required this.weight,
    required this.dot,
    required this.dotRadius,
    required this.clearRadius,
  });

  /// [draw] (0–1) is how much of the letter is drawn; [pop] scales the dot and
  /// may overshoot 1.
  void paint(Canvas canvas, Color color, {double draw = 1, double pop = 1}) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = weight;

    // A layer, so clearing around the dot leaves whatever is behind the logo.
    canvas.saveLayer(null, Paint());
    final stem = (draw * 2).clamp(0.0, 1.0);
    if (stem > 0) {
      canvas.drawLine(const Offset(156, 762), Offset(156, 762 - 464 * stem), pen);
    }
    final arm = (draw * 2 - 1).clamp(0.0, 1.0);
    if (arm > 0) {
      final path = Path()
        ..moveTo(156, 560)
        ..cubicTo(156, 420, 230, 354, 372, 354);
      final metric = path.computeMetrics().single;
      canvas.drawPath(metric.extractPath(0, metric.length * arm), pen);
    }
    if (pop > 0) {
      canvas.drawCircle(dot, clearRadius * pop, Paint()..blendMode = BlendMode.clear);
    }
    canvas.restore();
    if (pop > 0) canvas.drawCircle(dot, dotRadius * pop, Paint()..color = ReachBrand.amber);
  }
}

/// Paints the r on its own, as on the app icon. Slightly heavier than in the
/// wordmark so it holds up small. See tool/generate_app_icon.dart.
class ReachMarkPainter extends CustomPainter {
  final Color color;
  const ReachMarkPainter({required this.color});

  /// Side of the square the mark is designed in.
  static const designSize = 1024.0;

  static const _r = ReachLetterR(
    weight: 124,
    dot: Offset(420, 316),
    dotRadius: 88,
    clearRadius: 118,
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.shortestSide / designSize);
    // Set a little right of and below true center: the heavy stem is on the
    // left, so centering the outline makes the letter look off to that side.
    canvas.translate(215, -10);
    canvas.scale(1.1);
    _r.paint(canvas, color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ReachMarkPainter oldDelegate) => oldDelegate.color != color;
}
