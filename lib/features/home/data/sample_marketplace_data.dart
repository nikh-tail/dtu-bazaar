import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/marketplace_models.dart';

/// Single source of truth for local sample marketplace data (UI only).
abstract final class SampleMarketplaceData {
  static const List<PromoBanner> banners = [
    PromoBanner(
      id: 'b1',
      eyebrow: 'End-sem swap',
      title: 'Pass on your books & lab gear',
      subtitle: 'List in seconds and meet safely inside DTU campus.',
      ctaLabel: 'See fresh',
      icon: Icons.auto_stories_rounded,
      usePrimarySurface: false,
      filterTarget: HomeFilter.justListed,
    ),
    PromoBanner(
      id: 'b2',
      eyebrow: 'Budget picks',
      title: 'Student deals under ₹500',
      subtitle: 'Notes, drafters, kettles and everyday essentials.',
      ctaLabel: 'Browse deals',
      icon: Icons.local_offer_rounded,
      usePrimarySurface: true,
      filterTarget: HomeFilter.under500,
    ),
    PromoBanner(
      id: 'b3',
      eyebrow: 'Giveaway corner',
      title: 'Free items from seniors',
      subtitle: 'Claim extra textbooks, hangers and stationery for ₹0.',
      ctaLabel: 'View free',
      icon: Icons.volunteer_activism_rounded,
      usePrimarySurface: false,
      filterTarget: HomeFilter.free,
    ),
  ];

  static const List<MarketplaceCategory> categories = [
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

  static MarketplaceCategory? categoryById(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  static const List<ListingItem> listings = [
    ListingItem(
      id: 'l1',
      title: 'Casio FX-991EX Scientific Calculator',
      priceInr: 750,
      isNegotiable: true,
      condition: 'Like new',
      categoryId: 'electronics',
      postedAgo: '12m ago',
      sellerFirstName: 'Aarav',
      isJustListed: true,
      photoIcon: Icons.calculate_rounded,
      photoBgColor: AppColors.emeraldSoft,
      photoAccentColor: AppColors.emerald,
      meetupSpot: 'Library',
      description:
          'Used for two semesters only. All keys, solar panel, and display work perfectly. Includes the original slide-on protective cover. Happy to let you test calculations before buying.',
    ),
    ListingItem(
      id: 'l2',
      title: 'Engineering Drawing Mini Drafter',
      priceInr: 320,
      isNegotiable: false,
      condition: 'Good',
      categoryId: 'lab',
      postedAgo: '38m ago',
      sellerFirstName: 'Riya',
      isJustListed: true,
      photoIcon: Icons.square_foot_rounded,
      photoBgColor: AppColors.iconTintNeutral,
      photoAccentColor: AppColors.deepEmerald,
      meetupSpot: 'Canteen',
      description:
          'Standard stainless steel mini drafter with tight clamps and clear markings. Ideal for 1st-year engineering drawing labs. Comes with carry pouch.',
    ),
    ListingItem(
      id: 'l3',
      title: 'CLRS Algorithms (3rd Edition)',
      priceInr: 450,
      isNegotiable: true,
      condition: 'Good',
      categoryId: 'books',
      postedAgo: '1h ago',
      sellerFirstName: 'Kabir',
      isJustListed: true,
      photoIcon: Icons.menu_book_rounded,
      photoBgColor: AppColors.emeraldSoft,
      photoAccentColor: AppColors.deepEmerald,
      meetupSpot: 'Library',
      description:
          'Introduction to Algorithms by Cormen et al. Clean pages with no missing sheets and very light pencil underlining in the first two chapters. Great for DSA & placement prep.',
    ),
    ListingItem(
      id: 'l4',
      title: 'Hero Sprint Campus Cycle (26T)',
      priceInr: 3400,
      isNegotiable: true,
      condition: 'Used',
      categoryId: 'cycles',
      postedAgo: '2h ago',
      sellerFirstName: 'Vihaan',
      isJustListed: false,
      photoIcon: Icons.pedal_bike_rounded,
      photoBgColor: AppColors.iconTintNeutral,
      photoAccentColor: AppColors.emerald,
      meetupSpot: 'Sports Complex',
      description:
          'Reliable daily campus commute cycle. Brakes and chain were serviced last month, tyres hold air well, includes a sturdy cable lock and bell.',
    ),
    ListingItem(
      id: 'l5',
      title: '1st Year Physics Handwritten Notes',
      priceInr: 0,
      isNegotiable: false,
      condition: 'Good',
      categoryId: 'books',
      postedAgo: '3h ago',
      sellerFirstName: 'Ananya',
      isJustListed: false,
      photoIcon: Icons.description_rounded,
      photoBgColor: AppColors.emeraldSoft,
      photoAccentColor: AppColors.emerald,
      meetupSpot: 'Main Gate',
      description:
          'Complete semester handwritten notes covering optics, quantum mechanics, and electromagnetism plus solved previous year questions. Giving away free to a junior.',
    ),
    ListingItem(
      id: 'l6',
      title: 'Study Desk Lamp (Warm LED)',
      priceInr: 380,
      isNegotiable: true,
      condition: 'Like new',
      categoryId: 'hostel',
      postedAgo: '4h ago',
      sellerFirstName: 'Ishaan',
      isJustListed: false,
      photoIcon: Icons.lightbulb_outline_rounded,
      photoBgColor: AppColors.iconTintNeutral,
      photoAccentColor: AppColors.deepEmerald,
      meetupSpot: 'Canteen',
      description:
          'Rechargeable LED study lamp with 3 brightness levels and flexible neck. Barely used, battery lasts through long late-night study sessions.',
    ),
    ListingItem(
      id: 'l7',
      title: 'White Cotton Lab Coat (Size M)',
      priceInr: 180,
      isNegotiable: false,
      condition: 'Good',
      categoryId: 'lab',
      postedAgo: '6h ago',
      sellerFirstName: 'Meera',
      isJustListed: false,
      photoIcon: Icons.science_rounded,
      photoBgColor: AppColors.emeraldSoft,
      photoAccentColor: AppColors.emerald,
      meetupSpot: 'Main Gate',
      description:
          'Clean white cotton lab coat with front pockets, freshly washed and ironed. Size M fits comfortably over t-shirts and shirts.',
    ),
    ListingItem(
      id: 'l8',
      title: 'DTU Hoodie – Olive Green (L)',
      priceInr: 490,
      isNegotiable: true,
      condition: 'Like new',
      categoryId: 'fashion',
      postedAgo: '1d ago',
      sellerFirstName: 'Dev',
      isJustListed: false,
      photoIcon: Icons.checkroom_rounded,
      photoBgColor: AppColors.iconTintNeutral,
      photoAccentColor: AppColors.deepEmerald,
      meetupSpot: 'Sports Complex',
      description:
          'Warm fleece-lined hoodie bought during winter fest. Worn only twice, zero fading or loose threads.',
    ),
  ];

  static const List<WantedItem> wanted = [
    WantedItem(
      id: 'w1',
      title: 'Second-hand Bluetooth Earbuds',
      budgetLabel: 'Budget ₹800',
      categoryLabel: 'Electronics',
      postedAgo: '25m ago',
      requesterFirstName: 'Sahil',
      note: 'Working mic preferred for online labs.',
    ),
    WantedItem(
      id: 'w2',
      title: 'BS Grewal Higher Engineering Math',
      budgetLabel: 'Budget ₹350',
      categoryLabel: 'Books & Notes',
      postedAgo: '2h ago',
      requesterFirstName: 'Priya',
      note: 'Latest edition preferred, light pencil marks ok.',
    ),
    WantedItem(
      id: 'w3',
      title: 'Electric Kettle (1.5L)',
      budgetLabel: 'Budget ₹450',
      categoryLabel: 'Hostel Essentials',
      postedAgo: '5h ago',
      requesterFirstName: 'Rohan',
      note: 'Need before exams week starts.',
    ),
    WantedItem(
      id: 'w4',
      title: 'Foldable Badminton Racket Set',
      budgetLabel: 'Budget ₹600',
      categoryLabel: 'Fashion & Others',
      postedAgo: '1d ago',
      requesterFirstName: 'Tanvi',
      note: 'Even single racket works.',
    ),
  ];
}
