import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/brand_wordmark.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../onboarding/screens/legal_placeholder_screen.dart';
import '../providers/auth_provider.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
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
      duration: const Duration(milliseconds: 850),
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
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.10, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _bodyFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.26, 0.72, curve: Curves.easeOut),
    );
    _bodySlide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.26, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    _actionsFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.42, 1.0, curve: Curves.easeOut),
    );
    _actionsSlide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.42, 1.0, curve: Curves.easeOutCubic),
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

  Future<void> _openEmailSheet() async {
    context.read<AuthProvider>().clearError();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _EmailSignInSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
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
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height:
                            (constraints.maxHeight * 0.56).clamp(280.0, 460.0),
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
                              const SizedBox(height: 10),
                              _RevealItem(
                                reduceMotion: reduceMotion,
                                fade: _bodyFade,
                                slide: _bodySlide,
                                child: Text(
                                  'Books, gadgets, cycles and hostel essentials for DTU students.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              _RevealItem(
                                reduceMotion: reduceMotion,
                                fade: _actionsFade,
                                slide: _actionsSlide,
                                child: Column(
                                  children: [
                                    if (auth.errorMessage != null) ...[
                                      ErrorBanner(
                                        message: auth.errorMessage!,
                                        onDismiss: auth.clearError,
                                      ),
                                      const SizedBox(height: 14),
                                    ],
                                    PrimaryButton(
                                      label: 'Continue with Google',
                                      isLoading: auth.isGoogleLoading,
                                      onPressed: auth.isLoading
                                          ? null
                                          : auth.signInWithGoogle,
                                      leading: const _GoogleBadge(),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 52,
                                      child: ElevatedButton(
                                        onPressed: auth.isLoading
                                            ? null
                                            : _openEmailSheet,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.border,
                                          foregroundColor: AppColors.textPrimary,
                                          disabledBackgroundColor:
                                              AppColors.border,
                                          disabledForegroundColor:
                                              AppColors.textSecondary,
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
                                          'Continue with email',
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
                                              decorationColor:
                                                  AppColors.emerald,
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
                                              decorationColor:
                                                  AppColors.emerald,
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

class _EmailSignInSheet extends StatefulWidget {
  const _EmailSignInSheet();

  @override
  State<_EmailSignInSheet> createState() => _EmailSignInSheetState();
}

class _EmailSignInSheetState extends State<_EmailSignInSheet> {
  final TextEditingController _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider auth) async {
    FocusScope.of(context).unfocus();
    final sent = await auth.sendEmailOtp(_emailController.text);
    if (sent && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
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
              const SizedBox(height: 18),
              Text(
                'Continue with email',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Use your DTU email (@dtu.ac.in) or Gmail (@gmail.com).',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 14),
                ErrorBanner(
                  message: auth.errorMessage!,
                  onDismiss: auth.clearError,
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                enabled: !auth.isLoading,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.email],
                onSubmitted: (_) => _submit(auth),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: 'Email address',
                  hintText: 'you@dtu.ac.in or you@gmail.com',
                  hintStyle: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  prefixIcon: const Icon(
                    Icons.mail_outline_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.emerald,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Send code',
                isLoading: auth.isSendingOtp,
                onPressed: auth.isLoading ? null : () => _submit(auth),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          height: 1,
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
