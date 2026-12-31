import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// White "DTU Bazaar" wordmark paired with a simple shopping-bag icon.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final iconSize = compact ? 22.0 : 32.0;
    final textStyle = compact
        ? textTheme.titleMedium?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          )
        : textTheme.headlineMedium?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.shopping_bag_rounded,
          color: AppColors.white,
          size: iconSize,
        ),
        SizedBox(width: compact ? 8 : 10),
        Text(
          'DTU Bazaar',
          style: textStyle,
        ),
      ],
    );
  }
}
