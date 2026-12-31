import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

enum HomeFilter {
  under500('Under ₹500'),
  free('Free'),
  negotiable('Negotiable'),
  justListed('Just listed');

  const HomeFilter(this.label);
  final String label;
}

enum ListingSort {
  newest('Newest'),
  priceLow('Price: Low to high'),
  priceHigh('Price: High to low');

  const ListingSort(this.label);
  final String label;
}

class MarketplaceCategory {
  const MarketplaceCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.tintColor,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color accentColor;
  final Color tintColor;
}

/// Shared category keys matching the Postgres check constraint in public.listings.
abstract final class MarketplaceCategories {
  static const List<MarketplaceCategory> all = [
    MarketplaceCategory(
      id: 'books',
      label: 'Books & Notes',
      icon: Icons.menu_book_rounded,
      accentColor: AppColors.emerald,
      tintColor: AppColors.emeraldSoft,
    ),
    MarketplaceCategory(
      id: 'electronics',
      label: 'Electronics',
      icon: Icons.headphones_rounded,
      accentColor: AppColors.deepEmerald,
      tintColor: AppColors.iconTintNeutral,
    ),
    MarketplaceCategory(
      id: 'cycles',
      label: 'Cycles',
      icon: Icons.pedal_bike_rounded,
      accentColor: AppColors.emerald,
      tintColor: AppColors.emeraldSoft,
    ),
    MarketplaceCategory(
      id: 'hostel',
      label: 'Hostel Essentials',
      icon: Icons.bed_rounded,
      accentColor: AppColors.deepEmerald,
      tintColor: AppColors.iconTintNeutral,
    ),
    MarketplaceCategory(
      id: 'lab',
      label: 'Lab & Drawing Gear',
      icon: Icons.architecture_rounded,
      accentColor: AppColors.emerald,
      tintColor: AppColors.emeraldSoft,
    ),
    MarketplaceCategory(
      id: 'fashion',
      label: 'Fashion & Others',
      icon: Icons.checkroom_rounded,
      accentColor: AppColors.deepEmerald,
      tintColor: AppColors.iconTintNeutral,
    ),
  ];

  static MarketplaceCategory? byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// Parent category card displayed on the Home screen 2x2 grid.
/// Maps cleanly to the existing DB category keys in `public.listings`.
class HomeCategoryGroup {
  const HomeCategoryGroup({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.categoryKeys,
    required this.imageAsset,
    required this.accentColor,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<String> categoryKeys;
  final String imageAsset;
  final Color accentColor;

  static const List<HomeCategoryGroup> all = [
    HomeCategoryGroup(
      id: 'books',
      title: 'Books & Notes',
      subtitle: 'Textbooks, notes, guides & more.',
      categoryKeys: ['books'],
      imageAsset: 'assets/images/categories/books_notes.png',
      accentColor: AppColors.emerald,
    ),
    HomeCategoryGroup(
      id: 'electronics',
      title: 'Electronics',
      subtitle: 'Gadgets, accessories & more.',
      categoryKeys: ['electronics'],
      imageAsset: 'assets/images/categories/electronics.png',
      accentColor: AppColors.deepEmerald,
    ),
    HomeCategoryGroup(
      id: 'lab',
      title: 'Lab & Drawing Gear',
      subtitle: 'Drafters, lab coats, tools & more.',
      categoryKeys: ['lab'],
      imageAsset: 'assets/images/categories/lab_drawing_gear.png',
      accentColor: AppColors.primary,
    ),
    HomeCategoryGroup(
      id: 'fashion',
      title: 'Fashion & Others',
      subtitle: 'Bags, cycles, hostel essentials & more.',
      categoryKeys: ['fashion', 'cycles', 'hostel'],
      imageAsset: 'assets/images/categories/fashion_others.png',
      accentColor: AppColors.emeraldSoft,
    ),
  ];
}

class ListingImage {
  const ListingImage({
    required this.id,
    required this.imageUrl,
    required this.thumbUrl,
    required this.storagePath,
    required this.thumbPath,
    required this.position,
    this.provider = 'supabase',
    this.fileId,
  });

  final String id;
  final String imageUrl;
  final String thumbUrl;
  final String storagePath;
  final String thumbPath;
  final int position;
  final String provider; // 'supabase' | 'imagekit'
  final String? fileId;

  factory ListingImage.fromJson(Map<String, dynamic> json) => ListingImage(
        id: json['id'] as String,
        imageUrl: (json['image_url'] as String?) ?? '',
        thumbUrl: (json['thumb_url'] as String?) ?? '',
        storagePath: (json['storage_path'] as String?) ?? '',
        thumbPath: (json['thumb_path'] as String?) ?? '',
        position: (json['position'] as num?)?.toInt() ?? 0,
        provider: (json['provider'] as String?) ?? 'supabase',
        fileId: json['file_id'] as String?,
      );
}

/// Public campus listing model.
/// Intentionally excludes seller gender, hostel, email, and phone.
class ListingItem {
  const ListingItem({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.condition,
    required this.priceInr,
    required this.priceType,
    required this.meetupSpot,
    required this.status,
    required this.createdAt,
    required this.sellerFirstName,
    this.images = const [],
    this.localPreviewPaths = const [],
    this.isOwnedByMe = false,
  });

  final String id;
  final String sellerId;
  final String title;
  final String description;
  final String categoryId;
  final String condition;
  final int priceInr;
  final String priceType; // 'fixed', 'negotiable', 'free'
  final String meetupSpot;
  final String status; // 'active', 'sold', 'deleted'
  final DateTime createdAt;
  final String sellerFirstName;
  final List<ListingImage> images;
  final List<String> localPreviewPaths;
  final bool isOwnedByMe;

  bool get isFree => priceType == 'free' || priceInr == 0;
  bool get isNegotiable => priceType == 'negotiable';
  bool get isSold => status == 'sold';
  bool get isJustListed =>
      DateTime.now().difference(createdAt).inHours < 24;

  String get priceLabel => isFree ? 'Free' : '₹$priceInr';
  String get postedAgo => formatRelativeTime(createdAt);

  int get photoCount {
    if (localPreviewPaths.isNotEmpty) return localPreviewPaths.length;
    if (images.isNotEmpty) return images.length;
    return 1;
  }

  String? get coverThumbUrl =>
      images.isNotEmpty ? images.first.thumbUrl : null;
  String? get coverImageUrl =>
      images.isNotEmpty ? images.first.imageUrl : null;

  IconData get fallbackIcon =>
      MarketplaceCategories.byId(categoryId)?.icon ?? Icons.shopping_bag_rounded;
  Color get fallbackBgColor =>
      MarketplaceCategories.byId(categoryId)?.tintColor ?? AppColors.emeraldSoft;
  Color get fallbackAccentColor =>
      MarketplaceCategories.byId(categoryId)?.accentColor ?? AppColors.emerald;

  String get sellerInitials {
    final trimmed = sellerFirstName.trim();
    if (trimmed.isEmpty) return 'ST';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  ListingItem copyWith({
    String? title,
    String? description,
    String? categoryId,
    String? condition,
    int? priceInr,
    String? priceType,
    String? meetupSpot,
    String? status,
  }) {
    return ListingItem(
      id: id,
      sellerId: sellerId,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      condition: condition ?? this.condition,
      priceInr: priceInr ?? this.priceInr,
      priceType: priceType ?? this.priceType,
      meetupSpot: meetupSpot ?? this.meetupSpot,
      status: status ?? this.status,
      createdAt: createdAt,
      sellerFirstName: sellerFirstName,
      images: images,
      localPreviewPaths: localPreviewPaths,
      isOwnedByMe: isOwnedByMe,
    );
  }

  factory ListingItem.fromJson(
    Map<String, dynamic> json, {
    required String currentUserId,
    required String sellerFirstName,
  }) {
    final rawImages = (json['listing_images'] as List<dynamic>?) ?? const [];
    final images = rawImages
        .whereType<Map<String, dynamic>>()
        .map(ListingImage.fromJson)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final sellerId = json['seller_id'] as String;

    return ListingItem(
      id: json['id'] as String,
      sellerId: sellerId,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      categoryId: (json['category'] as String?) ?? 'books',
      condition: (json['condition'] as String?) ?? 'Good',
      priceInr: (json['price'] as num?)?.toInt() ?? 0,
      priceType: (json['price_type'] as String?) ?? 'fixed',
      meetupSpot: (json['meetup_spot'] as String?) ?? 'Main Gate',
      status: (json['status'] as String?) ?? 'active',
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      sellerFirstName: sellerFirstName,
      images: images,
      isOwnedByMe: sellerId == currentUserId,
    );
  }
}

/// Public "Wanted" request model.
/// Intentionally excludes requester gender, hostel, email, and phone.
class WantedItem {
  const WantedItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.budgetLabel,
    required this.categoryId,
    required this.note,
    required this.status,
    required this.createdAt,
    required this.requesterFirstName,
    this.isOwnedByMe = false,
  });

  final String id;
  final String userId;
  final String title;
  final String budgetLabel;
  final String categoryId;
  final String note;
  final String status;
  final DateTime createdAt;
  final String requesterFirstName;
  final bool isOwnedByMe;

  String get categoryLabel =>
      MarketplaceCategories.byId(categoryId)?.label ?? categoryId;
  String get postedAgo => formatRelativeTime(createdAt);

  factory WantedItem.fromJson(
    Map<String, dynamic> json, {
    required String currentUserId,
    required String requesterFirstName,
  }) {
    final userId = json['user_id'] as String;
    return WantedItem(
      id: json['id'] as String,
      userId: userId,
      title: (json['title'] as String?) ?? '',
      budgetLabel: (json['budget_label'] as String?) ?? '',
      categoryId: (json['category'] as String?) ?? 'books',
      note: (json['note'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      requesterFirstName: requesterFirstName,
      isOwnedByMe: userId == currentUserId,
    );
  }
}

class PromoBanner {
  const PromoBanner({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.usePrimarySurface,
    this.filterTarget,
  });

  final String id;
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool usePrimarySurface;
  final HomeFilter? filterTarget;

  static const List<PromoBanner> items = [
    PromoBanner(
      id: 'b1',
      eyebrow: 'Campus swap',
      title: 'Pass on your books & lab gear',
      subtitle: 'List in seconds and meet safely inside DTU campus.',
      icon: Icons.auto_stories_rounded,
      usePrimarySurface: false,
      filterTarget: HomeFilter.justListed,
    ),
    PromoBanner(
      id: 'b2',
      eyebrow: 'Budget picks',
      title: 'Student deals under ₹500',
      subtitle: 'Notes, drafters, kettles and everyday essentials.',
      icon: Icons.local_offer_rounded,
      usePrimarySurface: true,
      filterTarget: HomeFilter.under500,
    ),
    PromoBanner(
      id: 'b3',
      eyebrow: 'Giveaway corner',
      title: 'Free items from seniors',
      subtitle: 'Claim extra textbooks, hangers and stationery for ₹0.',
      icon: Icons.volunteer_activism_rounded,
      usePrimarySurface: false,
      filterTarget: HomeFilter.free,
    ),
  ];
}

String formatRelativeTime(DateTime dateTime) {
  final diff = DateTime.now().difference(dateTime);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${(diff.inDays / 7).floor()}w ago';
}
