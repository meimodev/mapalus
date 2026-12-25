import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/testing.dart';

/// A white 100×100 image with the first [black] pixels black.
Future<Uint8List> _png(int black, {int width = 100}) async {
  final canvas = ui.PictureRecorder();
  final paint = ui.Canvas(canvas)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
  for (var i = 0; i < black; i++) {
    paint.drawRect(
      ui.Rect.fromLTWH(i % 100, (i ~/ 100).toDouble(), 1, 1),
      ui.Paint()..isAntiAlias = false,
    );
  }
  final image = await canvas.endRecording().toImage(width, 100);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

void main() {
  test('image tests forgive 0.3% of the pixels, not more', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final folder = Directory.systemTemp.createTempSync('golden');
    final normal = goldenFileComparator;
    addTearDown(() {
      goldenFileComparator = normal;
      folder.deleteSync(recursive: true);
    });
    goldenFileComparator = LocalFileComparator(folder.uri.resolve('a.dart'));
    allowSmallGoldenDifference();

    final golden = Uri.parse('white.png');
    await goldenFileComparator.update(golden, await _png(0));
    expect(await goldenFileComparator.compare(await _png(30), golden), isTrue);
    for (final wrong in [await _png(31), await _png(0, width: 99)]) {
      await expectLater(
        goldenFileComparator.compare(wrong, golden),
        throwsA(isA<FlutterError>()),
      );
    }
  });
}
