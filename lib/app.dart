import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/home_placeholder_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/otp_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'features/update/services/app_update_service.dart';
import 'features/update/widgets/update_bottom_sheet.dart';

class DtuBazaarApp extends StatefulWidget {
  const DtuBazaarApp({super.key});

  @override
  State<DtuBazaarApp> createState() => _DtuBazaarAppState();
}

class _DtuBazaarAppState extends State<DtuBazaarApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AppUpdateService _updateService = AppUpdateService();
  bool _hasCheckedForUpdate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdateOnce());
  }

  Future<void> _checkForUpdateOnce() async {
    if (_hasCheckedForUpdate) return;
    _hasCheckedForUpdate = true;

    final result = await _updateService.checkForUpdate();
    final release = result.availableRelease;
    final ctx = _navigatorKey.currentContext;
    if (release == null || ctx == null || !ctx.mounted) return;

    await UpdateBottomSheet.show(
      ctx,
      release: release,
      currentVersion: result.currentVersion,
      updateService: _updateService,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppUpdateService>.value(value: _updateService),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(authService: AuthService()),
        ),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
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
