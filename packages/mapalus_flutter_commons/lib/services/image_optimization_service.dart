import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:mapalus_flutter_commons/services/logging_service.dart';
import 'package:path_provider/path_provider.dart';

/// Utility service to resize and compress images before upload.
///
/// Uses native image compression via `flutter_image_compress` for
/// fast processing on device.
class ImageOptimizationService {
  ImageOptimizationService._();

  /// Optimize [input] by resizing to fit within [maxWidth]×[maxHeight]
  /// and compressing to [quality]% JPEG.
  ///
  /// Returns a new [File] in the system temp directory.
  /// The caller is responsible for cleanup if needed.
  static Future<File?> optimize(
    File input, {
    int maxWidth = 1024,
    int maxHeight = 720,
    int quality = 85,
    ScopedLogger? logger,
  }) async {
    logger?.info(
      'optimize',
      'input=${input.path}, '
          'maxWidth=$maxWidth, maxHeight=$maxHeight, quality=$quality',
    );

    final inputSize = await input.length();
    logger?.info('optimize', 'inputSize=${_formatBytes(inputSize)}');

    final dir = await getTemporaryDirectory();
    final targetPath =
        '${dir.path}/optimized_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final result = await FlutterImageCompress.compressAndGetFile(
      input.absolute.path,
      targetPath,
      minWidth: maxWidth,
      minHeight: maxHeight,
      quality: quality,
      format: CompressFormat.jpeg,
    );

    if (result == null) {
      logger?.warning('optimize', 'compression returned null');
      return null;
    }

    final outputFile = File(result.path);
    final outputSize = await outputFile.length();

    logger?.info(
      'optimize',
      'outputSize=${_formatBytes(outputSize)}, '
          'saved=${_formatBytes(inputSize - outputSize)}',
    );

    return outputFile;
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}
