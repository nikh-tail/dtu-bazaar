import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/tactile_press_wrapper.dart';
import '../models/marketplace_models.dart';

class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.item,
    required this.isSaved,
    required this.onToggleSave,
    required this.onTap,
  });

  final ListingItem item;
  final bool isSaved;
  final VoidCallback onToggleSave;
  final VoidCallback onTap;

  Widget _buildPhoto() {
    if (item.localPreviewPaths.isNotEmpty) {
      return Image.file(
        File(item.localPreviewPaths.first),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _iconFallback(),
      );
    }

    final thumbUrl = item.coverThumbUrl ?? item.coverImageUrl;
    if (thumbUrl != null && thumbUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: thumbUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: AppColors.iconTintNeutral),
        errorWidget: (_, __, ___) => _iconFallback(),
      );
    }

    return _iconFallback();
  }

  Widget _iconFallback() {
    return Center(
      child: Icon(
        item.fallbackIcon,
        size: 40,
        color: item.fallbackAccentColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return TactilePressWrapper(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowSoft,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    margin: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: item.fallbackBgColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildPhoto(),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.isSold
                            ? AppColors.textPrimary
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: item.isSold
                              ? AppColors.textPrimary
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        item.isSold ? 'SOLD' : item.condition,
                        style: textTheme.labelSmall?.copyWith(
                          color: item.isSold
                              ? AppColors.white
                              : AppColors.textPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onToggleSave();
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Icon(
                          isSaved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: isSaved
                              ? AppColors.emerald
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.priceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: item.isFree
                                ? AppColors.emerald
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (item.isNegotiable) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Neg',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.emerald,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.postedAgo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
