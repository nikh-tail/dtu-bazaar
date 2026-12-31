import 'package:flutter/material.dart';

enum HomeFilter {
  under500('Under ₹500'),
  free('Free'),
  negotiable('Negotiable'),
  justListed('Just listed');

  const HomeFilter(this.label);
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

/// Public campus listing model.
/// Intentionally excludes seller gender, hostel, email, and phone.
class ListingItem {
  const ListingItem({
    required this.id,
    required this.title,
    required this.priceInr,
    required this.isNegotiable,
    required this.condition,
    required this.categoryId,
    required this.postedAgo,
    required this.sellerFirstName,
    required this.isJustListed,
    required this.photoIcon,
    required this.photoBgColor,
    required this.photoAccentColor,
    this.description =
        'Well-kept campus item available for quick handoff inside DTU.',
    this.meetupSpot = 'Main Gate',
    this.photoPaths = const [],
    this.isOwnedByMe = false,
    this.isSold = false,
  });

  final String id;
  final String title;
  final int priceInr;
  final bool isNegotiable;
  final String condition;
  final String categoryId;
  final String postedAgo;
  final String sellerFirstName;
  final bool isJustListed;
  final IconData photoIcon;
  final Color photoBgColor;
  final Color photoAccentColor;
  final String description;
  final String meetupSpot;
  final List<String> photoPaths;
  final bool isOwnedByMe;
  final bool isSold;

  bool get isFree => priceInr == 0;
  String get priceLabel => isFree ? 'Free' : '₹$priceInr';
  int get photoCount => photoPaths.isNotEmpty ? photoPaths.length : 1;

  String get sellerInitials {
    final trimmed = sellerFirstName.trim();
    if (trimmed.isEmpty) return 'DS';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  ListingItem copyWith({
    bool? isSold,
  }) {
    return ListingItem(
      id: id,
      title: title,
      priceInr: priceInr,
      isNegotiable: isNegotiable,
      condition: condition,
      categoryId: categoryId,
      postedAgo: postedAgo,
      sellerFirstName: sellerFirstName,
      isJustListed: isJustListed,
      photoIcon: photoIcon,
      photoBgColor: photoBgColor,
      photoAccentColor: photoAccentColor,
      description: description,
      meetupSpot: meetupSpot,
      photoPaths: photoPaths,
      isOwnedByMe: isOwnedByMe,
      isSold: isSold ?? this.isSold,
    );
  }
}

/// Public "Wanted" request model.
/// Intentionally excludes requester gender, hostel, email, and phone.
class WantedItem {
  const WantedItem({
    required this.id,
    required this.title,
    required this.budgetLabel,
    required this.categoryLabel,
    required this.postedAgo,
    required this.requesterFirstName,
    required this.note,
  });

  final String id;
  final String title;
  final String budgetLabel;
  final String categoryLabel;
  final String postedAgo;
  final String requesterFirstName;
  final String note;
}

class PromoBanner {
  const PromoBanner({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.icon,
    required this.usePrimarySurface,
    this.filterTarget,
  });

  final String id;
  final String eyebrow;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final IconData icon;
  final bool usePrimarySurface;
  final HomeFilter? filterTarget;
}
