import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ImageKitUploadResult {
  const ImageKitUploadResult({
    required this.fileId,
    required this.url,
    required this.thumbUrl,
    required this.filePath,
    required this.width,
    required this.height,
    required this.size,
  });

  final String fileId;
  final String url;
  final String thumbUrl;
  final String filePath;
  final int? width;
  final int? height;
  final int? size;
}

/// Centralized ImageKit media service backed by the `imagekit-auth` Supabase Edge Function.
///
/// Security:
/// - Never holds an ImageKit private key or Supabase service_role key.
/// - Every upload uses a short-lived server-signed token scoped to
///   `/listing-images/<user_id>/<listing_id>`.
/// - Every delete verifies listing ownership server-side inside the Edge Function.
class ImageKitService {
  ImageKitService({
    SupabaseClient? client,
    http.Client? httpClient,
  })  : _client = client ?? Supabase.instance.client,
        _http = httpClient ?? http.Client();

  final SupabaseClient _client;
  final http.Client _http;

  static const String _functionName = 'imagekit-auth';
  static const String _uploadEndpoint =
      'https://upload.imagekit.io/api/v1/files/upload';

  static String thumbnailUrl(String url) => _withTransform(url, 'tr=w-360,q-65,f-webp');
  static String detailUrl(String url) => _withTransform(url, 'tr=w-1280,q-80,f-webp');

  static String _withTransform(String rawUrl, String transform) {
    if (rawUrl.isEmpty || !rawUrl.contains('ik.imagekit.io')) return rawUrl;
    final clean = rawUrl.split('?').first;
    return '$clean?$transform';
  }

  Future<Map<String, dynamic>> _getUploadAuth(String listingId) async {
    final res = await _client.functions.invoke(
      _functionName,
      body: {
        'action': 'auth',
        'listingId': listingId,
      },
    );
    if (res.status != 200 || res.data is! Map<String, dynamic>) {
      throw Exception('Could not authorize image upload.');
    }
    return res.data as Map<String, dynamic>;
  }

  Future<ImageKitUploadResult> uploadListingImage({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final auth = await _getUploadAuth(listingId);

    final request = http.MultipartRequest('POST', Uri.parse(_uploadEndpoint))
      ..fields['publicKey'] = auth['publicKey'] as String
      ..fields['signature'] = auth['signature'] as String
      ..fields['expire'] = auth['expire'].toString()
      ..fields['token'] = auth['token'] as String
      ..fields['fileName'] = fileName
      ..fields['folder'] = auth['folder'] as String
      ..fields['useUniqueFileName'] = 'true'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName,
        ),
      );

    final streamed = await _http.send(request).timeout(
      const Duration(seconds: 45),
    );
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Image upload failed (${response.statusCode}).');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final baseUrl = (payload['url'] as String?) ?? '';
    final fileId = (payload['fileId'] as String?) ?? '';
    final filePath = (payload['filePath'] as String?) ?? '';
    if (baseUrl.isEmpty || fileId.isEmpty) {
      throw Exception('ImageKit returned an incomplete upload response.');
    }

    return ImageKitUploadResult(
      fileId: fileId,
      url: detailUrl(baseUrl),
      thumbUrl: thumbnailUrl(baseUrl),
      filePath: filePath,
      width: (payload['width'] as num?)?.toInt(),
      height: (payload['height'] as num?)?.toInt(),
      size: (payload['size'] as num?)?.toInt(),
    );
  }

  Future<void> deleteFiles({
    required List<String> fileIds,
    String? listingId,
  }) async {
    final valid = fileIds.where((id) => id.trim().isNotEmpty).toList();
    if (valid.isEmpty) return;
    await _client.functions.invoke(
      _functionName,
      body: {
        'action': 'delete',
        'fileIds': valid,
        if (listingId != null && listingId.isNotEmpty) 'listingId': listingId,
      },
    );
  }
}
