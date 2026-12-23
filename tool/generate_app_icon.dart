// Renders the app icon source images from ReachMarkPainter. Run with:
//   flutter test tool/generate_app_icon.dart && dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/widgets/reach_mark.dart';

const _size = Size.square(1024);

void _background(Canvas canvas) {
  canvas.drawRect(
    Offset.zero & _size,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [ReachBrand.violet, ReachBrand.indigo],
      ).createShader(Offset.zero & _size),
  );
}

void _mark(Canvas canvas, {double scale = 1}) {
  canvas.save();
  canvas.translate(512, 512);
  canvas.scale(scale);
  canvas.translate(-512, -512);
  const ReachMarkPainter(color: Colors.white).paint(canvas, _size);
  canvas.restore();
}

Future<void> _save(String name, void Function(Canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final image = await recorder.endRecording().toImage(1024, 1024);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('design/app_icon/$name.png')..createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('generate app icon images', () async {
    await _save('icon', (c) {
      _background(c);
      _mark(c);
    });
    await _save('background', _background);
    // Android masks adaptive icons to the middle ~61%; 0.72 keeps the mark inside.
    await _save('foreground', (c) => _mark(c, scale: 0.72));
  });
}
