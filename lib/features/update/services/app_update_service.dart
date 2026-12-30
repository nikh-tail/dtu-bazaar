import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../models/app_release.dart';

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.currentBuildNumber,
    this.availableRelease,
    this.errorMessage,
  });

  final String currentVersion;
  final int currentBuildNumber;
  final AppRelease? availableRelease;
  final String? errorMessage;

  bool get hasUpdate => availableRelease != null;
}

class AppUpdateService {
  static const String _latestReleaseUrl =
      'https://api.github.com/repos/nikh-tail/dtu-bazaar/releases/latest';

  Future<PackageInfo> getPackageInfo() => PackageInfo.fromPlatform();

  Future<UpdateCheckResult> checkForUpdate() async {
    final info = await getPackageInfo();
    final currentVersion = info.version;
    final currentBuild = int.tryParse(info.buildNumber) ?? 0;

    if (!Platform.isAndroid) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
      );
    }

    try {
      final response = await http.get(
        Uri.parse(_latestReleaseUrl),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'DTU-Bazaar-Android',
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 404) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuildNumber: currentBuild,
        );
      }

      if (response.statusCode != 200) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuildNumber: currentBuild,
          errorMessage: 'Could not check for updates (HTTP ${response.statusCode}).',
        );
      }

      final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      final release = AppRelease.fromGitHubJson(jsonMap);
      if (release == null ||
          !release.isNewerThan(
            currentVersion: currentVersion,
            currentBuildNumber: currentBuild,
          )) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuildNumber: currentBuild,
        );
      }

      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
        availableRelease: release,
      );
    } catch (_) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
        errorMessage: 'Could not reach update server. Check your internet connection.',
      );
    }
  }

  Future<String> downloadApk(
    AppRelease release, {
    required void Function(double progress, int receivedBytes, int totalBytes)
        onProgress,
  }) async {
    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(release.apkUrl));
      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode != 200) {
        throw Exception('Download failed (HTTP ${streamedResponse.statusCode}).');
      }

      final totalBytes =
          streamedResponse.contentLength ?? release.fileSizeBytes;
      final tempDir = await getTemporaryDirectory();
      final apkFile = File('${tempDir.path}/dtu-bazaar-update.apk');

      if (await apkFile.exists()) {
        await apkFile.delete();
      }

      sink = apkFile.openWrite();
      var receivedBytes = 0;

      await for (final chunk in streamedResponse.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress = totalBytes > 0
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : 0.0;
        onProgress(progress, receivedBytes, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sink = null;

      return apkFile.path;
    } catch (error) {
      await sink?.close();
      rethrow;
    } finally {
      client.close();
    }
  }

  Future<String?> installApk(String filePath) async {
    final result = await OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      return result.message.isNotEmpty
          ? result.message
          : 'Could not open installer. Allow "Install unknown apps" for DTU Bazaar and try again.';
    }
    return null;
  }
}
