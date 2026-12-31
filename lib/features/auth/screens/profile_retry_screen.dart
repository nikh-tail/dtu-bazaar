import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../providers/auth_provider.dart';

/// Shown when a signed-in user's profile cannot be fetched (e.g. offline),
/// preventing the app from wrongly assuming Quick details are incomplete.
class ProfileRetryScreen extends StatelessWidget {
  const ProfileRetryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.wifi_off_rounded,
                      size: 30,
                      color: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    "Couldn't load your profile",
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Check your internet connection and try again.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (auth.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    ErrorBanner(
                      message: auth.errorMessage!,
                      onDismiss: auth.clearError,
                    ),
                  ],
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Retry',
                    isLoading: auth.isRetryingProfile,
                    onPressed: auth.isLoading ? null : auth.retryLoadProfile,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: auth.isLoading ? null : auth.signOut,
                    child: const Text('Log out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
