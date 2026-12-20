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

String formatSyncTime(DateTime time) {
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}

String formatYearsOfExperience(int years) {
  const disclaimer = '(مصرح بها ذاتيًا وغير موثقة)';
  if (years <= 0) return 'خبرة أقل من سنة $disclaimer';
  if (years == 1) return 'خبرة سنة واحدة $disclaimer';
  if (years == 2) return 'خبرة سنتين $disclaimer';
  if (years <= 10) return 'خبرة $years سنوات $disclaimer';
  return 'خبرة $years سنة $disclaimer';
}

/// Profile picture with placeholder fallback; a failed or missing picture
/// never breaks the card. Signed URLs are resolved at display time and
/// never persisted.
class ProviderAvatar extends StatefulWidget {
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
  State<ProviderAvatar> createState() => _ProviderAvatarState();
}

class _ProviderAvatarState extends State<ProviderAvatar> {
  Future<Uri?>? _urlFuture;

  @override
  void initState() {
    super.initState();
    _loadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ProviderAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaAssetId != widget.mediaAssetId ||
        oldWidget.repository != widget.repository) {
      _loadIfNeeded();
    }
  }

  void _loadIfNeeded() {
    final assetId = widget.mediaAssetId;
    _urlFuture = assetId == null
        ? null
        : widget.repository.resolveProfilePictureUrl(assetId);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius;
    final placeholder = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brandPrimary.withValues(alpha: 0.12),
      child: Icon(
        Icons.person_outline,
        size: radius,
        color: AppColors.brandPrimary,
      ),
    );
    final urlFuture = _urlFuture;
    if (urlFuture == null) return placeholder;
    return FutureBuilder<Uri?>(
      future: urlFuture,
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
