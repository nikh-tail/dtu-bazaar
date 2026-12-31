import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/otp_screen.dart';
import 'features/auth/screens/profile_retry_screen.dart';
import 'features/auth/screens/quick_details_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/screens/welcome_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'features/chat/providers/chat_provider.dart';
import 'features/home/providers/home_provider.dart';
import 'features/home/screens/main_shell_screen.dart';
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
        ChangeNotifierProvider<HomeProvider>(
          create: (_) => HomeProvider(),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => ChatProvider(),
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

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _minSplashElapsed = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _minSplashElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthProvider, AuthStatus>(
      (provider) => provider.status,
    );
    final hasPendingOtp = context.select<AuthProvider, bool>(
      (provider) => provider.pendingOtpEmail != null,
    );
    final profileLoadFailed = context.select<AuthProvider, bool>(
      (provider) => provider.profileLoadFailed,
    );
    final isProfileComplete = context.select<AuthProvider, bool>(
      (provider) => provider.profile?.isComplete ?? false,
    );

    if (status == AuthStatus.initializing || !_minSplashElapsed) {
      return const SplashScreen();
    }

    if (status == AuthStatus.authenticated) {
      if (profileLoadFailed) {
        return const ProfileRetryScreen();
      }
      if (!isProfileComplete) {
        return const QuickDetailsScreen();
      }
      return const MainShellScreen();
    }

    if (hasPendingOtp) {
      return const OtpScreen();
    }

    return const WelcomeScreen();
  }
}
