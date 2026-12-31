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

  bool get isFree => priceInr == 0;
  String get priceLabel => isFree ? 'Free' : '₹$priceInr';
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
