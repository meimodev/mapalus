import 'dart:io';
import 'dart:typed_data';

import 'package:mapalus_flutter_commons/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shop and product images, stored as `<bucket>/<partnerId>/<name>.jpg`. The database lets a merchant
/// write only inside their own folder. Files in a private bucket have no URL: see [uploadPrivate].
class OnlineStorageService {
  OnlineStorageService(this._client, this._db);

  final SupabaseClient _client;
  final SupabaseService _db;

  /// Uploads or replaces the image and returns its public URL.
  Future<String> uploadImage(
    File image, {
    required String bucket,
    required String partnerId,
    required String name,
  }) {
    final files = _client.storage.from(bucket);
    final path = '$partnerId/$name.jpg';
    return _db.run('uploadImage $bucket/$path', () async {
      await files.upload(
        path,
        image,
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
      );
      // A new URL each time, or phones keep showing the cached old image.
      return '${files.getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
    }, timeout: const Duration(minutes: 1));
  }

  /// False if there was no such image, or it is not the user's to delete.
  Future<bool> deleteImage({
    required String bucket,
    required String partnerId,
    required String name,
  }) => _db.run('deleteImage $bucket/$partnerId/$name', () async {
    final removed = await _client.storage.from(bucket).remove([
      '$partnerId/$name.jpg',
    ]);
    return removed.isNotEmpty;
  });

  /// Uploads or replaces a photo that only [download] can open.
  Future<void> uploadPrivate(File image, String bucket, String path) => _db.run(
    'uploadPrivate $bucket/$path',
    () => _client.storage
        .from(bucket)
        .upload(
          path,
          image,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        ),
    timeout: const Duration(minutes: 1),
  );

  /// Null if there is no such file, or it is not the user's to open.
  Future<Uint8List?> download(String bucket, String path) =>
      _db.run('download $bucket/$path', () async {
        try {
          return await _client.storage.from(bucket).download(path);
        } on StorageException catch (e) {
          // A download answers 400, with the 404 only inside the message.
          if (e.message.contains('"not_found"')) return null;
          rethrow;
        }
      });

  /// Files that are not there are skipped.
  Future<void> remove(String bucket, List<String> paths) => _db.run(
    'remove $bucket/$paths',
    () => _client.storage.from(bucket).remove(paths),
  );
}
