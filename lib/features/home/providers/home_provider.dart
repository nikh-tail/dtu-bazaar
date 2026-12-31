import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/sample_marketplace_data.dart';
import '../models/marketplace_models.dart';

class HomeProvider extends ChangeNotifier {
  int _selectedTabIndex = 0;
  String _searchQuery = '';
  String? _selectedCategoryId;
  HomeFilter? _selectedFilter;
  bool _isLoading = false;
  final List<ListingItem> _listings =
      List<ListingItem>.from(SampleMarketplaceData.listings);
  final Set<String> _savedIds = <String>{};
  final Map<String, String> _reportedReasons = <String, String>{};

  int get selectedTabIndex => _selectedTabIndex;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  HomeFilter? get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  Set<String> get savedIds => Set.unmodifiable(_savedIds);
  int get savedCount => _savedIds.length;

  List<PromoBanner> get banners => SampleMarketplaceData.banners;
  List<MarketplaceCategory> get categories => SampleMarketplaceData.categories;
  List<WantedItem> get wantedItems => SampleMarketplaceData.wanted;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedFilter != null;

  ListingItem? findListingById(String id) {
    for (final item in _listings) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<ListingItem> get filteredListings {
    final query = _searchQuery.trim().toLowerCase();
    return _listings.where((item) {
      if (_selectedCategoryId != null &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_selectedFilter != null) {
        final matchesFilter = switch (_selectedFilter!) {
          HomeFilter.under500 => item.priceInr > 0 && item.priceInr <= 500,
          HomeFilter.free => item.isFree,
          HomeFilter.negotiable => item.isNegotiable,
          HomeFilter.justListed => item.isJustListed,
        };
        if (!matchesFilter) return false;
      }
      if (query.isNotEmpty) {
        final titleMatch = item.title.toLowerCase().contains(query);
        final condMatch = item.condition.toLowerCase().contains(query);
        final catMatch = item.categoryId.toLowerCase().contains(query);
        if (!titleMatch && !condMatch && !catMatch) return false;
      }
      return true;
    }).toList();
  }

  List<ListingItem> get savedListings {
    return _listings.where((item) => _savedIds.contains(item.id)).toList();
  }

  bool isSaved(String listingId) => _savedIds.contains(listingId);
  bool isReported(String listingId) => _reportedReasons.containsKey(listingId);

  void selectTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void toggleCategory(String categoryId) {
    _selectedCategoryId =
        _selectedCategoryId == categoryId ? null : categoryId;
    notifyListeners();
  }

  void toggleFilter(HomeFilter filter) {
    _selectedFilter = _selectedFilter == filter ? null : filter;
    notifyListeners();
  }

  void applyBannerFilter(HomeFilter? filter) {
    _selectedCategoryId = null;
    _searchQuery = '';
    _selectedFilter = filter;
    notifyListeners();
  }

  void toggleSaved(String listingId) {
    if (!_savedIds.remove(listingId)) {
      _savedIds.add(listingId);
    }
    notifyListeners();
  }

  void addListing(ListingItem item) {
    _listings.insert(0, item);
    notifyListeners();
  }

  void markAsSold(String listingId) {
    final index = _listings.indexWhere((item) => item.id == listingId);
    if (index == -1) return;
    _listings[index] = _listings[index].copyWith(isSold: true);
    notifyListeners();
  }

  void reportListing(String listingId, String reason) {
    _reportedReasons[listingId] = reason;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedFilter = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 550));
    _isLoading = false;
    notifyListeners();
  }
}
