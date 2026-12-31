import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/tactile_primary_button.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/quick_details_screen.dart';
import '../../chat/providers/chat_provider.dart';
import '../../home/models/marketplace_models.dart';
import '../../home/providers/home_provider.dart';
import '../../listing/screens/listing_detail_screen.dart';
import '../../listing/screens/sell_screen.dart';
import '../../update/services/app_update_service.dart';
import '../../update/widgets/update_bottom_sheet.dart';

class ProfileTabScreen extends StatefulWidget {
  const ProfileTabScreen({super.key});

  @override
  State<ProfileTabScreen> createState() => _ProfileTabScreenState();
}

class _ProfileTabScreenState extends State<ProfileTabScreen> {
  String _versionLabel = '';
  bool _isCheckingUpdate = false;
  int _listingsTab = 0; // 0 = Active, 1 = Sold
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeProvider>().initialize();
    });
  }

  Future<void> _loadVersion() async {
    try {
      final info = await context.read<AppUpdateService>().getPackageInfo();
      if (!mounted) return;
      setState(() {
        _versionLabel = 'v${info.version} (build ${info.buildNumber})';
      });
    } catch (_) {}
  }

  Future<void> _checkForUpdates() async {
    if (_isCheckingUpdate) return;
    setState(() => _isCheckingUpdate = true);

    final updateService = context.read<AppUpdateService>();
    final result = await updateService.checkForUpdate();

    if (!mounted) return;
    setState(() => _isCheckingUpdate = false);

    final messenger = ScaffoldMessenger.of(context);
    if (result.availableRelease != null) {
      await UpdateBottomSheet.show(
        context,
        release: result.availableRelease!,
        currentVersion: result.currentVersion,
        updateService: updateService,
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.errorMessage ??
              'You are on the latest version (v${result.currentVersion}).',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDeleteListing(HomeProvider home, ListingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete listing?'),
        content: Text(
          'This will permanently remove "${item.title}" and its photos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _actionError = null);
    try {
      await home.deleteListing(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing deleted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _actionError = 'Could not delete listing. Please try again.';
      });
    }
  }

  Future<void> _markAsSold(HomeProvider home, ListingItem item) async {
    setState(() => _actionError = null);
    try {
      await home.markAsSold(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Marked as sold.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _actionError = 'Could not update listing status. Please try again.';
      });
    }
  }

  Future<void> _openCreateWantedSheet(HomeProvider home) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CreateWantedSheet(home: home),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wanted post published.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmDeleteWanted(HomeProvider home, WantedItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Remove wanted post?'),
        content: Text('Remove "${item.title}" from the campus Wanted board?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await home.deleteWantedPost(item.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _actionError = 'Could not remove wanted post.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final home = context.watch<HomeProvider>();
    final profile = auth.profile;

    final activeListings = home.myActiveListings;
    final soldListings = home.mySoldListings;
    final displayedListings =
        _listingsTab == 0 ? activeListings : soldListings;
    final savedListings = home.savedListings;
    final myWanted = home.wantedItems.where((w) => w.isOwnedByMe).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final updated = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const QuickDetailsScreen(isEditing: true),
                ),
              );
              if (updated == true && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Details updated.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: const Text('Edit'),
            style: TextButton.styleFrom(foregroundColor: AppColors.emerald),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.emerald,
          onRefresh: home.refreshAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
            children: [
              if (auth.errorMessage != null) ...[
                ErrorBanner(
                  message: auth.errorMessage!,
                  onDismiss: auth.clearError,
                ),
                const SizedBox(height: 12),
              ],
              if (_actionError != null) ...[
                ErrorBanner(
                  message: _actionError!,
                  onDismiss: () => setState(() => _actionError = null),
                ),
                const SizedBox(height: 12),
              ],

              // Account card (private info only visible to the owner)
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    _ProfileAvatar(profile: profile),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?.displayName ?? 'DTU Student',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile?.email ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (profile?.residenceType != null)
                                _SmallPill(
                                  label: profile!.residenceType == 'hosteller'
                                      ? (profile.hostel ?? 'Hosteller')
                                      : 'Day scholar',
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // My listings
              Row(
                children: [
                  Text(
                    'My listings',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SellScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.emerald,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _SegmentButton(
                      label: 'Active (${activeListings.length})',
                      selected: _listingsTab == 0,
                      onTap: () => setState(() => _listingsTab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SegmentButton(
                      label: 'Sold (${soldListings.length})',
                      selected: _listingsTab == 1,
                      onTap: () => setState(() => _listingsTab = 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (home.isLoading && home.myActiveListings.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.emerald),
                  ),
                )
              else if (displayedListings.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    _listingsTab == 0
                        ? 'You have no active listings yet. Tap + Sell to post an item.'
                        : 'No sold listings yet.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...displayedListings.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MyListingRow(
                      item: item,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListingDetailScreen(item: item),
                          ),
                        );
                      },
                      onEdit: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SellScreen(editingItem: item),
                          ),
                        );
                      },
                      onMarkSold: item.isSold
                          ? null
                          : () => _markAsSold(home, item),
                      onDelete: () => _confirmDeleteListing(home, item),
                    ),
                  ),
                ),

              const SizedBox(height: 22),

              // Saved items
              Text(
                'Saved items (${savedListings.length})',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (savedListings.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Tap the heart on any listing to save it here.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...savedListings.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SavedListingRow(
                      item: item,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListingDetailScreen(item: item),
                          ),
                        );
                      },
                      onRemove: () => home.toggleSaved(item.id),
                    ),
                  ),
                ),

              const SizedBox(height: 22),

              // Wanted posts
              Row(
                children: [
                  Text(
                    'My wanted posts',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _openCreateWantedSheet(home),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Post wanted'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.emerald,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (myWanted.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Looking for a book, cycle or hostel item? Post a Wanted request.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...myWanted.map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  w.title,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${w.budgetLabel} • ${w.categoryLabel}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.error,
                              size: 20,
                            ),
                            onPressed: () => _confirmDeleteWanted(home, w),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 22),

              // App updates
              AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'App updates',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _versionLabel.isNotEmpty
                                ? 'Installed: $_versionLabel'
                                : 'Checking installed version...',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _isCheckingUpdate ? null : _checkForUpdates,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.emerald,
                      ),
                      child: _isCheckingUpdate
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.emerald,
                                ),
                              ),
                            )
                          : const Text('Check'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Logout
              OutlinedButton.icon(
                onPressed: auth.isLoading
                    ? null
                    : () async {
                        await context.read<ChatProvider>().clearSession();
                        await auth.signOut();
                      },
                icon: auth.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.textPrimary,
                          ),
                        ),
                      )
                    : const Icon(Icons.logout_rounded, size: 20),
                label: Text(auth.isLoading ? 'Logging out...' : 'Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = profile?.avatarUrl;
    final hasValidUrl = avatarUrl != null && avatarUrl.trim().isNotEmpty;

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary,
        border: Border.all(color: AppColors.border, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasValidUrl
          ? CachedNetworkImage(
              imageUrl: avatarUrl,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => _InitialsFallback(
                initials: profile?.initials ?? 'DB',
              ),
            )
          : _InitialsFallback(initials: profile?.initials ?? 'DB'),
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
      ),
    );
  }
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.emerald,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.emeraldSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.emerald : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? AppColors.emerald : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _ListingThumb extends StatelessWidget {
  const _ListingThumb({required this.item});

  final ListingItem item;

  @override
  Widget build(BuildContext context) {
    final thumbUrl = item.coverThumbUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 56,
        height: 56,
        child: thumbUrl != null && thumbUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: thumbUrl,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => _thumbFallback(),
              )
            : _thumbFallback(),
      ),
    );
  }

  Widget _thumbFallback() => Container(
        color: item.fallbackBgColor,
        child: Icon(
          item.fallbackIcon,
          color: item.fallbackAccentColor,
          size: 26,
        ),
      );
}

class _MyListingRow extends StatelessWidget {
  const _MyListingRow({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onMarkSold,
    required this.onDelete,
  });

  final ListingItem item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onMarkSold;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Row(
              children: [
                _ListingThumb(item: item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.priceLabel} • ${item.condition} • ${item.postedAgo}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: const Text('Edit'),
                  ),
                ),
                if (onMarkSold != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onMarkSold,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.emerald,
                        side: const BorderSide(color: AppColors.emerald),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        minimumSize: Size.zero,
                      ),
                      child: const Text('Mark sold'),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                  tooltip: 'Delete listing',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedListingRow extends StatelessWidget {
  const _SavedListingRow({
    required this.item,
    required this.onTap,
    required this.onRemove,
  });

  final ListingItem item;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            _ListingThumb(item: item),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.priceLabel} • ${item.condition}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(
                Icons.favorite_rounded,
                color: AppColors.emerald,
                size: 22,
              ),
              tooltip: 'Remove from saved',
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateWantedSheet extends StatefulWidget {
  const _CreateWantedSheet({required this.home});

  final HomeProvider home;

  @override
  State<_CreateWantedSheet> createState() => _CreateWantedSheetState();
}

class _CreateWantedSheetState extends State<_CreateWantedSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  String _categoryId = MarketplaceCategories.all.first.id;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _budgetController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final budget = _budgetController.text.trim();
    if (title.length < 3 || budget.isEmpty) {
      setState(() => _error = 'Enter what you need and a rough budget.');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.home.createWantedPost(
        title: title,
        budgetLabel: budget,
        categoryId: _categoryId,
        note: _noteController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Could not publish wanted post. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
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
              'Post a Wanted request',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              ErrorBanner(
                message: _error!,
                onDismiss: () => setState(() => _error = null),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _titleController,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'What are you looking for?',
                hintText: 'e.g. Casio FX-991EX Calculator',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _budgetController,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Budget',
                hintText: 'e.g. Under ₹700',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: MarketplaceCategories.all
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.label),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _categoryId = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Preferred edition, condition, meetup spot...',
              ),
            ),
            const SizedBox(height: 16),
            TactilePrimaryButton(
              label: 'Post request',
              isLoading: _isSaving,
              onPressed: _isSaving ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
