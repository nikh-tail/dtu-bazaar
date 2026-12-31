import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/tactile_primary_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/data/sample_marketplace_data.dart';
import '../../home/models/marketplace_models.dart';
import '../../home/providers/home_provider.dart';
import 'listing_detail_screen.dart';
import 'sell_success_screen.dart';

enum _PriceType {
  fixed('Fixed'),
  negotiable('Negotiable'),
  free('Free');

  const _PriceType(this.label);
  final String label;
}

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _customSpotController = TextEditingController();

  final GlobalKey _photosKey = GlobalKey();
  final GlobalKey _titleKey = GlobalKey();
  final GlobalKey _categoryKey = GlobalKey();
  final GlobalKey _conditionKey = GlobalKey();
  final GlobalKey _priceKey = GlobalKey();
  final GlobalKey _descriptionKey = GlobalKey();
  final GlobalKey _meetupKey = GlobalKey();

  static const List<String> _conditions = ['New', 'Like new', 'Good', 'Fair'];
  static const List<String> _meetupSpots = [
    'Main Gate',
    'Library',
    'Canteen',
    'Sports Complex',
    'Other',
  ];

  final List<String> _photoPaths = [];
  String? _categoryId;
  String? _condition;
  _PriceType _priceType = _PriceType.fixed;
  String? _meetupSpot;
  String? _permissionError;
  bool _submitted = false;
  bool _isPosting = false;

  String? _photosError;
  String? _titleError;
  String? _categoryError;
  String? _conditionError;
  String? _priceError;
  String? _descriptionError;
  String? _meetupError;

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _customSpotController.dispose();
    super.dispose();
  }

  bool get _hasUnsavedInput =>
      _photoPaths.isNotEmpty ||
      _titleController.text.trim().isNotEmpty ||
      _priceController.text.trim().isNotEmpty ||
      _descriptionController.text.trim().isNotEmpty ||
      _customSpotController.text.trim().isNotEmpty ||
      _categoryId != null ||
      _condition != null ||
      _meetupSpot != null;

  Future<bool> _confirmDiscard() async {
    if (!_hasUnsavedInput) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Discard listing?'),
        content: const Text(
          'Your unsaved details and selected photos will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result ?? false;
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
      setState(() {
        _photoPaths.add(file.path);
        _photosError = null;
      });
    } on PlatformException catch (_) {
      if (!mounted) return;
      setState(() {
        _permissionError = source == ImageSource.camera
            ? 'Camera access was denied. Enable camera permission in Android Settings to take photos.'
            : 'Gallery access was denied. Enable photo permission in Android Settings to pick images.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _permissionError = 'Could not open photos right now. Please try again.';
      });
    }
  }

  void _showPhotoSourceSheet() {
    if (_photoPaths.length >= 5) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.emerald,
                ),
                title: const Text('Take photo'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.emerald,
                ),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _pickPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _movePhoto(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _photoPaths.length) return;
    setState(() {
      final path = _photoPaths.removeAt(index);
      _photoPaths.insert(target, path);
    });
  }

  void _removePhoto(int index) {
    setState(() {
      _photoPaths.removeAt(index);
      if (_submitted && _photoPaths.isEmpty) {
        _photosError = 'Add at least 1 photo of your item.';
      }
    });
  }

  bool _validateAndScroll() {
    String? photosErr;
    String? titleErr;
    String? categoryErr;
    String? conditionErr;
    String? priceErr;
    String? descErr;
    String? meetupErr;

    if (_photoPaths.isEmpty) {
      photosErr = 'Add at least 1 photo of your item.';
    }
    final titleLen = _titleController.text.trim().length;
    if (titleLen < 5 || titleLen > 60) {
      titleErr = 'Title must be between 5 and 60 characters.';
    }
    if (_categoryId == null) {
      categoryErr = 'Please select a category.';
    }
    if (_condition == null) {
      conditionErr = 'Please select the item condition.';
    }
    if (_priceType != _PriceType.free) {
      final parsed = int.tryParse(_priceController.text.trim());
      if (parsed == null || parsed < 1 || parsed > 100000) {
        priceErr = 'Enter a price between ₹1 and ₹1,00,000.';
      }
    }
    final descLen = _descriptionController.text.trim().length;
    if (descLen < 20 || descLen > 500) {
      descErr = 'Description must be between 20 and 500 characters.';
    }
    if (_meetupSpot == null) {
      meetupErr = 'Please choose a meetup spot.';
    } else if (_meetupSpot == 'Other' &&
        _customSpotController.text.trim().length < 2) {
      meetupErr = 'Enter a short meetup spot name.';
    }

    setState(() {
      _submitted = true;
      _photosError = photosErr;
      _titleError = titleErr;
      _categoryError = categoryErr;
      _conditionError = conditionErr;
      _priceError = priceErr;
      _descriptionError = descErr;
      _meetupError = meetupErr;
    });

    GlobalKey? firstKey;
    if (photosErr != null) {
      firstKey = _photosKey;
    } else if (titleErr != null) {
      firstKey = _titleKey;
    } else if (categoryErr != null) {
      firstKey = _categoryKey;
    } else if (conditionErr != null) {
      firstKey = _conditionKey;
    } else if (priceErr != null) {
      firstKey = _priceKey;
    } else if (descErr != null) {
      firstKey = _descriptionKey;
    } else if (meetupErr != null) {
      firstKey = _meetupKey;
    }

    if (firstKey?.currentContext != null) {
      Scrollable.ensureVisible(
        firstKey!.currentContext!,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.15,
      );
      return false;
    }
    return true;
  }

  ListingItem _buildDraftItem() {
    final profile = context.read<AuthProvider>().profile;
    final firstName = (profile?.firstName ?? '').trim().isNotEmpty
        ? profile!.firstName!.trim()
        : (profile?.displayName ?? 'You');
    final category = SampleMarketplaceData.categoryById(_categoryId!);
    final spot = _meetupSpot == 'Other'
        ? _customSpotController.text.trim()
        : _meetupSpot!;
    final price = _priceType == _PriceType.free
        ? 0
        : int.parse(_priceController.text.trim());

    return ListingItem(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      priceInr: price,
      isNegotiable: _priceType == _PriceType.negotiable,
      condition: _condition!,
      categoryId: _categoryId!,
      postedAgo: 'Just now',
      sellerFirstName: firstName,
      isJustListed: true,
      photoIcon: category?.icon ?? Icons.shopping_bag_rounded,
      photoBgColor: category?.tintColor ?? AppColors.emeraldSoft,
      photoAccentColor: category?.accentColor ?? AppColors.emerald,
      description: _descriptionController.text.trim(),
      meetupSpot: spot,
      photoPaths: List<String>.from(_photoPaths),
      isOwnedByMe: true,
    );
  }

  void _openPreview() {
    FocusScope.of(context).unfocus();
    if (!_validateAndScroll()) return;
    final draft = _buildDraftItem();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(
          item: draft,
          isPreview: true,
          onConfirmPost: () => _postListing(draft),
        ),
      ),
    );
  }

  void _postListing(ListingItem draft) {
    if (_isPosting) return;
    setState(() => _isPosting = true);

    final home = context.read<HomeProvider>();
    home.addListing(draft);
    home.clearFilters();
    home.selectTab(0);

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => SellSuccessScreen(postedItem: draft),
      ),
      (route) => route.isFirst,
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
        borderSide: const BorderSide(color: AppColors.emerald, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final descLen = _descriptionController.text.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _confirmDiscard();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Sell an item'),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              final shouldPop = await _confirmDiscard();
              if (shouldPop && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_permissionError != null) ...[
                  ErrorBanner(
                    message: _permissionError!,
                    onDismiss: () => setState(() => _permissionError = null),
                  ),
                  const SizedBox(height: 16),
                ],

                // 1. Photos
                KeyedSubtree(
                  key: _photosKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Photos (${_photoPaths.length}/5)',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'First photo is the cover. Use arrows to reorder.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 112,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            if (_photoPaths.length < 5)
                              GestureDetector(
                                onTap: _showPhotoSourceSheet,
                                child: Container(
                                  width: 100,
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _photosError != null
                                          ? AppColors.error
                                          : AppColors.borderRaised,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.add_a_photo_outlined,
                                        color: AppColors.emerald,
                                        size: 26,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Add photo',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.emerald,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ...List.generate(_photoPaths.length, (index) {
                              final path = _photoPaths[index];
                              return Container(
                                width: 104,
                                margin: const EdgeInsets.only(right: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: index == 0
                                        ? AppColors.emerald
                                        : AppColors.border,
                                    width: index == 0 ? 2 : 1,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.file(
                                      File(path),
                                      fit: BoxFit.cover,
                                    ),
                                    if (index == 0)
                                      Positioned(
                                        top: 6,
                                        left: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Cover',
                                            style:
                                                textTheme.labelSmall?.copyWith(
                                              color: AppColors.textPrimary,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        onTap: () => _removePhoto(index),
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
                                    Positioned(
                                      left: 4,
                                      right: 4,
                                      bottom: 4,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          if (index > 0)
                                            _MiniArrowButton(
                                              icon: Icons.chevron_left_rounded,
                                              onTap: () =>
                                                  _movePhoto(index, -1),
                                            )
                                          else
                                            const SizedBox(width: 22),
                                          if (index < _photoPaths.length - 1)
                                            _MiniArrowButton(
                                              icon: Icons.chevron_right_rounded,
                                              onTap: () => _movePhoto(index, 1),
                                            )
                                          else
                                            const SizedBox(width: 22),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      if (_photosError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _photosError!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Title
                KeyedSubtree(
                  key: _titleKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Title',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _titleController,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) {
                          if (_submitted) setState(() => _titleError = null);
                        },
                        decoration: _fieldDecoration(
                          hint: 'e.g. Casio FX-991EX Calculator',
                          errorText: _titleError,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Category
                KeyedSubtree(
                  key: _categoryKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Category',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: SampleMarketplaceData.categories.map((cat) {
                          final selected = _categoryId == cat.id;
                          return ChoiceChip(
                            label: Text(cat.label),
                            selected: selected,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _categoryId = cat.id;
                              _categoryError = null;
                            }),
                            backgroundColor: AppColors.surface,
                            selectedColor: AppColors.emeraldSoft,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.emerald
                                  : AppColors.borderRaised,
                            ),
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          );
                        }).toList(),
                      ),
                      if (_categoryError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _categoryError!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 4. Condition
                KeyedSubtree(
                  key: _conditionKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Condition',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _conditions.map((cond) {
                          final selected = _condition == cond;
                          return ChoiceChip(
                            label: Text(cond),
                            selected: selected,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _condition = cond;
                              _conditionError = null;
                            }),
                            backgroundColor: AppColors.surface,
                            selectedColor: AppColors.emeraldSoft,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.emerald
                                  : AppColors.borderRaised,
                            ),
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          );
                        }).toList(),
                      ),
                      if (_conditionError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _conditionError!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 5. Price type & price
                KeyedSubtree(
                  key: _priceKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Price',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _PriceType.values.map((type) {
                          final selected = _priceType == type;
                          return ChoiceChip(
                            label: Text(type.label),
                            selected: selected,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _priceType = type;
                              _priceError = null;
                              if (type == _PriceType.free) {
                                _priceController.clear();
                              }
                            }),
                            backgroundColor: AppColors.surface,
                            selectedColor: AppColors.primary,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.emerald
                                  : AppColors.borderRaised,
                            ),
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          );
                        }).toList(),
                      ),
                      if (_priceType != _PriceType.free) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          onChanged: (_) {
                            if (_submitted) setState(() => _priceError = null);
                          },
                          decoration: _fieldDecoration(
                            hint: 'Amount in ₹ (1 - 1,00,000)',
                            errorText: _priceError,
                          ).copyWith(
                            prefixText: '₹ ',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 6. Description
                KeyedSubtree(
                  key: _descriptionKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                            '$descLen/500',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _descriptionController,
                        minLines: 4,
                        maxLines: 6,
                        maxLength: 500,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {
                          if (_submitted) _descriptionError = null;
                        }),
                        decoration: _fieldDecoration(
                          hint: 'Mention condition, accessories, age, etc.',
                          errorText: _descriptionError,
                        ).copyWith(counterText: ''),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 7. Meetup spot
                KeyedSubtree(
                  key: _meetupKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Meetup spot',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _meetupSpots.map((spot) {
                          final selected = _meetupSpot == spot;
                          return ChoiceChip(
                            label: Text(spot),
                            selected: selected,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _meetupSpot = spot;
                              _meetupError = null;
                            }),
                            backgroundColor: AppColors.surface,
                            selectedColor: AppColors.emeraldSoft,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.emerald
                                  : AppColors.borderRaised,
                            ),
                            labelStyle: textTheme.labelMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          );
                        }).toList(),
                      ),
                      if (_meetupSpot == 'Other') ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _customSpotController,
                          maxLength: 40,
                          onChanged: (_) {
                            if (_submitted) setState(() => _meetupError = null);
                          },
                          decoration: _fieldDecoration(
                            hint: 'e.g. OAT Steps, Mech Block',
                            errorText: _meetupError,
                          ),
                        ),
                      ] else if (_meetupError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _meetupError!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                TactilePrimaryButton(
                  label: 'Preview',
                  onPressed: _isPosting ? null : _openPreview,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniArrowButton extends StatelessWidget {
  const _MiniArrowButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.textPrimary,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.white, size: 16),
      ),
    );
  }
}
