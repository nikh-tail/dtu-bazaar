import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../listing/screens/listing_detail_screen.dart';
import '../models/marketplace_models.dart';
import '../providers/home_provider.dart';
import '../widgets/home_skeleton.dart';
import '../widgets/listing_card.dart';

class ExploreTabScreen extends StatefulWidget {
  const ExploreTabScreen({super.key});

  @override
  State<ExploreTabScreen> createState() => _ExploreTabScreenState();
}

class _ExploreTabScreenState extends State<ExploreTabScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final home = context.watch<HomeProvider>();
    final items = home.filteredListings;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Explore'),
        actions: [
          PopupMenuButton<ListingSort>(
            initialValue: home.sort,
            icon: const Icon(Icons.sort_rounded),
            onSelected: home.setSort,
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
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.emerald,
          onRefresh: home.reloadFeed,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: TextField(
                    controller: _searchController,
                    onSubmitted: home.setSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search all campus listings...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.emerald,
                      ),
                      suffixIcon: home.searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                home.setSearchQuery('');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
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
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: home.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final cat = home.categories[index];
                      final selected = home.selectedCategoryId == cat.id;
                      return ChoiceChip(
                        label: Text(cat.label),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) => home.toggleCategory(cat.id),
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
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    scrollDirection: Axis.horizontal,
                    itemCount: HomeFilter.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final filter = HomeFilter.values[index];
                      final selected = home.selectedFilter == filter;
                      return FilterChip(
                        label: Text(filter.label),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) => home.toggleFilter(filter),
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
                    },
                  ),
                ),
              ),
              if (home.errorMessage != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: ErrorBanner(message: home.errorMessage!),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                  child: home.isLoading
                      ? const HomeSkeletonGrid()
                      : items.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.search_off_rounded,
                                      size: 42,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'No matching listings',
                                      style: textTheme.titleSmall?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (home.hasActiveFilters)
                                      TextButton(
                                        onPressed: () {
                                          _searchController.clear();
                                          home.clearFilters();
                                        },
                                        child: const Text('Clear filters'),
                                      ),
                                  ],
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: items.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.74,
                                  ),
                                  itemBuilder: (_, index) {
                                    final item = items[index];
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
                                if (home.hasMore) ...[
                                  const SizedBox(height: 14),
                                  OutlinedButton(
                                    onPressed: home.isLoadingMore
                                        ? null
                                        : home.loadMore,
                                    child: Text(
                                      home.isLoadingMore
                                          ? 'Loading...'
                                          : 'Load more',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
