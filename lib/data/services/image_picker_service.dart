import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../../models/photo_source.dart';

class ImagePickException implements Exception {
  const ImagePickException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Wraps image_picker. Images are downscaled and compressed at pick time.
class ImagePickerService {
  ImagePickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  static const double _maxDimension = 1600;
  static const int _quality = 80;

  final ImagePicker _picker;

  /// Returns the local file paths of the chosen images. Empty if cancelled.
  Future<List<String>> pick(PhotoSource source, {required int remaining}) async {
    try {
      if (source == PhotoSource.camera) {
        final file = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: _maxDimension,
          maxHeight: _maxDimension,
          imageQuality: _quality,
        );
        return file == null ? const [] : [file.path];
      }

      if (remaining <= 1) {
        final file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: _maxDimension,
          maxHeight: _maxDimension,
          imageQuality: _quality,
        );
        return file == null ? const [] : [file.path];
      }

      final files = await _picker.pickMultiImage(
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _quality,
        limit: remaining,
      );
      return files.take(remaining).map((f) => f.path).toList();
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'camera_access_denied':
          throw const ImagePickException(
              'Camera access is off. Allow it in your device settings, or choose from the gallery.');
        case 'photo_access_denied':
          throw const ImagePickException(
              'Photo access is off. Allow it in your device settings, or use the camera.');
        case 'no_available_camera':
          throw const ImagePickException(
              'No camera is available on this device. Choose from the gallery.');
        default:
          throw const ImagePickException(
              'Could not open your photos. Please try again.');
      }
    }
  }
}
