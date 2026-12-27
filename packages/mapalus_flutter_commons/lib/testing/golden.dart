import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';

/// Lets image tests differ by up to [limit] of their pixels, because each machine draws the edges of
/// letters a little differently. Moving or resizing something changes far more. Call from `setUpAll`.
void allowSmallGoldenDifference({double limit = 0.003}) {
  final normal = goldenFileComparator as LocalFileComparator;
  goldenFileComparator = _TolerantComparator(normal.basedir, limit);
}

/// The mode that `goldenApp` shows.
final goldenMode = ValueNotifier(ThemeMode.dark);

/// Compares [finder] with `<path>.png` in dark, then switches the open screen to light and compares
/// it with `<path>_light.png`. So a color that does not follow the mode shows up too.
Future<void> expectGoldens(
  WidgetTester tester,
  Finder finder,
  String path,
) async {
  Future<void> show(ThemeMode mode) async {
    goldenMode.value = mode;
    await tester.pump();
    // First the theme fades over, then buttons and fields fade to the colors it ends on.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  addTearDown(() => goldenMode.value = ThemeMode.dark);
  await expectLater(finder, matchesGoldenFile('$path.png'));
  await show(ThemeMode.light);
  await expectLater(finder, matchesGoldenFile('${path}_light.png'));
  await show(ThemeMode.dark);
}

class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(Uri folder, this.limit) : super(folder.resolve('_.dart'));

  final double limit;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    try {
      // Images of different sizes count as 100% different.
      if (result.passed || result.diffPercent <= limit) return true;
      throw FlutterError(await generateFailureOutput(result, golden, basedir));
    } finally {
      result.dispose();
    }
  }
}
