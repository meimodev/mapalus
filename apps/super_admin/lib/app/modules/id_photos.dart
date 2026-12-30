import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';

/// Null if there is none: an older partner app sent none, or the kurir asked to delete them (ADR-0018).
final idPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, (String, IdPhoto)>(
      (ref, key) => ref.watch(driverRepoProvider).idPhoto(key.$1, key.$2),
    );

/// The KTP and the selfie of a kurir.
class IdPhotos extends ConsumerWidget {
  const IdPhotos({super.key, required this.driverId});
  final String driverId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: AdminSpace.x4,
    runSpacing: AdminSpace.x4,
    children: [
      for (final photo in IdPhoto.values)
        PrivatePhoto(
          label: photo.label,
          photo: ref.watch(idPhotoProvider((driverId, photo))),
          onRetry: () => ref.invalidate(idPhotoProvider((driverId, photo))),
        ),
    ],
  );
}
