import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mapalus_flutter_commons/services/image_optimization_service.dart';
import 'package:mapalus_flutter_commons/shared/theme/theme.dart';
import 'package:mapalus_flutter_commons/widgets/camera_guide_screen.dart';
import 'package:mapalus_flutter_commons/widgets/custom_image.dart';

/// Reusable image picker widget that lets users choose from gallery
/// or take a photo with a camera guide overlay.
///
/// The picked/captured image is automatically optimized (resized + compressed)
/// before being returned via [onImagePicked].
///
/// ```dart
/// ImagePickerWidget(
///   currentImageUrl: partner.image,
///   onImagePicked: (file) => controller.uploadImage(file),
///   width: 64,
///   height: 64,
///   placeholder: const Icon(Icons.store_rounded),
/// )
/// ```
class ImagePickerWidget extends StatelessWidget {
  const ImagePickerWidget({
    super.key,
    this.currentImageUrl,
    this.currentImageFile,
    required this.onImagePicked,
    this.width,
    this.height,
    this.placeholder,
    this.enabled = true,
    this.showEditBadge = true,
    this.optimizeImage = true,
    this.maxWidth = 1024,
    this.maxHeight = 720,
    this.quality = 85,
    this.borderRadius,
    this.guideAspectRatio = 1024 / 720,
    this.guideLabel = 'Posisikan objek di dalam bingkai',
    this.frontCamera = false,
  });

  /// URL of the currently displayed network image.
  final String? currentImageUrl;

  /// Local file to display (takes priority over [currentImageUrl]).
  final File? currentImageFile;

  /// Callback with the processed image file.
  final ValueChanged<File> onImagePicked;

  /// Widget dimensions. Defaults to 64×64.
  final double? width;
  final double? height;

  /// Custom placeholder when no image is set.
  final Widget? placeholder;

  /// Whether interaction is enabled. Set to `false` during uploads.
  final bool enabled;

  /// Whether to show the camera icon badge in the corner.
  final bool showEditBadge;

  /// Whether to auto-optimize the image before callback.
  final bool optimizeImage;

  /// Max width for optimization.
  final int maxWidth;

  /// Max height for optimization.
  final int maxHeight;

  /// JPEG quality (1-100) for optimization.
  final int quality;

  /// Border radius of the image container.
  final BorderRadius? borderRadius;

  /// Aspect ratio for the camera guide frame.
  final double guideAspectRatio;

  /// Helper text shown above the camera guide frame.
  final String guideLabel;

  /// For a selfie.
  final bool frontCamera;

  @override
  Widget build(BuildContext context) {
    final w = width ?? 64;
    final h = height ?? 64;
    final radius = borderRadius ?? BorderRadius.circular(BaseSize.radiusMd);

    return GestureDetector(
      onTap: enabled ? () => _showPickerSheet(context) : null,
      child: Stack(
        children: [
          // Image container
          Container(
            width: w,
            height: h,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: context.colors.canvas,
              borderRadius: radius,
            ),
            child: _buildImage(context),
          ),

          // Edit badge
          if (showEditBadge)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: enabled ? context.colors.brand : context.colors.inkLo,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: context.colors.onBrand,
                  size: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImage(BuildContext context) {
    // Priority: local file > network URL > placeholder
    if (currentImageFile != null) {
      return Image.file(
        currentImageFile!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    final url = currentImageUrl ?? '';
    if (url.isNotEmpty && url.contains('http')) {
      return CustomImage(imageUrl: url);
    }

    return placeholder ??
        Icon(Icons.add_a_photo_rounded, color: context.colors.inkLo, size: 28);
  }

  void _showPickerSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: sheetContext.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              Text('Pilih Foto', style: sheetContext.text.h3),
              const SizedBox(height: 16),

              // Camera option
              _PickerOption(
                icon: Icons.camera_alt_rounded,
                label: 'Kamera',
                subtitle: 'Ambil foto baru',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickFromCamera(context);
                },
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Divider(color: sheetContext.colors.border, height: 1),
              ),

              // Gallery option
              _PickerOption(
                icon: Icons.photo_library_rounded,
                label: 'Galeri',
                subtitle: 'Pilih dari galeri',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickFromGallery(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    await _processAndReturn(file);
  }

  Future<void> _pickFromCamera(BuildContext context) async {
    if (!context.mounted) return;

    final file = await Navigator.of(context).push<File>(
      MaterialPageRoute(
        // Dark in every mode, to see the photo and not the screen.
        builder: (_) => Theme(
          data: appDarkTheme,
          child: CameraGuideScreen(
            guideAspectRatio: guideAspectRatio,
            guideLabel: guideLabel,
            frontCamera: frontCamera,
          ),
        ),
      ),
    );

    if (file == null) return;
    await _processAndReturn(file);
  }

  Future<void> _processAndReturn(File rawFile) async {
    if (!optimizeImage) {
      onImagePicked(rawFile);
      return;
    }

    final optimized = await ImageOptimizationService.optimize(
      rawFile,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      quality: quality,
    );

    onImagePicked(optimized ?? rawFile);
  }
}

// ─── Bottom sheet option tile ─────────────────────────────────────────────────

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: context.colors.tile(radius: 10),
              child: Icon(icon, color: context.colors.brand, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.text.bodyMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: context.text.small.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: context.colors.inkLo,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
