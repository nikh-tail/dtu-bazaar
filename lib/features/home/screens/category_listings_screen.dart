import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../listing/screens/listing_detail_screen.dart';
import '../models/marketplace_models.dart';
import '../providers/home_provider.dart';
import '../repositories/marketplace_repository.dart';
import '../widgets/home_skeleton.dart';
import '../widgets/listing_card.dart';

class CategoryListingsScreen extends StatefulWidget {
  const CategoryListingsScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.categoryKeys,
  });

  final String title;
  final String subtitle;
  final List<String> categoryKeys;

  @override
  State<CategoryListingsScreen> createState() => _CategoryListingsScreenState();
}

class _CategoryListingsScreenState extends State<CategoryListingsScreen> {
  final MarketplaceRepository _repo = MarketplaceRepository();
  final TextEditingController _searchController = TextEditingController();

  List<ListingItem> _items = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  String? _errorMessage;
  String _searchQuery = '';
  ListingSort _sort = ListingSort.newest;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _page = 0;
        _hasMore = true;
      });
    } else {
      if (_isLoading || _isLoadingMore || !_hasMore) return;
      setState(() => _isLoadingMore = true);
    }

    try {
      final targetPage = reset ? 0 : _page + 1;
      final fetched = await _repo.fetchListings(
        categoryIds: widget.categoryKeys,
        sort: _sort,
        searchQuery: _searchQuery,
        page: targetPage,
      );
      if (!mounted) return;
      setState(() {
        _page = targetPage;
        _items = reset ? fetched : [..._items, ...fetched];
        _hasMore = fetched.length >= MarketplaceRepository.pageSize;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage =
            'Could not load listings right now. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final home = context.watch<HomeProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            if (!_isLoading)
              Text(
                '${_items.length}${_hasMore ? '+' : ''} item${_items.length == 1 ? '' : 's'}',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.emerald,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        actions: [
          PopupMenuButton<ListingSort>(
            initialValue: _sort,
            icon: const Icon(Icons.sort_rounded, color: AppColors.textPrimary),
            onSelected: (value) {
              if (_sort == value) return;
              setState(() => _sort = value);
              _load(reset: true);
            },
            itemBuilder: (_) => ListingSort.values
                .map(
                  (s) => PopupMenuItem<ListingSort>(
                    value: s,
                    child: Text(s.label),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.emerald,
          onRefresh: () => _load(reset: true),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (q) {
                          setState(() => _searchQuery = q.trim());
                          _load(reset: true);
                        },
                        decoration: InputDecoration(
                          hintText: 'Search in ${widget.title}...',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.emerald,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                    _load(reset: true);
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppColors.surface,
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
              ),
              if (_errorMessage != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Column(
                      children: [
                        ErrorBanner(message: _errorMessage!),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => _load(reset: true),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _isLoading
                      ? const HomeSkeletonGrid()
                      : _items.isEmpty
                          ? AppCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: const BoxDecoration(
                                      color: AppColors.emeraldSoft,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppColors.emerald,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'No items listed in this category yet.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Be the first to list something!',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _items.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.74,
                                  ),
                                  itemBuilder: (_, index) {
                                    final item = _items[index];
                                    return ListingCard(
                                      item: item,
                                      isSaved: home.isSaved(item.id),
                                      onToggleSave: () =>
                                          home.toggleSaved(item.id),
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              ListingDetailScreen(item: item),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                if (_hasMore) ...[
                                  const SizedBox(height: 16),
                                  OutlinedButton(
                                    onPressed: _isLoadingMore
                                        ? null
                                        : () => _load(reset: false),
                                    child: Text(
                                      _isLoadingMore
                                          ? 'Loading...'
                                          : 'Load more',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }
}
