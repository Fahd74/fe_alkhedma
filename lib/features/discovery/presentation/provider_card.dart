import 'package:flutter/material.dart';

import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';

String formatStartingPrice(int piastres) {
  final pounds = piastres / 100;
  final text = pounds == pounds.roundToDouble()
      ? pounds.toInt().toString()
      : pounds.toStringAsFixed(2);
  return 'يبدأ من $text ج.م';
}

String formatRating(ProviderCardData card) {
  if (!card.hasReviews || card.averageRating == null) {
    return 'لا مراجعات بعد';
  }
  return '${card.averageRating!.toStringAsFixed(1)} (${card.reviewCount})';
}

/// Profile picture with placeholder fallback; a failed or missing picture
/// never breaks the card. Signed URLs are resolved at display time and
/// never persisted.
class ProviderAvatar extends StatelessWidget {
  const ProviderAvatar({
    required this.repository,
    required this.mediaAssetId,
    this.radius = 28,
    super.key,
  });

  final DiscoveryRepository repository;
  final String? mediaAssetId;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brandPrimary.withValues(alpha: 0.12),
      child: Icon(
        Icons.person_outline,
        size: radius,
        color: AppColors.brandPrimary,
      ),
    );
    if (mediaAssetId == null) return placeholder;
    return FutureBuilder<Uri?>(
      future: repository.resolveProfilePictureUrl(mediaAssetId),
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (url == null) return placeholder;
        return CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.brandPrimary.withValues(alpha: 0.12),
          foregroundImage: NetworkImage(url.toString()),
          onForegroundImageError: (_, _) {},
          child: Icon(
            Icons.person_outline,
            size: radius,
            color: AppColors.brandPrimary,
          ),
        );
      },
    );
  }
}

/// Listing card with exactly the six approved fields: picture, name,
/// service category, starting price, average rating, review count.
class ProviderCard extends StatelessWidget {
  const ProviderCard({
    required this.card,
    required this.categoryName,
    required this.repository,
    this.onTap,
    super.key,
  });

  final ProviderCardData card;
  final String categoryName;
  final DiscoveryRepository repository;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          ProviderAvatar(
            repository: repository,
            mediaAssetId: card.profilePictureMediaAssetId,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.providerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  categoryName,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: AppColors.brandPrimary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      formatRating(card),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            formatStartingPrice(card.startingPricePiastres),
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.brandPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
