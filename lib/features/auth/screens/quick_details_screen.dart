import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/brand_wordmark.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/tactile_option_card.dart';
import '../../../shared/widgets/tactile_primary_button.dart';
import '../data/hostels.dart';
import '../providers/auth_provider.dart';

class QuickDetailsScreen extends StatefulWidget {
  const QuickDetailsScreen({
    super.key,
    this.isEditing = false,
  });

  final bool isEditing;

  @override
  State<QuickDetailsScreen> createState() => _QuickDetailsScreenState();
}

class _QuickDetailsScreenState extends State<QuickDetailsScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  bool _prefilled = false;
  bool _nameFocused = false;

  String? _gender; // 'male' or 'female'
  String? _residenceType; // 'day_scholar' or 'hosteller'
  String? _hostel;

  @override
  void initState() {
    super.initState();
    _nameFocusNode.addListener(_onNameFocusChanged);
  }

  void _onNameFocusChanged() {
    if (_nameFocused != _nameFocusNode.hasFocus) {
      setState(() => _nameFocused = _nameFocusNode.hasFocus);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilled) {
      final profile = context.read<AuthProvider>().profile;
      final suggested = (profile?.firstName ?? '').trim().isNotEmpty
          ? profile!.firstName!.trim()
          : (profile?.suggestedFirstName ?? '');
      if (suggested.isNotEmpty) {
        _firstNameController.text = suggested;
      }
      if (widget.isEditing && profile != null) {
        _gender = profile.gender;
        _residenceType = profile.residenceType;
        _hostel = profile.hostel;
      }
      _prefilled = true;
    }
  }

  @override
  void dispose() {
    _nameFocusNode.removeListener(_onNameFocusChanged);
    _nameFocusNode.dispose();
    _firstNameController.dispose();
    super.dispose();
  }

  bool get _isNameValid {
    final len = _firstNameController.text.trim().length;
    return len >= 2 && len <= 30;
  }

  bool get _showGender => _isNameValid;
  bool get _showResidence => _showGender && _gender != null;
  bool get _showHostel => _showResidence && _residenceType == 'hosteller';

  bool get _isFormValid {
    if (!_isNameValid || _gender == null || _residenceType == null) {
      return false;
    }
    if (_residenceType == 'hosteller') {
      return DtuHostels.isValidForGender(gender: _gender, hostel: _hostel);
    }
    return true;
  }

  String? get _missingHint {
    if (!_isNameValid) return 'Enter your first name (at least 2 letters)';
    if (_gender == null) return 'Select your gender to continue';
    if (_residenceType == null) return 'Choose where you stay to continue';
    if (_residenceType == 'hosteller' && _hostel == null) {
      return 'Select your hostel to continue';
    }
    return null;
  }

  void _selectGender(String value) {
    if (_gender == value) return;
    setState(() {
      _gender = value;
      _hostel = null;
    });
  }

  void _selectResidence(String value) {
    if (_residenceType == value) return;
    setState(() {
      _residenceType = value;
      if (value == 'day_scholar') {
        _hostel = null;
      }
    });
  }

  Future<void> _openHostelPicker() async {
    FocusScope.of(context).unfocus();
    final options = DtuHostels.forGender(_gender);
    if (options.isEmpty) return;

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _HostelSearchSheet(
        hostels: options,
        selectedHostel: _hostel,
      ),
    );

    if (selected != null && mounted) {
      setState(() => _hostel = selected);
    }
  }

  Future<void> _submit() async {
    if (!_isFormValid) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<AuthProvider>().saveQuickDetails(
          firstName: _firstNameController.text,
          gender: _gender!,
          residenceType: _residenceType!,
          hostel: _residenceType == 'hosteller' ? _hostel : null,
        );
    if (ok && widget.isEditing && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final sectionDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 300);
    final hint = _missingHint;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Emerald-to-neon header with wordmark & larger campus illustration
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: AppColors.brandGradient,
                          ),
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(24, 14, 24, 48),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const Align(
                                    alignment: Alignment.centerLeft,
                                    child: BrandWordmark(compact: true),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: 118,
                                    height: 118,
                                    child: Image.asset(
                                      'assets/images/campus_hero.png',
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Container(
                                        decoration: BoxDecoration(
                                          color: AppColors.emeraldSoft,
                                          borderRadius:
                                              BorderRadius.circular(24),
                                        ),
                                        child: const Icon(
                                          Icons.school_rounded,
                                          color: AppColors.emerald,
                                          size: 52,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // White rounded sheet overlapping the header bottom
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: -1,
                          child: Container(
                            height: 28,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(28),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.shadowSoft,
                                  blurRadius: 18,
                                  offset: Offset(0, -6),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Form content sitting cleanly on the white sheet
                    Container(
                      color: AppColors.surface,
                      padding: EdgeInsets.fromLTRB(
                        24,
                        2,
                        24,
                        28 + MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tell us about you',
                            style: textTheme.headlineSmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'This helps you plan campus meetups.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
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
                          // 1. First name
                          _SlideFadeIn(
                            delayMs: 0,
                            reduceMotion: reduceMotion,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'First name',
                                  style: textTheme.labelLarge?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                AnimatedContainer(
                                  duration: sectionDuration,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: _nameFocused
                                        ? const [
                                            BoxShadow(
                                              color: AppColors.emeraldGlow,
                                              blurRadius: 12,
                                              spreadRadius: 1,
                                            ),
                                          ]
                                        : const [
                                            BoxShadow(
                                              color: AppColors.shadowSoft,
                                              blurRadius: 10,
                                              offset: Offset(0, 4),
                                            ),
                                            BoxShadow(
                                              color: AppColors.shadowStrong,
                                              blurRadius: 3,
                                              offset: Offset(0, 1),
                                            ),
                                          ],
                                  ),
                                  child: TextField(
                                    controller: _firstNameController,
                                    focusNode: _nameFocusNode,
                                    enabled: !auth.isSavingProfile,
                                    maxLength: 30,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.done,
                                    onChanged: (_) => setState(() {}),
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Enter your first name',
                                      hintStyle: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.person_outline_rounded,
                                        color: _nameFocused
                                            ? AppColors.emerald
                                            : AppColors.textSecondary,
                                      ),
                                      counterText: '',
                                      filled: true,
                                      fillColor: AppColors.surface,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 15,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: AppColors.borderRaised,
                                          width: 1.5,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: AppColors.borderRaised,
                                          width: 1.5,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: AppColors.emerald,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // 2. Gender
                          _AnimatedSection(
                            visible: _showGender,
                            duration: sectionDuration,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Gender',
                                    style: textTheme.labelLarge?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TactileOptionCard(
                                          label: 'Male',
                                          icon: Icons.male_rounded,
                                          selected: _gender == 'male',
                                          enabled: !auth.isSavingProfile,
                                          onTap: () => _selectGender('male'),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: TactileOptionCard(
                                          label: 'Female',
                                          icon: Icons.female_rounded,
                                          selected: _gender == 'female',
                                          enabled: !auth.isSavingProfile,
                                          onTap: () => _selectGender('female'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // 3. Where do you stay?
                          _AnimatedSection(
                            visible: _showResidence,
                            duration: sectionDuration,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Where do you stay?',
                                    style: textTheme.labelLarge?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TactileOptionCard(
                                          label: 'Day scholar',
                                          icon: Icons.commute_rounded,
                                          selected:
                                              _residenceType == 'day_scholar',
                                          enabled: !auth.isSavingProfile,
                                          onTap: () =>
                                              _selectResidence('day_scholar'),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: TactileOptionCard(
                                          label: 'Hosteller',
                                          icon: Icons.bed_rounded,
                                          selected:
                                              _residenceType == 'hosteller',
                                          enabled: !auth.isSavingProfile,
                                          onTap: () =>
                                              _selectResidence('hosteller'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // 4. Hostel (only for hostellers)
                          _AnimatedSection(
                            visible: _showHostel,
                            duration: sectionDuration,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hostel',
                                    style: textTheme.labelLarge?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TactileOptionCard(
                                    label: _hostel ?? 'Select your hostel',
                                    icon: Icons.apartment_rounded,
                                    selected: _hostel != null,
                                    enabled: !auth.isSavingProfile,
                                    trailing: const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: AppColors.textSecondary,
                                      size: 20,
                                    ),
                                    onTap: _openHostelPicker,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          TactilePrimaryButton(
                            label: 'Continue',
                            isLoading: auth.isSavingProfile,
                            onPressed: (_isFormValid && !auth.isSavingProfile)
                                ? _submit
                                : null,
                          ),
                          if (hint != null && !auth.isSavingProfile) ...[
                            const SizedBox(height: 10),
                            Center(
                              child: Text(
                                hint,
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SlideFadeIn extends StatefulWidget {
  const _SlideFadeIn({
    required this.delayMs,
    required this.reduceMotion,
    required this.child,
  });

  final int delayMs;
  final bool reduceMotion;
  final Widget child;

  @override
  State<_SlideFadeIn> createState() => _SlideFadeInState();
}

class _SlideFadeInState extends State<_SlideFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    if (widget.reduceMotion) {
      _controller.value = 1.0;
    } else if (widget.delayMs == 0) {
      _controller.forward();
    } else {
      Future<void>.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduceMotion) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

class _AnimatedSection extends StatelessWidget {
  const _AnimatedSection({
    required this.visible,
    required this.duration,
    required this.child,
  });

  final bool visible;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (widget, animation) {
        if (duration == Duration.zero) return widget;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.14),
              end: Offset.zero,
            ).animate(animation),
            child: SizeTransition(
              sizeFactor: animation,
              axisAlignment: -1.0,
              child: widget,
            ),
          ),
        );
      },
      child: visible
          ? KeyedSubtree(key: const ValueKey(true), child: child)
          : const SizedBox.shrink(key: ValueKey(false)),
    );
  }
}

class _HostelSearchSheet extends StatefulWidget {
  const _HostelSearchSheet({
    required this.hostels,
    required this.selectedHostel,
  });

  final List<String> hostels;
  final String? selectedHostel;

  @override
  State<_HostelSearchSheet> createState() => _HostelSearchSheetState();
}

class _HostelSearchSheetState extends State<_HostelSearchSheet> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.hostels
        : widget.hostels
            .where((name) => name.toLowerCase().contains(query))
            .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select hostel',
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search hostel...',
                        hintStyle: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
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
                  ],
                ),
              ),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No matching hostel found.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final name = filtered[index];
                          final isSelected = name == widget.selectedHostel;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => Navigator.of(context).pop(name),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.emeraldSoft
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.emerald
                                      : AppColors.border,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: AppColors.emerald,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
