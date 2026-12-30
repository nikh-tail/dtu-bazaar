import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/home_placeholder_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/otp_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/services/auth_service.dart';

class DtuBazaarApp extends StatelessWidget {
  const DtuBazaarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(authService: AuthService()),
      child: MaterialApp(
        title: 'DTU Bazaar',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>(
      (provider) => provider.status,
    );
    final hasPendingOtp = context.select<AuthProvider, bool>(
      (provider) => provider.pendingOtpEmail != null,
    );

    return switch (status) {
      AuthStatus.initializing => const SplashScreen(),
      AuthStatus.unauthenticated =>
        hasPendingOtp ? const OtpScreen() : const LoginScreen(),
      AuthStatus.authenticated => const HomePlaceholderScreen(),
    };
  }
}
