import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/tactile_option_card.dart';
import '../../../shared/widgets/tactile_press_wrapper.dart';
import '../../../shared/widgets/tactile_primary_button.dart';
import '../../home/models/marketplace_models.dart';
import '../../home/providers/home_provider.dart';
import '../services/sell_draft_service.dart';
import 'sell_success_screen.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({
    super.key,
    this.editingItem,
  });

  final ListingItem? editingItem;

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  static const int _totalSteps = 6;
  static const int _reviewStep = 6;

  final ImagePicker _picker = ImagePicker();
  final SellDraftService _draftService = SellDraftService();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _customSpotController = TextEditingController();

  int _step = 0; // 0..5 = steps 1..6, 6 = review
  bool _movingForward = true;
  bool _editingFromReview = false;
  bool _isPosting = false;

  String? _categoryId;
  final List<String> _photoPaths = [];
  String? _condition;
  bool _isFree = false;
  bool _isNegotiable = false;
  String? _meetupSpot;
  String? _permissionError;
  String? _postError;

  bool get _isEditing => widget.editingItem != null;

  static const List<({String label, String subtitle, IconData icon})>
      _conditions = [
    (
      label: 'New',
      subtitle: 'Unused, sealed or with original tags',
      icon: Icons.auto_awesome_rounded,
    ),
    (
      label: 'Like new',
      subtitle: 'Barely used, no visible marks or defects',
      icon: Icons.verified_rounded,
    ),
    (
      label: 'Good',
      subtitle: 'Lightly used with minor wear, works great',
      icon: Icons.thumb_up_alt_rounded,
    ),
    (
      label: 'Fair',
      subtitle: 'Visible wear but fully usable for campus',
      icon: Icons.build_circle_outlined,
    ),
  ];

  static const List<({String label, IconData icon})> _meetupSpots = [
    (label: 'Main Gate', icon: Icons.location_city_rounded),
    (label: 'Library', icon: Icons.local_library_rounded),
    (label: 'Canteen', icon: Icons.local_cafe_rounded),
    (label: 'Sports Complex', icon: Icons.sports_basketball_rounded),
    (label: 'Other', icon: Icons.edit_location_alt_outlined),
  ];

  @override
  void initState() {
    super.initState();
    final editing = widget.editingItem;
    if (editing != null) {
      _categoryId = editing.categoryId;
      _titleController.text = editing.title;
      _descriptionController.text = editing.description;
      _condition = editing.condition;
      _isFree = editing.isFree;
      _isNegotiable = editing.isNegotiable;
      if (!editing.isFree && editing.priceInr > 0) {
        _priceController.text = editing.priceInr.toString();
      }
      final knownSpots = _meetupSpots
          .where((s) => s.label != 'Other')
          .map((s) => s.label)
          .toSet();
      if (knownSpots.contains(editing.meetupSpot)) {
        _meetupSpot = editing.meetupSpot;
      } else {
        _meetupSpot = 'Other';
        _customSpotController.text = editing.meetupSpot;
      }
      _step = _reviewStep;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkForSavedDraft());
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _customSpotController.dispose();
    super.dispose();
  }

  String _titleHintForCategory(String? catId) {
    return switch (catId) {
      'books' => 'e.g. CLRS Algorithms (3rd Edition)',
      'electronics' => 'e.g. Casio FX-991EX Calculator',
      'cycles' => 'e.g. Hero Sprint Campus Cycle (26T)',
      'hostel' => 'e.g. Warm LED Study Desk Lamp',
      'lab' => 'e.g. Engineering Drawing Mini Drafter',
      'fashion' => 'e.g. DTU Olive Green Hoodie (L)',
      _ => 'e.g. Item name, brand, or edition',
    };
  }

  bool get _hasUnsavedInput =>
      _categoryId != null ||
      _photoPaths.isNotEmpty ||
      _titleController.text.trim().isNotEmpty ||
      _descriptionController.text.trim().isNotEmpty ||
      _condition != null ||
      _priceController.text.trim().isNotEmpty ||
      _isFree ||
      _meetupSpot != null ||
      _customSpotController.text.trim().isNotEmpty;

  SellDraft _currentDraft() => SellDraft(
        categoryId: _categoryId,
        photoPaths: List<String>.from(_photoPaths),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        condition: _condition,
        isFree: _isFree,
        isNegotiable: _isNegotiable,
        priceText: _priceController.text.trim(),
        meetupSpot: _meetupSpot,
        customSpot: _customSpotController.text.trim(),
        stepIndex: _step.clamp(0, _totalSteps - 1),
      );

  Future<void> _checkForSavedDraft() async {
    final draft = await _draftService.loadDraft();
    if (draft == null || !mounted) return;

    final resume = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Resume saved draft?'),
        content: const Text(
          'You have an unfinished listing saved on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Start fresh'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.emerald),
            child: const Text('Resume'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (resume == true) {
      final validPhotos =
          draft.photoPaths.where((path) => File(path).existsSync()).toList();
      setState(() {
        _categoryId = draft.categoryId;
        _photoPaths
          ..clear()
          ..addAll(validPhotos);
        _titleController.text = draft.title;
        _descriptionController.text = draft.description;
        _condition = draft.condition;
        _isFree = draft.isFree;
        _isNegotiable = draft.isNegotiable;
        _priceController.text = draft.priceText;
        _meetupSpot = draft.meetupSpot;
        _customSpotController.text = draft.customSpot;
        _step = draft.stepIndex;
      });
    } else if (resume == false) {
      await _draftService.clearDraft();
    }
  }

  Future<bool> _handleCloseRequest() async {
    if (_isEditing) return true;
    if (!_hasUnsavedInput) return true;

    final choice = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        final tt = Theme.of(dialogCtx).textTheme;
        return Dialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: AppColors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Save your progress?',
                    style: tt.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "You've started creating a listing. Would you like to save it as a draft and finish later?",
                    style: tt.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.save_outlined,
                            color: AppColors.emerald,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your progress is safe',
                                style: tt.labelLarge?.copyWith(
                                  color: AppColors.deepEmerald,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Your entered details and selected images will be saved on this device.',
                                style: tt.bodySmall?.copyWith(
                                  color: AppColors.deepEmerald,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop('save'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Save draft'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop('cancel'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.emerald,
                        side: const BorderSide(
                          color: AppColors.emerald,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Keep editing'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(dialogCtx).pop('discard'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        textStyle: tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Discard listing'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (choice == 'save') {
      await _draftService.saveDraft(_currentDraft());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Draft saved on this device.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return true;
    }
    if (choice == 'discard') {
      await _draftService.clearDraft();
      return true;
    }
    return false;
  }

  bool _isStepValid(int stepIndex) {
    return switch (stepIndex) {
      0 => _categoryId != null,
      1 => _isEditing || (_photoPaths.isNotEmpty && _photoPaths.length <= 5),
      2 => _titleController.text.trim().length >= 5 &&
          _titleController.text.trim().length <= 60 &&
          _descriptionController.text.trim().length >= 10 &&
          _descriptionController.text.trim().length <= 500,
      3 => _condition != null,
      4 => _isFree ||
          (() {
            final value = int.tryParse(_priceController.text.trim());
            return value != null && value >= 1 && value <= 100000;
          })(),
      5 => _meetupSpot != null &&
          (_meetupSpot != 'Other' ||
              _customSpotController.text.trim().length >= 2),
      _ => true,
    };
  }

  void _goToStep(int target, {bool fromReviewEdit = false}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _movingForward = target >= _step;
      _step = target;
      _editingFromReview = fromReviewEdit;
    });
  }

  void _advance() {
    if (!_isStepValid(_step)) return;
    if (_editingFromReview) {
      _goToStep(_reviewStep);
      return;
    }
    if (_step < _reviewStep) {
      _goToStep(_step + 1);
    }
  }

  void _goBack() {
    if (_editingFromReview) {
      _goToStep(_reviewStep);
      return;
    }
    if (_step > 0) {
      _goToStep(_step - 1);
      return;
    }
    _closeFlow();
  }

  Future<void> _closeFlow() async {
    final shouldClose = await _handleCloseRequest();
    if (shouldClose && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_photoPaths.length >= 5) return;
    setState(() => _permissionError = null);

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 75,
      );
      if (file == null || !mounted) return;
      setState(() => _photoPaths.add(file.path));
    } on PlatformException catch (_) {
      if (!mounted) return;
      setState(() {
        _permissionError = source == ImageSource.camera
            ? 'Camera access was denied. Enable camera permission in Settings to take photos.'
            : 'Gallery access was denied. Enable photo permission in Settings to pick images.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _permissionError = 'Could not open photos right now. Please try again.';
      });
    }
  }

  void _reorderPhoto(int fromIndex, int toIndex) {
    if (fromIndex == toIndex) return;
    HapticFeedback.lightImpact();
    setState(() {
      final moved = _photoPaths.removeAt(fromIndex);
      _photoPaths.insert(toIndex, moved);
    });
  }

  Future<void> _postListing() async {
    if (_isPosting) return;
    setState(() {
      _isPosting = true;
      _postError = null;
    });

    final home = context.read<HomeProvider>();
    final spot = _meetupSpot == 'Other'
        ? _customSpotController.text.trim()
        : _meetupSpot!;
    final price = _isFree ? 0 : int.parse(_priceController.text.trim());
    final priceType =
        _isFree ? 'free' : (_isNegotiable ? 'negotiable' : 'fixed');

    try {
      if (_isEditing) {
        final updated = await home.updateListing(
          listingId: widget.editingItem!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          categoryId: _categoryId!,
          condition: _condition!,
          priceInr: price,
          priceType: priceType,
          meetupSpot: spot,
        );
        if (!mounted) return;
        Navigator.of(context).pop(updated);
        return;
      }

      final created = await home.createListing(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        categoryId: _categoryId!,
        condition: _condition!,
        priceInr: price,
        priceType: priceType,
        meetupSpot: spot,
        localPhotoPaths: List<String>.from(_photoPaths),
      );

      await _draftService.clearDraft();
      home.selectTab(0);

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => SellSuccessScreen(postedItem: created),
        ),
        (route) => route.isFirst,
      );
    } catch (_) {
      if (!_isEditing) {
        // Keep the draft safely on device so the user can retry later.
        await _draftService.saveDraft(_currentDraft());
      }
      if (!mounted) return;
      setState(() {
        _isPosting = false;
        _postError = _isEditing
            ? 'Could not save changes. Check your connection and try again.'
            : 'Could not upload your listing. Your draft is saved — tap Retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final progress = _step == _reviewStep ? 1.0 : (_step + 1) / _totalSteps;
    final stepLabel = _step == _reviewStep
        ? 'Review listing'
        : 'Step ${_step + 1} of $_totalSteps';
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    final String bottomLabel = _step == _reviewStep
        ? (_postError != null
            ? 'Retry'
            : (_isEditing ? 'Save changes' : 'Post listing'))
        : (_editingFromReview
            ? 'Save & return to review'
            : (_step == _totalSteps - 1 ? 'Review listing' : 'Next'));

    final bool showBottomButton =
        _step == _reviewStep || (_step != 0 && _step != 3) || _editingFromReview;
    final bool canProceed =
        _step == _reviewStep ? !_isPosting : _isStepValid(_step);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Column(
            children: [
              // Top shell: Back arrow, step label, Close button + animated neon progress bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppColors.textPrimary,
                          onPressed: _isPosting ? null : _goBack,
                        ),
                        Expanded(
                          child: Text(
                            stepLabel,
                            textAlign: TextAlign.center,
                            style: textTheme.labelLarge?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          color: AppColors.textPrimary,
                          onPressed: _isPosting ? null : _closeFlow,
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Stack(
                          children: [
                            Container(
                              height: 6,
                              width: double.infinity,
                              color: AppColors.border,
                            ),
                            AnimatedFractionallySizedBox(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              widthFactor: progress,
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Step content with horizontal slide transition
              Expanded(
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  transitionBuilder: (child, animation) {
                    if (reduceMotion) return child;
                    final begin = Offset(_movingForward ? 0.14 : -0.14, 0);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: begin,
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      24 + (showBottomButton ? 0 : keyboardInset),
                    ),
                    child: _buildCurrentStep(textTheme),
                  ),
                ),
              ),

              // Sticky bottom raised button above keyboard
              if (showBottomButton)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    16 + keyboardInset,
                  ),
                  child: TactilePrimaryButton(
                    label: bottomLabel,
                    isLoading: _isPosting,
                    onPressed: canProceed
                        ? (_step == _reviewStep ? _postListing : _advance)
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(TextTheme textTheme) {
    return switch (_step) {
      0 => _buildCategoryStep(textTheme),
      1 => _buildPhotosStep(textTheme),
      2 => _buildDescribeStep(textTheme),
      3 => _buildConditionStep(textTheme),
      4 => _buildPriceStep(textTheme),
      5 => _buildMeetupStep(textTheme),
      _ => _buildReviewStep(textTheme),
    };
  }

  Widget _stepHeader(TextTheme textTheme, String title, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hint,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  // STEP 1: Category
  Widget _buildCategoryStep(TextTheme textTheme) {
    final cats = MarketplaceCategories.all;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          'What are you selling?',
          'Pick the category that fits your item best.',
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cats.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 86,
          ),
          itemBuilder: (_, index) {
            final cat = cats[index];
            final selected = _categoryId == cat.id;
            return TactileOptionCard(
              label: cat.label,
              icon: cat.icon,
              selected: selected,
              onTap: () {
                setState(() => _categoryId = cat.id);
                if (_editingFromReview) {
                  _goToStep(_reviewStep);
                } else {
                  _goToStep(1);
                }
              },
            );
          },
        ),
      ],
    );
  }

  // STEP 2: Photos
  Widget _buildPhotosStep(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          'Add photos',
          'Add 1 to 5 clear photos. Drag thumbnails to reorder — the first is the cover.',
        ),
        if (_permissionError != null) ...[
          ErrorBanner(
            message: _permissionError!,
            onDismiss: () => setState(() => _permissionError = null),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderRaised, width: 1.5),
          ),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.emeraldSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_photo_alternate_outlined,
                  color: AppColors.emerald,
                  size: 28,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${_photoPaths.length} of 5 photos added',
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _photoPaths.length >= 5
                          ? null
                          : () => _pickPhoto(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _photoPaths.length >= 5
                          ? null
                          : () => _pickPhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_photoPaths.isNotEmpty) ...[
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _photoPaths.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (_, index) {
              final path = _photoPaths[index];
              final tile = _PhotoGridTile(
                path: path,
                isCover: index == 0,
                onRemove: () => setState(() => _photoPaths.removeAt(index)),
              );

              return LongPressDraggable<int>(
                data: index,
                feedback: Material(
                  color: AppColors.transparent,
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: Opacity(opacity: 0.9, child: tile),
                  ),
                ),
                childWhenDragging: Opacity(opacity: 0.35, child: tile),
                child: DragTarget<int>(
                  onAcceptWithDetails: (details) =>
                      _reorderPhoto(details.data, index),
                  builder: (_, candidateData, __) {
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: candidateData.isNotEmpty
                            ? Border.all(color: AppColors.primary, width: 2.5)
                            : null,
                      ),
                      child: tile,
                    );
                  },
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  // STEP 3: Title & description
  Widget _buildDescribeStep(TextTheme textTheme) {
    final titleLen = _titleController.text.trim().length;
    final descLen = _descriptionController.text.trim().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          'Describe your item',
          'A clear title and honest details help items sell faster.',
        ),
        Row(
          children: [
            Text(
              'Title',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '$titleLen/60',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _titleController,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: _titleHintForCategory(_categoryId),
            counterText: '',
            filled: true,
            fillColor: AppColors.surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderRaised),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderRaised),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.emerald, width: 1.8),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text(
              'Description',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '$descLen/500 (min 10)',
              style: textTheme.labelSmall?.copyWith(
                color: descLen >= 10 && descLen <= 500
                    ? AppColors.emerald
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _descriptionController,
          minLines: 4,
          maxLines: 7,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Age, working condition, included accessories...',
            counterText: '',
            filled: true,
            fillColor: AppColors.surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderRaised),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderRaised),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.emerald, width: 1.8),
            ),
          ),
        ),
        if (descLen > 0 && descLen < 10) ...[
          const SizedBox(height: 6),
          Text(
            'Description must contain at least 10 characters.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else if (descLen > 500) ...[
          const SizedBox(height: 6),
          Text(
            'Description cannot exceed 500 characters.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  // STEP 4: Condition
  Widget _buildConditionStep(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          'What condition is it in?',
          'Be honest so meetups go smoothly.',
        ),
        ..._conditions.map((entry) {
          final selected = _condition == entry.label;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TactilePressWrapper(
              onTap: () {
                setState(() => _condition = entry.label);
                if (_editingFromReview) {
                  _goToStep(_reviewStep);
                } else {
                  _goToStep(4);
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: selected ? AppColors.emeraldSoft : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        selected ? AppColors.emerald : AppColors.borderRaised,
                    width: selected ? 2 : 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.emerald
                            : AppColors.iconTintNeutral,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        entry.icon,
                        size: 20,
                        color:
                            selected ? AppColors.white : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.label,
                            style: textTheme.titleSmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.subtitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.emerald,
                        size: 22,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // STEP 5: Price
  Widget _buildPriceStep(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          'Set your price',
          'Students can buy it for ₹1 to ₹1,00,000 — or give it away free.',
        ),
        if (!_isFree)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '₹',
                  style: textTheme.displaySmall?.copyWith(
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                IntrinsicWidth(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 110),
                    child: TextField(
                      controller: _priceController,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      onChanged: (_) => setState(() {}),
                      style: textTheme.displaySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: textTheme.displaySmall?.copyWith(
                          color: AppColors.borderRaised,
                          fontWeight: FontWeight.w800,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        if (!_isFree)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.emerald,
              title: Text(
                'Negotiable',
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text('Let buyers suggest a fair price'),
              value: _isNegotiable,
              onChanged: (value) => setState(() => _isNegotiable = value),
            ),
          ),
        const SizedBox(height: 12),
        TactileOptionCard(
          label: 'Give it away free',
          icon: Icons.volunteer_activism_rounded,
          selected: _isFree,
          onTap: () => setState(() {
            _isFree = !_isFree;
            if (_isFree) {
              _priceController.clear();
              _isNegotiable = false;
            }
          }),
        ),
      ],
    );
  }

  // STEP 6: Meetup spot
  Widget _buildMeetupStep(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          'Where can you meet?',
          'Choose a convenient public spot inside DTU campus.',
        ),
        ..._meetupSpots.map((spot) {
          final selected = _meetupSpot == spot.label;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TactileOptionCard(
              label: spot.label,
              icon: spot.icon,
              selected: selected,
              onTap: () => setState(() => _meetupSpot = spot.label),
            ),
          );
        }),
        if (_meetupSpot == 'Other') ...[
          const SizedBox(height: 8),
          TextField(
            controller: _customSpotController,
            maxLength: 40,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'e.g. OAT Steps, Mech Block',
              filled: true,
              fillColor: AppColors.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.borderRaised),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.borderRaised),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.emerald, width: 1.8),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // REVIEW STEP
  Widget _buildReviewStep(TextTheme textTheme) {
    final category = _categoryId != null
        ? MarketplaceCategories.byId(_categoryId!)
        : null;
    final priceText = _isFree
        ? 'Free'
        : '₹${_priceController.text.trim()}${_isNegotiable ? ' (Negotiable)' : ''}';
    final meetup = _meetupSpot == 'Other'
        ? _customSpotController.text.trim()
        : (_meetupSpot ?? '');
    final existingImages = widget.editingItem?.images ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          textTheme,
          _isEditing ? 'Edit your listing' : 'Review your listing',
          _isEditing
              ? 'Tap Edit on any section to update details.'
              : 'Check everything below as buyers will see it.',
        ),
        if (_postError != null) ...[
          ErrorBanner(
            message: _postError!,
            onDismiss: () => setState(() => _postError = null),
          ),
          const SizedBox(height: 14),
        ],
        _ReviewSection(
          title: _isEditing
              ? 'Photos (${existingImages.length})'
              : 'Photos (${_photoPaths.length})',
          onEdit: _isEditing
              ? () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Photos cannot be changed while editing.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              : () => _goToStep(1, fromReviewEdit: true),
          child: SizedBox(
            height: 76,
            child: _isEditing
                ? ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: existingImages.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, index) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: existingImages[index].thumbUrl,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photoPaths.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, index) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_photoPaths[index]),
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Category',
          onEdit: () => _goToStep(0, fromReviewEdit: true),
          child: Text(
            category?.label ?? '-',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Details',
          onEdit: () => _goToStep(2, fromReviewEdit: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _titleController.text.trim(),
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _descriptionController.text.trim(),
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Condition',
          onEdit: () => _goToStep(3, fromReviewEdit: true),
          child: Text(
            _condition ?? '-',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Price',
          onEdit: () => _goToStep(4, fromReviewEdit: true),
          child: Text(
            priceText,
            style: textTheme.titleMedium?.copyWith(
              color: _isFree ? AppColors.emerald : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: 'Meetup spot',
          onEdit: () => _goToStep(5, fromReviewEdit: true),
          child: Text(
            meetup,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoGridTile extends StatelessWidget {
  const _PhotoGridTile({
    required this.path,
    required this.isCover,
    required this.onRemove,
  });

  final String path;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCover ? AppColors.emerald : AppColors.border,
          width: isCover ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(File(path), fit: BoxFit.cover),
          if (isCover)
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Cover',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.textPrimary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: AppColors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  const _ReviewSection({
    required this.title,
    required this.onEdit,
    required this.child,
  });

  final String title;
  final VoidCallback onEdit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.emerald,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Edit'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
