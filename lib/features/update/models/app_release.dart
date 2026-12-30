class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.versionName,
    required this.buildNumber,
    required this.notes,
    required this.apkUrl,
    required this.fileSizeBytes,
  });

  final String tagName;
  final String versionName;
  final int? buildNumber;
  final String notes;
  final String apkUrl;
  final int fileSizeBytes;

  /// Parses a GitHub Release JSON payload (`/repos/{owner}/{repo}/releases/latest`).
  /// Returns null if the release has no `.apk` asset attached.
  static AppRelease? fromGitHubJson(Map<String, dynamic> json) {
    final tag = (json['tag_name'] as String?)?.trim() ?? '';
    if (tag.isEmpty) return null;

    final assets = (json['assets'] as List<dynamic>?) ?? const [];
    Map<String, dynamic>? apkAsset;
    for (final raw in assets) {
      if (raw is Map<String, dynamic>) {
        final name = ((raw['name'] as String?) ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkAsset = raw;
          break;
        }
      }
    }

    if (apkAsset == null) return null;
    final downloadUrl = (apkAsset['browser_download_url'] as String?) ?? '';
    if (downloadUrl.isEmpty) return null;

    final parsed = _parseTag(tag);
    final rawBody = ((json['body'] as String?) ?? '').trim();

    return AppRelease(
      tagName: tag,
      versionName: parsed.versionName,
      buildNumber: parsed.buildNumber,
      notes: rawBody.isNotEmpty
          ? rawBody
          : 'Bug fixes and improvements for DTU Bazaar.',
      apkUrl: downloadUrl,
      fileSizeBytes: (apkAsset['size'] as num?)?.toInt() ?? 0,
    );
  }

  /// Returns true if this release is newer than the installed app version/build.
  bool isNewerThan({
    required String currentVersion,
    required int currentBuildNumber,
  }) {
    if (buildNumber != null && currentBuildNumber > 0) {
      if (buildNumber! != currentBuildNumber) {
        return buildNumber! > currentBuildNumber;
      }
    }
    return _compareSemver(versionName, currentVersion) > 0;
  }

  static ({String versionName, int? buildNumber}) _parseTag(String tag) {
    final cleaned = tag.replaceFirst(RegExp(r'^[vV]'), '').trim();
    final parts = cleaned.split('+');
    final versionName = parts.first.trim();
    final buildNumber = parts.length > 1 ? int.tryParse(parts[1].trim()) : null;
    return (versionName: versionName, buildNumber: buildNumber);
  }

  static int _compareSemver(String a, String b) {
    final aParts = a
        .split('.')
        .map((segment) => int.tryParse(segment.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();
    final bParts = b
        .split('.')
        .map((segment) => int.tryParse(segment.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();

    final maxLen = aParts.length > bParts.length ? aParts.length : bParts.length;
    for (var i = 0; i < maxLen; i++) {
      final av = i < aParts.length ? aParts[i] : 0;
      final bv = i < bParts.length ? bParts[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }
}
