import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/home_placeholder_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/otp_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'features/onboarding/screens/onboarding_screen.dart';
import 'features/onboarding/services/onboarding_service.dart';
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
  final OnboardingService _onboardingService = OnboardingService();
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
        Provider<OnboardingService>.value(value: _onboardingService),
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

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _minSplashElapsed = false;
  bool? _hasSeenOnboarding;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    // Short ~900ms window so the splash fade/scale completes cleanly while session restores.
    _splashTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _minSplashElapsed = true);
    });
    _loadOnboardingFlag();
  }

  Future<void> _loadOnboardingFlag() async {
    final seen = await context.read<OnboardingService>().hasSeenOnboarding();
    if (!mounted) return;
    setState(() => _hasSeenOnboarding = seen);
  }

  Future<void> _completeOnboarding() async {
    await context.read<OnboardingService>().markOnboardingSeen();
    if (!mounted) return;
    setState(() => _hasSeenOnboarding = true);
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

    if (status == AuthStatus.initializing ||
        !_minSplashElapsed ||
        _hasSeenOnboarding == null) {
      return const SplashScreen();
    }

    if (status == AuthStatus.authenticated) {
      return const HomePlaceholderScreen();
    }

    if (hasPendingOtp) {
      return const OtpScreen();
    }

    if (_hasSeenOnboarding == false) {
      return OnboardingScreen(onComplete: _completeOnboarding);
    }

    return const LoginScreen();
  }
}
