import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:vivapro/widgets/reach_mark.dart';

/// The app name as a logo, white, as shown on the splash and welcome screens.
/// Both use it so one can fade into the other without a jump.
class ReachWordmark extends StatelessWidget {
  /// Plays the opening: the r draws itself, the dot pops in at its fingertip,
  /// then the rest of the name follows.
  final Animation<double> animation;
  final double width;

  const ReachWordmark({super.key, this.animation = kAlwaysCompleteAnimation, this.width = 260});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Reach',
      image: true,
      child: CustomPaint(
        size: Size(width, width * _WordmarkPainter.bounds.height / _WordmarkPainter.bounds.width),
        painter: _WordmarkPainter(animation),
      ),
    );
  }
}

class _WordmarkPainter extends CustomPainter {
  final Animation<double> animation;
  _WordmarkPainter(this.animation) : super(repaint: animation);

  static const bounds = Rect.fromLTRB(100, 90, 2416, 762);
  static const _weight = 112.0;

  static const _r = ReachLetterR(
    weight: _weight,
    dot: Offset(410, 318),
    dotRadius: 78,
    clearRadius: 106,
  );

  /// How far right the r starts, so that it is centered while alone.
  static const _rAloneShift = 964.0;

  static const _draw = Interval(0, 0.42, curve: Curves.easeInOutCubic);
  static const _pop = Interval(0.4, 0.62, curve: Curves.easeOutBack);
  static const _shift = Interval(0.56, 0.84, curve: Curves.easeInOutCubic);

  static const _letters = [_e, _a, _c, _h];

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    canvas.save();
    canvas.scale(size.width / bounds.width);
    canvas.translate(-bounds.left, -bounds.top);
    canvas.translate(lerpDouble(_rAloneShift, 0, _shift.transform(t))!, 0);
    _r.paint(canvas, Colors.white, draw: _draw.transform(t), pop: _pop.transform(t));

    for (final (i, letter) in _letters.indexed) {
      final start = 0.64 + i * 0.05;
      final shown = Interval(start, start + 0.18, curve: Curves.easeOutCubic).transform(t);
      if (shown == 0) continue;
      // As one layer, or overlapping strokes would show through while fading.
      canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: shown));
      canvas.translate(-120 * (1 - shown), 0);
      letter(
        canvas,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = _weight,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  static Rect _bowl(double x) => Rect.fromCircle(center: Offset(x, 530), radius: 176);

  static void _e(Canvas canvas, Paint pen) {
    // From the end of the bar, over the top, round to the lower right.
    canvas.drawArc(_bowl(732), 0, -5.56, false, pen);
    canvas.drawLine(
      const Offset(556, 530),
      const Offset(963, 530),
      Paint.from(pen)..strokeWidth = 96,
    );
  }

  static void _a(Canvas canvas, Paint pen) {
    canvas.drawCircle(const Offset(1256, 530), 176, pen);
    canvas.drawLine(const Offset(1432, 298), const Offset(1432, 762), pen);
  }

  static void _c(Canvas canvas, Paint pen) {
    canvas.drawArc(_bowl(1766), -0.76, -4.76, false, pen);
  }

  static void _h(Canvas canvas, Paint pen) {
    canvas.drawLine(const Offset(2060, 90), const Offset(2060, 762), pen);
    canvas.drawPath(
      Path()
        ..moveTo(2060, 530)
        ..cubicTo(2060, 410, 2124, 354, 2210, 354)
        ..cubicTo(2310, 354, 2360, 420, 2360, 530)
        ..lineTo(2360, 762),
      pen,
    );
  }

  @override
  bool shouldRepaint(_WordmarkPainter oldDelegate) => oldDelegate.animation != animation;
}
