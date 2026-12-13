import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class AppNegotiationItem extends StatelessWidget {
  const AppNegotiationItem({
    required this.sender,
    required this.amount,
    required this.message,
    this.timeLabel = 'أمس 4:10 م',
    this.isCustomerOffer = false,
    super.key,
  });

  final String sender;
  final String amount;
  final String message;
  final String timeLabel;
  final bool isCustomerOffer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.negotiationItemPadding),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: AppRadius.mediumBorderRadius,
        border: Border.all(
          color: isCustomerOffer
              ? AppColors.borderBrandSoft
              : AppColors.borderDefault,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sender,
                  style: AppTypography.bodySmallStrong.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: AppTypography.captionRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  timeLabel,
                  style: AppTypography.captionRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Text(
            amount,
            textDirection: TextDirection.ltr,
            style: AppTypography.priceSmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
