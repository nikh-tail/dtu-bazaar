import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/brand_wordmark.dart';
import '../../../shared/widgets/primary_button.dart';
import 'legal_placeholder_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onComplete,
  });

  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  late final Animation<double> _headlineFade;
  late final Animation<Offset> _headlineSlide;
  late final Animation<double> _bodyFade;
  late final Animation<Offset> _bodySlide;
  late final Animation<double> _actionsFade;
  late final Animation<Offset> _actionsSlide;
  late final Animation<double> _floatOffset;

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _headlineFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.10, 0.55, curve: Curves.easeOut),
    );
    _headlineSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.10, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _bodyFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.28, 0.72, curve: Curves.easeOut),
    );
    _bodySlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.28, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    _actionsFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.46, 1.0, curve: Curves.easeOut),
    );
    _actionsSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.46, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _floatOffset = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _termsRecognizer = TapGestureRecognizer()..onTap = _openTerms;
    _privacyRecognizer = TapGestureRecognizer()..onTap = _openPrivacy;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entranceController.value = 1.0;
      _floatController.stop();
    } else {
      if (!_entranceController.isAnimating && _entranceController.value == 0) {
        _entranceController.forward();
      }
      if (!_floatController.isAnimating) {
        _floatController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _floatController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _openTerms() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LegalPlaceholderScreen(
          title: 'Terms of Service',
          summary:
              'DTU Bazaar connects Delhi Technological University students to buy and sell second-hand campus essentials responsibly.',
        ),
      ),
    );
  }

  void _openPrivacy() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LegalPlaceholderScreen(
          title: 'Privacy Policy',
          summary:
              'DTU Bazaar stores only the account details needed for authentication and your campus profile (name, email, and avatar).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final heroSize =
                (constraints.maxHeight * 0.34).clamp(180.0, 290.0);

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Stack(
                    children: [
                      // Top brand gradient fading into background
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: (constraints.maxHeight * 0.56).clamp(280.0, 460.0),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.brandGradient,
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                          child: Column(
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: BrandWordmark(compact: true),
                              ),
                              const Spacer(),
                              const SizedBox(height: 12),
                              _FloatingHero(
                                size: heroSize,
                                reduceMotion: reduceMotion,
                                animation: _floatOffset,
                              ),
                              const Spacer(),
                              const SizedBox(height: 16),
                              _RevealItem(
                                reduceMotion: reduceMotion,
                                fade: _headlineFade,
                                slide: _headlineSlide,
                                child: Text(
                                  'Buy and sell, right on campus.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _RevealItem(
                                reduceMotion: reduceMotion,
                                fade: _bodyFade,
                                slide: _bodySlide,
                                child: Text(
                                  "The second-hand marketplace for DTU students' books, gadgets, cycles and hostel essentials.",
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              _RevealItem(
                                reduceMotion: reduceMotion,
                                fade: _actionsFade,
                                slide: _actionsSlide,
                                child: Column(
                                  children: [
                                    PrimaryButton(
                                      label: 'Get Started',
                                      onPressed: widget.onComplete,
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 52,
                                      child: ElevatedButton(
                                        onPressed: widget.onComplete,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.border,
                                          foregroundColor: AppColors.textPrimary,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          textStyle:
                                              textTheme.labelLarge?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        child: const Text(
                                          'I already have an account',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    RichText(
                                      textAlign: TextAlign.center,
                                      text: TextSpan(
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.textSecondary,
                                          height: 1.45,
                                        ),
                                        children: [
                                          const TextSpan(
                                            text:
                                                'By continuing you agree to our ',
                                          ),
                                          TextSpan(
                                            text: 'Terms of Service',
                                            recognizer: _termsRecognizer,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: AppColors.emerald,
                                              fontWeight: FontWeight.w600,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor: AppColors.emerald,
                                            ),
                                          ),
                                          const TextSpan(text: ' and '),
                                          TextSpan(
                                            text: 'Privacy Policy',
                                            recognizer: _privacyRecognizer,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: AppColors.emerald,
                                              fontWeight: FontWeight.w600,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor: AppColors.emerald,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FloatingHero extends StatelessWidget {
  const _FloatingHero({
    required this.size,
    required this.reduceMotion,
    required this.animation,
  });

  final double size;
  final bool reduceMotion;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final image = SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/onboarding_hero.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: AppColors.border),
          ),
          child: const Center(
            child: Icon(
              Icons.shopping_basket_rounded,
              size: 72,
              color: AppColors.emerald,
            ),
          ),
        ),
      ),
    );

    if (reduceMotion) return image;

    return AnimatedBuilder(
      animation: animation,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, animation.value),
        child: child,
      ),
      child: image,
    );
  }
}

class _RevealItem extends StatelessWidget {
  const _RevealItem({
    required this.reduceMotion,
    required this.fade,
    required this.slide,
    required this.child,
  });

  final bool reduceMotion;
  final Animation<double> fade;
  final Animation<Offset> slide;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: child,
      ),
    );
  }
}
