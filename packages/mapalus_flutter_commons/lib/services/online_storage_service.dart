import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:mapalus_flutter_commons/services/logging_service.dart';

class OnlineStorageService {
  final ScopedLogger _log;

  OnlineStorageService({required ScopedLogger logger}) : _log = logger;

  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String?> uploadImage(
    File image,
    String folderName,
    String fileName,
  ) async {
    final path = '$folderName/$fileName.jpg';
    final ref = _storage.ref().child(path);

    _log.info('uploadImage', 'path=$path');

    final result = await _log.timed('uploadImage $path', () async {
      await ref.putFile(image);
      return await ref.getDownloadURL();
    });

    return result;
  }

  Future<bool> deleteImage(String folderName, String fileName) async {
    final path = '$folderName/$fileName.jpg';
    final ref = _storage.ref().child(path);

    _log.info('deleteImage', path);

    // ref.delete() returns void, so we wrap it to get a bool sentinel.
    final result = await _log.timed<bool>('deleteImage $path', () async {
      await ref.delete();
      return true;
    });

    return result == true;
  }
}
