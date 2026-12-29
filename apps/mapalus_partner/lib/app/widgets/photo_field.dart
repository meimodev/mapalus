import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Photos are cut to this shape when they are picked.
const photoRatio = 1024 / 720;

/// The photo as it will be shown. A tap takes or picks another.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    this.file,
    this.url = '',
    required this.icon,
    required this.onPicked,
    this.name,
    this.selfie = false,
  });

  /// Picked, but not saved yet.
  final File? file;
  final String url;

  /// Without a photo.
  final IconData icon;
  final ValueChanged<File> onPicked;

  /// What to photograph, where a form asks for more than one.
  final String? name;
  final bool selfie;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = file != null || url.contains('http');
    final label = hasPhoto ? 'Ganti foto' : 'Tambah foto';
    return Semantics(
      button: true,
      label: [label, ?name].join(': '),
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: photoRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImagePickerWidget(
              width: double.infinity,
              height: double.infinity,
              borderRadius: BorderRadius.circular(16.r),
              showEditBadge: false,
              currentImageFile: file,
              currentImageUrl: url,
              onImagePicked: onPicked,
              guideLabel: name ?? 'Posisikan objek di dalam bingkai',
              guideAspectRatio: selfie ? 3 / 4 : photoRatio,
              frontCamera: selfie,
              placeholder: Container(
                color: context.colors.surfaceAlt,
                alignment: Alignment.center,
                child: Icon(icon, size: 56.sp, color: context.colors.inkLo),
              ),
            ),
            Positioned(
              right: 12.w,
              bottom: 12.h,
              child: IgnorePointer(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(999.r),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_camera_outlined,
                        size: 18.sp,
                        color: context.colors.inkHi,
                      ),
                      SizedBox(width: 8.w),
                      Text(label, style: context.text.bodyStrong),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
