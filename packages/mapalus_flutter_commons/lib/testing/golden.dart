import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets image tests differ by up to [limit] of their pixels, because each machine draws the edges of
/// letters a little differently. Moving or resizing something changes far more. Call from `setUpAll`.
void allowSmallGoldenDifference({double limit = 0.003}) {
  final normal = goldenFileComparator as LocalFileComparator;
  goldenFileComparator = _TolerantComparator(normal.basedir, limit);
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
