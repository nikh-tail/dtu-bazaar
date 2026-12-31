import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/tactile_primary_button.dart';
import '../../chat/providers/chat_provider.dart';
import '../../chat/screens/chat_thread_screen.dart';
import '../../home/models/marketplace_models.dart';
import '../../home/providers/home_provider.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({
    super.key,
    required this.item,
    this.isPreview = false,
    this.onConfirmPost,
  });

  final ListingItem item;
  final bool isPreview;
  final VoidCallback? onConfirmPost;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  final PageController _pageController = PageController();
  int _activeIndex = 0;
  bool _expandedDescription = false;
  bool _isPostingFromPreview = false;
  bool _isActionBusy = false;

  static const List<String> _reportReasons = [
    'Fake or misleading listing',
    'Prohibited item',
    'Offensive content',
    'Spam or duplicate',
    'Other',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openFullScreen(ListingItem item, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullScreenPhotoViewer(
          item: item,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openReportSheet(HomeProvider home, ListingItem item) {
    final textTheme = Theme.of(context).textTheme;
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
              const SizedBox(height: 16),
              Text(
                'Report listing',
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Why are you reporting this item?',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ..._reportReasons.map(
                (reason) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const Icon(
                    Icons.flag_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  title: Text(
                    reason,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(sheetCtx).pop();
                    try {
                      await home.reportListing(item.id, reason);
                      if (mounted) {
                        _showSnack(
                          'Report submitted. Thanks for keeping DTU safe.',
                        );
                      }
                    } catch (_) {
                      if (mounted) {
                        _showSnack('Could not submit report. Please try again.');
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmBlockUser(HomeProvider home, ListingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Block ${item.sellerFirstName}?'),
        content: const Text(
          'You will no longer see listings or messages from this user.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isActionBusy = true);
    try {
      await home.blockUser(item.sellerId);
      if (!mounted) return;
      _showSnack('${item.sellerFirstName} has been blocked.');
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isActionBusy = false);
      _showSnack('Could not block user right now. Please try again.');
    }
  }

  void _handlePreviewPost() {
    if (_isPostingFromPreview) return;
    setState(() => _isPostingFromPreview = true);
    widget.onConfirmPost?.call();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final home = context.watch<HomeProvider>();
    final liveItem =
        widget.isPreview ? widget.item : (home.findListingById(widget.item.id) ?? widget.item);
    final isSaved = !widget.isPreview && home.isSaved(liveItem.id);
    final isReported = !widget.isPreview && home.isReported(liveItem.id);
    final category = MarketplaceCategories.byId(liveItem.categoryId);
    final photoCount = liveItem.photoCount;
    final isLongDescription = liveItem.description.length > 130;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 112),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Swipeable photo carousel
                SizedBox(
                  height: 310,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PageView.builder(
                        controller: _pageController,
                        itemCount: photoCount,
                        onPageChanged: (index) =>
                            setState(() => _activeIndex = index),
                        itemBuilder: (_, index) {
                          return GestureDetector(
                            onTap: () => _openFullScreen(liveItem, index),
                            child: _ListingPhotoSlide(
                              item: liveItem,
                              index: index,
                            ),
                          );
                        },
                      ),
                      // Top overlay actions (Back, Share, Save)
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _PhotoOverlayButton(
                                icon: Icons.arrow_back_rounded,
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              const Spacer(),
                              if (!widget.isPreview)
                                _PhotoOverlayButton(
                                  icon: isSaved
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  iconColor: isSaved
                                      ? AppColors.emerald
                                      : AppColors.textPrimary,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    home.toggleSaved(liveItem.id);
                                  },
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Preview',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      // Bottom counter & dots
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: List.generate(
                                photoCount,
                                (index) {
                                  final active = index == _activeIndex;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    margin: const EdgeInsets.only(right: 5),
                                    width: active ? 18 : 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.primary
                                          : AppColors.white,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.textPrimary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${_activeIndex + 1} / $photoCount',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Price + tags
                      Row(
                        children: [
                          Text(
                            liveItem.priceLabel,
                            style: textTheme.headlineMedium?.copyWith(
                              color: liveItem.isFree
                                  ? AppColors.emerald
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          if (liveItem.isNegotiable) ...[
                            const SizedBox(width: 10),
                            _TagPill(
                              label: 'Negotiable',
                              bgColor: AppColors.emeraldSoft,
                              textColor: AppColors.emerald,
                            ),
                          ],
                          if (liveItem.isSold) ...[
                            const SizedBox(width: 8),
                            const _TagPill(
                              label: 'SOLD',
                              bgColor: AppColors.textPrimary,
                              textColor: AppColors.white,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        liveItem.title,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (category != null)
                            _TagPill(
                              label: category.label,
                              bgColor: AppColors.surface,
                              textColor: AppColors.textPrimary,
                              borderColor: AppColors.border,
                            ),
                          _TagPill(
                            label: liveItem.condition,
                            bgColor: AppColors.surface,
                            textColor: AppColors.textPrimary,
                            borderColor: AppColors.border,
                          ),
                          _TagPill(
                            label: liveItem.postedAgo,
                            bgColor: AppColors.iconTintNeutral,
                            textColor: AppColors.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Description card with Read more
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Description',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              liveItem.description,
                              maxLines: _expandedDescription ? null : 3,
                              overflow: _expandedDescription
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                            if (isLongDescription) ...[
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () => setState(
                                  () => _expandedDescription =
                                      !_expandedDescription,
                                ),
                                child: Text(
                                  _expandedDescription
                                      ? 'Show less'
                                      : 'Read more',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Seller card: first name and initials avatar ONLY
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                liveItem.sellerInitials,
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    liveItem.sellerFirstName,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    liveItem.isOwnedByMe
                                        ? 'Your listing'
                                        : 'Seller on DTU Bazaar',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Meetup spot & safety tip
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.emeraldSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_rounded,
                                    color: AppColors.emerald,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Meetup spot',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        liveItem.meetupSpot,
                                        style: textTheme.titleSmall?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.shield_outlined,
                                    color: AppColors.emerald,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Safety tip: meet on campus and check the item before paying.',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.deepEmerald,
                                        fontWeight: FontWeight.w600,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Report & Block (hidden on own listing & preview)
                      if (!liveItem.isOwnedByMe && !widget.isPreview) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: isReported || _isActionBusy
                                  ? null
                                  : () => _openReportSheet(home, liveItem),
                              icon: const Icon(Icons.flag_outlined, size: 18),
                              label: Text(
                                isReported ? 'Reported' : 'Report listing',
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _isActionBusy
                                  ? null
                                  : () => _confirmBlockUser(home, liveItem),
                              icon: const Icon(Icons.block_rounded, size: 18),
                              label: const Text('Block user'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Sticky bottom CTA
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                14 + MediaQuery.paddingOf(context).bottom,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadowSoft,
                    blurRadius: 14,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: widget.isPreview
                  ? TactilePrimaryButton(
                      label: 'Post listing',
                      isLoading: _isPostingFromPreview,
                      onPressed:
                          _isPostingFromPreview ? null : _handlePreviewPost,
                    )
                  : liveItem.isOwnedByMe
                      ? TactilePrimaryButton(
                          label: liveItem.isSold
                              ? 'Marked as sold'
                              : 'Mark as sold',
                          isLoading: _isActionBusy,
                          onPressed: liveItem.isSold || _isActionBusy
                              ? null
                              : () async {
                                  setState(() => _isActionBusy = true);
                                  try {
                                    await home.markAsSold(liveItem.id);
                                    if (mounted) {
                                      _showSnack('Listing marked as sold.');
                                    }
                                  } catch (_) {
                                    if (mounted) {
                                      _showSnack(
                                        'Could not update listing. Please try again.',
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isActionBusy = false);
                                    }
                                  }
                                },
                        )
                      : TactilePrimaryButton(
                          label: liveItem.isSold
                              ? 'Item sold'
                              : 'Chat with seller',
                          isLoading: _isActionBusy,
                          onPressed: liveItem.isSold || _isActionBusy
                              ? null
                              : () async {
                                  setState(() => _isActionBusy = true);
                                  try {
                                    final convo = await context
                                        .read<ChatProvider>()
                                        .openOrCreateChat(
                                          listingId: liveItem.id,
                                          sellerId: liveItem.sellerId,
                                        );
                                    if (!context.mounted) return;
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ChatThreadScreen(
                                          conversation: convo,
                                        ),
                                      ),
                                    );
                                  } catch (_) {
                                    if (mounted) {
                                      _showSnack(
                                        'Could not open chat. Please try again.',
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isActionBusy = false);
                                    }
                                  }
                                },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingPhotoSlide extends StatelessWidget {
  const _ListingPhotoSlide({
    required this.item,
    required this.index,
  });

  final ListingItem item;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (item.localPreviewPaths.isNotEmpty &&
        index < item.localPreviewPaths.length) {
      return Image.file(
        File(item.localPreviewPaths[index]),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _FallbackSlide(item: item),
      );
    }
    if (item.images.isNotEmpty && index < item.images.length) {
      final url = item.images[index].imageUrl;
      if (url.isNotEmpty) {
        return CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          placeholder: (_, __) => _FallbackSlide(item: item),
          errorWidget: (_, __, ___) => _FallbackSlide(item: item),
        );
      }
    }
    return _FallbackSlide(item: item);
  }
}

class _FallbackSlide extends StatelessWidget {
  const _FallbackSlide({required this.item});

  final ListingItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: item.fallbackBgColor,
      child: Center(
        child: Icon(
          item.fallbackIcon,
          size: 88,
          color: item.fallbackAccentColor,
        ),
      ),
    );
  }
}

class _PhotoOverlayButton extends StatelessWidget {
  const _PhotoOverlayButton({
    required this.icon,
    required this.onTap,
    this.iconColor = AppColors.textPrimary,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: AppColors.shadowSoft,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.borderColor,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _FullScreenPhotoViewer extends StatefulWidget {
  const _FullScreenPhotoViewer({
    required this.item,
    required this.initialIndex,
  });

  final ListingItem item;
  final int initialIndex;

  @override
  State<_FullScreenPhotoViewer> createState() => _FullScreenPhotoViewerState();
}

class _FullScreenPhotoViewerState extends State<_FullScreenPhotoViewer> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.item.photoCount;
    return Scaffold(
      backgroundColor: AppColors.textPrimary,
      appBar: AppBar(
        backgroundColor: AppColors.textPrimary,
        foregroundColor: AppColors.white,
        title: Text('${_index + 1} / $total'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: total,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, index) => InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: Center(
            child: _ListingPhotoSlide(item: widget.item, index: index),
          ),
        ),
      ),
    );
  }
}
