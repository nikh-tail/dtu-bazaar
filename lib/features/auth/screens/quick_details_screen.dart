import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/brand_wordmark.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/hostels.dart';
import '../providers/auth_provider.dart';

class QuickDetailsScreen extends StatefulWidget {
  const QuickDetailsScreen({super.key});

  @override
  State<QuickDetailsScreen> createState() => _QuickDetailsScreenState();
}

class _QuickDetailsScreenState extends State<QuickDetailsScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  bool _prefilled = false;

  String? _gender; // 'male' or 'female'
  String? _residenceType; // 'day_scholar' or 'hosteller'
  String? _hostel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilled) {
      final profile = context.read<AuthProvider>().profile;
      final suggested = profile?.suggestedFirstName ?? '';
      if (suggested.isNotEmpty) {
        _firstNameController.text = suggested;
      }
      _prefilled = true;
    }
  }

  @override
  void dispose() {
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

  void _selectGender(String value) {
    if (_gender == value) return;
    setState(() {
      _gender = value;
      // Changing gender clears the selected hostel so lists can never mismatch.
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
    await context.read<AuthProvider>().saveQuickDetails(
          firstName: _firstNameController.text,
          gender: _gender!,
          residenceType: _residenceType!,
          hostel: _residenceType == 'hosteller' ? _hostel : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 280);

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
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Stack(
                  children: [
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 220,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.brandGradient,
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          14,
                          24,
                          24 + MediaQuery.viewInsetsOf(context).bottom,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const BrandWordmark(compact: true),
                                SizedBox(
                                  width: 68,
                                  height: 68,
                                  child: Image.asset(
                                    'assets/images/campus_hero.png',
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.emeraldSoft,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: const Icon(
                                        Icons.school_rounded,
                                        color: AppColors.emerald,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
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
                            Text(
                              'First name',
                              style: textTheme.labelLarge?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _firstNameController,
                              enabled: !auth.isSavingProfile,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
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
                                counterText: '',
                                filled: true,
                                fillColor: AppColors.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 15,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide:
                                      const BorderSide(color: AppColors.border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide:
                                      const BorderSide(color: AppColors.border),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: AppColors.emerald,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            // 2. Gender
                            _AnimatedSection(
                              visible: _showGender,
                              duration: duration,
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
                                          child: _SelectableOptionCard(
                                            label: 'Male',
                                            selected: _gender == 'male',
                                            enabled: !auth.isSavingProfile,
                                            onTap: () => _selectGender('male'),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _SelectableOptionCard(
                                            label: 'Female',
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
                              duration: duration,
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
                                          child: _SelectableOptionCard(
                                            label: 'Day scholar',
                                            selected:
                                                _residenceType == 'day_scholar',
                                            enabled: !auth.isSavingProfile,
                                            onTap: () =>
                                                _selectResidence('day_scholar'),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _SelectableOptionCard(
                                            label: 'Hosteller',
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
                              duration: duration,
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
                                    InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: auth.isSavingProfile
                                          ? null
                                          : _openHostelPicker,
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 15,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _hostel != null
                                              ? AppColors.emeraldSoft
                                              : AppColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: _hostel != null
                                                ? AppColors.emerald
                                                : AppColors.border,
                                            width: _hostel != null ? 1.5 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _hostel ?? 'Select your hostel',
                                                style: textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: _hostel != null
                                                      ? AppColors.textPrimary
                                                      : AppColors.textSecondary,
                                                  fontWeight: _hostel != null
                                                      ? FontWeight.w600
                                                      : FontWeight.w400,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              _hostel != null
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                      .keyboard_arrow_down_rounded,
                                              color: _hostel != null
                                                  ? AppColors.emerald
                                                  : AppColors.textSecondary,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            PrimaryButton(
                              label: 'Continue',
                              isLoading: auth.isSavingProfile,
                              onPressed: (_isFormValid && !auth.isSavingProfile)
                                  ? _submit
                                  : null,
                            ),
                          ],
                        ),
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

class _SelectableOptionCard extends StatelessWidget {
  const _SelectableOptionCard({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.emeraldSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.emerald : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppColors.emerald,
              ),
          ],
        ),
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
          child: SizeTransition(
            sizeFactor: animation,
            axisAlignment: -1.0,
            child: widget,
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
                          borderSide:
                              const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppColors.border),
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
