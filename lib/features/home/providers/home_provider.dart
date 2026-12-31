import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/marketplace_models.dart';
import '../repositories/marketplace_repository.dart';

class HomeProvider extends ChangeNotifier {
  HomeProvider({MarketplaceRepository? repository})
      : _repo = repository ?? MarketplaceRepository();

  final MarketplaceRepository _repo;

  int _selectedTabIndex = 0;
  String _searchQuery = '';
  String? _selectedCategoryId;
  HomeFilter? _selectedFilter;
  ListingSort _sort = ListingSort.newest;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  String? _errorMessage;

  List<ListingItem> _listings = [];
  List<ListingItem> _myListings = [];
  List<WantedItem> _wantedItems = [];
  Set<String> _savedIds = <String>{};
  final Set<String> _reportedIds = <String>{};

  int get selectedTabIndex => _selectedTabIndex;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  HomeFilter? get selectedFilter => _selectedFilter;
  ListingSort get sort => _sort;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  List<PromoBanner> get banners => PromoBanner.items;
  List<MarketplaceCategory> get categories => MarketplaceCategories.all;
  List<ListingItem> get filteredListings => List.unmodifiable(_listings);
  List<ListingItem> get myActiveListings =>
      _myListings.where((item) => item.status == 'active').toList();
  List<ListingItem> get mySoldListings =>
      _myListings.where((item) => item.status == 'sold').toList();
  List<WantedItem> get wantedItems => List.unmodifiable(_wantedItems);
  int get savedCount => _savedIds.length;

  List<ListingItem> get savedListings {
    final map = <String, ListingItem>{};
    for (final item in _listings) {
      if (_savedIds.contains(item.id)) map[item.id] = item;
    }
    for (final item in _myListings) {
      if (_savedIds.contains(item.id)) map[item.id] = item;
    }
    return map.values.toList();
  }

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedFilter != null;

  bool isSaved(String listingId) => _savedIds.contains(listingId);
  bool isReported(String listingId) => _reportedIds.contains(listingId);

  ListingItem? findListingById(String id) {
    for (final item in _listings) {
      if (item.id == id) return item;
    }
    for (final item in _myListings) {
      if (item.id == id) return item;
    }
    return null;
  }

  void selectTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  Future<void> initialize() async {
    if (_listings.isNotEmpty || _isLoading) return;
    await refreshAll();
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    _errorMessage = null;
    _page = 0;
    _hasMore = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repo.fetchListings(
          categoryId: _selectedCategoryId,
          filter: _selectedFilter,
          sort: _sort,
          searchQuery: _searchQuery,
          page: 0,
        ),
        _repo.fetchMyListings(),
        _repo.fetchSavedIds(),
        _repo.fetchWantedPosts(),
      ]);

      _listings = results[0] as List<ListingItem>;
      _myListings = results[1] as List<ListingItem>;
      _savedIds = results[2] as Set<String>;
      _wantedItems = results[3] as List<WantedItem>;
      _hasMore = _listings.length >= MarketplaceRepository.pageSize;
    } catch (_) {
      _errorMessage =
          'Could not load marketplace items. Check your connection and pull to refresh.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reloadFeed() async {
    _isLoading = true;
    _errorMessage = null;
    _page = 0;
    _hasMore = true;
    notifyListeners();

    try {
      final items = await _repo.fetchListings(
        categoryId: _selectedCategoryId,
        filter: _selectedFilter,
        sort: _sort,
        searchQuery: _searchQuery,
        page: 0,
      );
      _listings = items;
      _hasMore = items.length >= MarketplaceRepository.pageSize;
    } catch (_) {
      _errorMessage = 'Could not load listings right now. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _page + 1;
      final items = await _repo.fetchListings(
        categoryId: _selectedCategoryId,
        filter: _selectedFilter,
        sort: _sort,
        searchQuery: _searchQuery,
        page: nextPage,
      );
      _page = nextPage;
      _listings = [..._listings, ...items];
      _hasMore = items.length >= MarketplaceRepository.pageSize;
    } catch (_) {
      // Keep existing page intact.
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    reloadFeed();
  }

  void toggleCategory(String categoryId) {
    _selectedCategoryId =
        _selectedCategoryId == categoryId ? null : categoryId;
    reloadFeed();
  }

  void toggleFilter(HomeFilter filter) {
    _selectedFilter = _selectedFilter == filter ? null : filter;
    reloadFeed();
  }

  void setSort(ListingSort sort) {
    if (_sort == sort) return;
    _sort = sort;
    reloadFeed();
  }

  void applyBannerFilter(HomeFilter? filter) {
    _selectedCategoryId = null;
    _searchQuery = '';
    _selectedFilter = filter;
    reloadFeed();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedFilter = null;
    _sort = ListingSort.newest;
    reloadFeed();
  }

  Future<void> toggleSaved(String listingId) async {
    final wasSaved = _savedIds.contains(listingId);
    if (wasSaved) {
      _savedIds.remove(listingId);
    } else {
      _savedIds.add(listingId);
    }
    notifyListeners();

    try {
      await _repo.setSaved(listingId, saved: !wasSaved);
    } catch (_) {
      // Revert optimistic update on failure.
      if (wasSaved) {
        _savedIds.add(listingId);
      } else {
        _savedIds.remove(listingId);
      }
      notifyListeners();
    }
  }

  Future<ListingItem> createListing({
    required String title,
    required String description,
    required String categoryId,
    required String condition,
    required int priceInr,
    required String priceType,
    required String meetupSpot,
    required List<String> localPhotoPaths,
  }) async {
    final created = await _repo.createListing(
      title: title,
      description: description,
      categoryId: categoryId,
      condition: condition,
      priceInr: priceInr,
      priceType: priceType,
      meetupSpot: meetupSpot,
      localPhotoPaths: localPhotoPaths,
    );

    _listings = [created, ..._listings.where((e) => e.id != created.id)];
    _myListings = [created, ..._myListings.where((e) => e.id != created.id)];
    notifyListeners();
    return created;
  }

  Future<ListingItem> updateListing({
    required String listingId,
    required String title,
    required String description,
    required String categoryId,
    required String condition,
    required int priceInr,
    required String priceType,
    required String meetupSpot,
  }) async {
    final updated = await _repo.updateListing(
      listingId: listingId,
      title: title,
      description: description,
      categoryId: categoryId,
      condition: condition,
      priceInr: priceInr,
      priceType: priceType,
      meetupSpot: meetupSpot,
    );

    _listings = _listings
        .map((item) => item.id == listingId ? updated : item)
        .toList();
    _myListings = _myListings
        .map((item) => item.id == listingId ? updated : item)
        .toList();
    notifyListeners();
    return updated;
  }

  Future<void> markAsSold(String listingId) async {
    await _repo.markAsSold(listingId);
    _listings = _listings.where((item) => item.id != listingId).toList();
    _myListings = _myListings
        .map((item) => item.id == listingId ? item.copyWith(status: 'sold') : item)
        .toList();
    notifyListeners();
  }

  Future<void> deleteListing(ListingItem listing) async {
    await _repo.deleteListingWithImages(listing);
    _listings = _listings.where((item) => item.id != listing.id).toList();
    _myListings = _myListings.where((item) => item.id != listing.id).toList();
    _savedIds.remove(listing.id);
    notifyListeners();
  }

  Future<void> reportListing(String listingId, String reason) async {
    await _repo.reportListing(listingId: listingId, reason: reason);
    _reportedIds.add(listingId);
    notifyListeners();
  }

  Future<void> blockUser(String blockedUserId) async {
    await _repo.blockUser(blockedUserId);
    _listings =
        _listings.where((item) => item.sellerId != blockedUserId).toList();
    _wantedItems =
        _wantedItems.where((w) => w.userId != blockedUserId).toList();
    notifyListeners();
  }

  Future<void> createWantedPost({
    required String title,
    required String budgetLabel,
    required String categoryId,
    required String note,
  }) async {
    await _repo.createWantedPost(
      title: title,
      budgetLabel: budgetLabel,
      categoryId: categoryId,
      note: note,
    );
    _wantedItems = await _repo.fetchWantedPosts();
    notifyListeners();
  }

  Future<void> deleteWantedPost(String id) async {
    await _repo.deleteWantedPost(id);
    _wantedItems = _wantedItems.where((w) => w.id != id).toList();
    notifyListeners();
  }
}
