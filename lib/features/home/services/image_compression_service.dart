import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class CompressedPhotoPair {
  const CompressedPhotoPair({
    required this.fullBytes,
    required this.thumbBytes,
  });

  final Uint8List fullBytes;
  final Uint8List thumbBytes;
}

/// Compresses each listing image to ~200 KB (max 1080px) plus a small thumbnail
/// (max 360px) to stay comfortably within Supabase's free Storage plan.
class ImageCompressionService {
  static const int _targetMaxBytes = 220 * 1024;

  Future<CompressedPhotoPair> compressForUpload(String filePath) async {
    Uint8List? full;
    for (final quality in const [75, 62, 50, 38]) {
      final result = await FlutterImageCompress.compressWithFile(
        filePath,
        minWidth: 1080,
        minHeight: 1080,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (result != null) {
        full = result;
        if (result.lengthInBytes <= _targetMaxBytes) break;
      }
    }

    final thumb = await FlutterImageCompress.compressWithFile(
      filePath,
      minWidth: 360,
      minHeight: 360,
      quality: 65,
      format: CompressFormat.jpeg,
    );

    if (full == null || thumb == null) {
      throw Exception('Could not compress one of the selected photos.');
    }

    return CompressedPhotoPair(
      fullBytes: full,
      thumbBytes: thumb,
    );
  }
}
