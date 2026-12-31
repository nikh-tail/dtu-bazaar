import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class CompressedPhoto {
  const CompressedPhoto({
    required this.bytes,
    required this.mimeType,
    required this.extension,
  });

  final Uint8List bytes;
  final String mimeType;
  final String extension;
}

/// Compresses each listing image to WebP (max 1280px, ~100–200 KB target).
/// Preserves aspect ratio and orientation, strips camera metadata (keepExif: false).
/// ImageKit generates thumbnails dynamically via CDN transforms (`?tr=w-360,q-65,f-webp`),
/// so only one optimized file is stored per photo.
class ImageCompressionService {
  static const int _targetMaxBytes = 200 * 1024;

  Future<CompressedPhoto> compressForUpload(String filePath) async {
    Uint8List? best;

    // Prefer WebP for smaller size & sharper quality on Android.
    for (final quality in const [78, 66, 54, 42]) {
      final result = await FlutterImageCompress.compressWithFile(
        filePath,
        minWidth: 1280,
        minHeight: 1280,
        quality: quality,
        format: CompressFormat.webp,
        keepExif: false,
      );
      if (result != null && result.isNotEmpty) {
        best = result;
        if (result.lengthInBytes <= _targetMaxBytes) {
          return CompressedPhoto(
            bytes: result,
            mimeType: 'image/webp',
            extension: 'webp',
          );
        }
      }
    }

    if (best != null) {
      return CompressedPhoto(
        bytes: best,
        mimeType: 'image/webp',
        extension: 'webp',
      );
    }

    // Fallback to JPEG if a device codec fails WebP encoding.
    final jpeg = await FlutterImageCompress.compressWithFile(
      filePath,
      minWidth: 1280,
      minHeight: 1280,
      quality: 72,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
    if (jpeg == null || jpeg.isEmpty) {
      throw Exception('Could not compress one of the selected photos.');
    }

    return CompressedPhoto(
      bytes: jpeg,
      mimeType: 'image/jpeg',
      extension: 'jpg',
    );
  }
}
