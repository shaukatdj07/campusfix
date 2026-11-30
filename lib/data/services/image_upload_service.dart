import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class ImageUploadException implements Exception {
  const ImageUploadException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UploadedImages {
  const UploadedImages({required this.urls, required this.refs});

  const UploadedImages.none()
      : urls = const [],
        refs = const [];

  final List<String> urls;
  final List<Reference> refs;
}

/// Uploads local image files to Firebase Storage.
class ImageUploadService {
  ImageUploadService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance {
    // Fail an offline upload in seconds instead of retrying for minutes.
    _storage.setMaxUploadRetryTime(const Duration(seconds: 20));
  }

  final FirebaseStorage _storage;

  /// Uploads [paths] as `$folder/1.jpg`, `$folder/2.png` and so on. If any
  /// upload fails, the ones already uploaded are removed.
  Future<UploadedImages> upload({
    required String folder,
    required List<String> paths,
  }) async {
    final urls = <String>[];
    final refs = <Reference>[];
    var index = 0;
    try {
      for (; index < paths.length; index++) {
        final file = File(paths[index]);
        if (!await file.exists()) {
          throw ImageUploadException(
              'Photo ${index + 1} could not be found. Remove it and add it again.');
        }
        final ext = _extension(paths[index]);
        final ref = _storage.ref('$folder/${index + 1}.$ext');
        await ref.putFile(
          file,
          SettableMetadata(contentType: _contentType(ext)),
        );
        refs.add(ref);
        urls.add(await ref.getDownloadURL());
      }
      return UploadedImages(urls: urls, refs: refs);
    } on FirebaseException catch (e) {
      await deleteAll(refs);
      final network = e.code == 'retry-limit-exceeded' ||
          e.code == 'network-error' ||
          e.code == 'unknown';
      throw ImageUploadException(network
          ? 'Photo ${index + 1} could not be uploaded. No internet connection. Check your network and try again.'
          : 'Photo ${index + 1} could not be uploaded. Please try again.');
    } on ImageUploadException {
      await deleteAll(refs);
      rethrow;
    }
  }

  /// Removes uploaded photos by their download links. Best effort: a missing
  /// file or a project without Storage is ignored.
  Future<void> deleteByUrls(List<String> urls) async {
    for (final url in urls) {
      try {
        await _storage.refFromURL(url).delete();
      } catch (_) {}
    }
  }

  /// Best effort cleanup.
  Future<void> deleteAll(List<Reference> refs) async {
    for (final ref in refs) {
      try {
        await ref.delete();
      } catch (_) {}
    }
  }

  String _extension(String path) {
    final dot = path.lastIndexOf('.');
    final ext = dot == -1 ? '' : path.substring(dot + 1).toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp', 'heic'}.contains(ext)
        ? ext
        : 'jpg';
  }

  String _contentType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }
}
