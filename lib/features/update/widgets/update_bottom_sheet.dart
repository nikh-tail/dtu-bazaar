import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../models/app_release.dart';
import '../services/app_update_service.dart';

class UpdateBottomSheet extends StatefulWidget {
  const UpdateBottomSheet({
    super.key,
    required this.release,
    required this.currentVersion,
    required this.updateService,
  });

  final AppRelease release;
  final String currentVersion;
  final AppUpdateService updateService;

  static Future<void> show(
    BuildContext context, {
    required AppRelease release,
    required String currentVersion,
    required AppUpdateService updateService,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => UpdateBottomSheet(
        release: release,
        currentVersion: currentVersion,
        updateService: updateService,
      ),
    );
  }

  @override
  State<UpdateBottomSheet> createState() => _UpdateBottomSheetState();
}

class _UpdateBottomSheetState extends State<UpdateBottomSheet> {
  bool _isDownloading = false;
  double _progress = 0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedPath;
  String? _errorMessage;

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _startDownloadAndInstall() async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
      _errorMessage = null;
      _progress = 0;
      _receivedBytes = 0;
      _totalBytes = widget.release.fileSizeBytes;
    });

    try {
      final path = await widget.updateService.downloadApk(
        widget.release,
        onProgress: (progress, received, total) {
          if (!mounted) return;
          setState(() {
            _progress = progress;
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _downloadedPath = path;
      });

      final installError = await widget.updateService.installApk(path);
      if (installError != null && mounted) {
        setState(() => _errorMessage = installError);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _errorMessage =
            'Download failed. Check your internet connection and try again.';
      });
    }
  }

  Future<void> _openDownloadedInstaller() async {
    final path = _downloadedPath;
    if (path == null) return;
    setState(() => _errorMessage = null);
    final installError = await widget.updateService.installApk(path);
    if (installError != null && mounted) {
      setState(() => _errorMessage = installError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (_progress * 100).round();
    final sizeLabel = widget.release.fileSizeBytes > 0
        ? ' • ${_formatMb(widget.release.fileSizeBytes)}'
        : '';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Update available',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Version ${widget.release.versionName}$sizeLabel',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              ErrorBanner(
                message: _errorMessage!,
                onDismiss: () => setState(() => _errorMessage = null),
              ),
            ],
            if (_isDownloading) ...[
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _totalBytes > 0 ? _progress : null,
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.emerald,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _totalBytes > 0
                        ? 'Downloading... $percent%'
                        : 'Downloading...',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _totalBytes > 0
                        ? '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)}'
                        : _formatMb(_receivedBytes),
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            if (_downloadedPath != null && !_isDownloading)
              PrimaryButton(
                label: 'Install update',
                onPressed: _openDownloadedInstaller,
                leading: const Icon(Icons.install_mobile_rounded, size: 18),
              )
            else
              PrimaryButton(
                label: _isDownloading ? 'Downloading...' : 'Update now',
                isLoading: _isDownloading,
                onPressed: _isDownloading ? null : _startDownloadAndInstall,
                leading: const Icon(Icons.download_rounded, size: 18),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed:
                    _isDownloading ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: const Text('Later'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
