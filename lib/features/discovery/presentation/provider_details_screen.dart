import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_radius.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../reviews/domain/review_models.dart';
import '../../reviews/presentation/review_screens.dart';
import '../application/provider_details_cubit.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import 'provider_card.dart';

const _weekdayNamesAr = {
  1: 'الاثنين',
  2: 'الثلاثاء',
  3: 'الأربعاء',
  4: 'الخميس',
  5: 'الجمعة',
  6: 'السبت',
  7: 'الأحد',
};

class ProviderDetailsScreen extends StatefulWidget {
  const ProviderDetailsScreen({
    required this.catalogue,
    required this.repository,
    required this.onRequestService,
    this.isRequestingService = false,
    this.isProviderOwner = false,
    super.key,
  });

  final ReferenceCatalogue catalogue;
  final DiscoveryRepository repository;

  /// Booking handoff with the selected provider's single service.
  final ValueChanged<ProviderDetailsData> onRequestService;
  final bool isRequestingService;
  final bool isProviderOwner;

  @override
  State<ProviderDetailsScreen> createState() => _ProviderDetailsScreenState();
}

class _ProviderDetailsScreenState extends State<ProviderDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProviderDetailsCubit>().load(
          forceRefresh: widget.isProviderOwner,
        );
      }
    });
  }

  String _categoryName(String categoryId) {
    for (final item in widget.catalogue.serviceCategories) {
      if (item.id == categoryId) return item.localizedName;
    }
    return categoryId;
  }

  String _governorateName(ProviderGovernorate governorate) {
    for (final item in widget.catalogue.governorates) {
      if (item.id == governorate.id) return item.localizedName;
    }
    return governorate.name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل مقدم الخدمة')),
      body: BlocBuilder<ProviderDetailsCubit, ProviderDetailsState>(
        builder: (context, state) {
          switch (state.status) {
            case ProviderDetailsStatus.initial:
            case ProviderDetailsStatus.loading:
              return const AppLoadingState(label: 'جارٍ تحميل التفاصيل');
            case ProviderDetailsStatus.error:
              return AppErrorState(
                message: state.errorMessage ?? 'تعذر تحميل التفاصيل.',
                onRetry: () => context.read<ProviderDetailsCubit>().load(
                  forceRefresh: true,
                ),
              );
            case ProviderDetailsStatus.populated:
              final details = state.details!;
              return Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => context
                          .read<ProviderDetailsCubit>()
                          .load(forceRefresh: true),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        children: [
                          if (state.isStale) ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.cloud_off_outlined,
                                  size: 18,
                                  color: AppColors.brandPrimary,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    state.lastSyncedAt == null
                                        ? 'بيانات محفوظة قد لا تكون محدثة'
                                        : 'بيانات محفوظة — آخر مزامنة '
                                              '${formatSyncTime(state.lastSyncedAt!)}',
                                    style: AppTypography.captionRegular
                                        .copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          Center(
                            child: ProviderAvatar(
                              repository: widget.repository,
                              mediaAssetId: details.profilePictureMediaAssetId,
                              radius: 44,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Center(
                            child: Text(
                              details.providerName,
                              style: AppTypography.titleLarge.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Center(
                            child:
                                details.hasReviews &&
                                    details.averageRating != null
                                ? Semantics(
                                    container: true,
                                    label:
                                        'التقييم '
                                        '${details.averageRating!.toStringAsFixed(1)} '
                                        'من 5، ${details.reviewCount} تقييم',
                                    child: ExcludeSemantics(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 18,
                                            color: AppColors.brandPrimary,
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          Text(
                                            '${details.averageRating!.toStringAsFixed(1)}'
                                            ' • ${details.reviewCount} تقييم',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : Text(
                                    'لا مراجعات بعد',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                          ),
                          if (details.yearsOfExperience != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Center(
                              child: Text(
                                formatYearsOfExperience(
                                  details.yearsOfExperience!,
                                ),
                                textAlign: TextAlign.center,
                                style: AppTypography.captionRegular.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'الخدمة والسعر الاسترشادي',
                            style: AppTypography.headingSection.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _categoryName(details.serviceCategoryId),
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: Text(
                                    formatStartingPrice(
                                      details.startingPricePiastres,
                                    ),
                                    textAlign: TextAlign.end,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.brandPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (details.governorates.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'مناطق العمل',
                              style: AppTypography.headingSection.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.xs,
                              children: [
                                for (final governorate in details.governorates)
                                  Chip(
                                    label: Text(_governorateName(governorate)),
                                  ),
                              ],
                            ),
                          ],
                          if (details.workingDays.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'أيام وساعات العمل',
                              style: AppTypography.headingSection.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            for (final day in details.workingDays)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      _weekdayNamesAr[day.weekday] ??
                                          'يوم ${day.weekday}',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        day.periods
                                            .map(
                                              (period) =>
                                                  '${period.startTime} - ${period.endTime}',
                                            )
                                            .join('، '),
                                        textAlign: TextAlign.end,
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          if (details.bio != null &&
                              details.bio!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'نبذة',
                              style: AppTypography.headingSection.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              details.bio!,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'آخر التقييمات',
                            style: AppTypography.headingSection.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ..._buildReviews(context, state),
                        ],
                      ),
                    ),
                  ),
                  if (!widget.isProviderOwner)
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: AppButton(
                          label: 'طلب خدمة',
                          isLoading: widget.isRequestingService,
                          onPressed: widget.isRequestingService
                              ? null
                              : () => widget.onRequestService(details),
                        ),
                      ),
                    ),
                ],
              );
          }
        },
      ),
    );
  }

  List<Widget> _buildReviews(BuildContext context, ProviderDetailsState state) {
    if (state.reviewsErrorMessage != null && state.reviews.isEmpty) {
      return [
        AppErrorState(
          message: state.reviewsErrorMessage!,
          onRetry: () =>
              context.read<ProviderDetailsCubit>().load(forceRefresh: true),
        ),
      ];
    }
    if (state.reviews.isEmpty) {
      return const [
        AppEmptyState(
          title: 'لا توجد تقييمات بعد',
          description: 'لم يقيّم أي عميل مقدم الخدمة حتى الآن.',
        ),
      ];
    }
    return [
      for (final review in state.reviews) ...[
        _ReviewCard(
          review: review,
          canReply: widget.isProviderOwner && !review.hasReply,
          onReply: () async {
            await context.push(
              '/reviews/${Uri.encodeComponent(review.reviewId)}/reply',
              extra: ProviderReplyRouteArgs(
                reviewId: review.reviewId,
                customerName: review.customerDisplayName,
                existingReview: review,
              ),
            );
            if (context.mounted) {
              await context.read<ProviderDetailsCubit>().load(
                forceRefresh: true,
              );
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (state.reviewsErrorMessage != null)
        Text(
          state.reviewsErrorMessage!,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      if (state.isLoadingMoreReviews)
        const Center(child: CircularProgressIndicator())
      else if (state.reviewsHasMore)
        Center(
          child: TextButton(
            onPressed: () =>
                context.read<ProviderDetailsCubit>().loadMoreReviews(),
            child: const Text('تحميل المزيد من التقييمات'),
          ),
        ),
    ];
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.canReply,
    required this.onReply,
  });

  final Review review;
  final bool canReply;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.customerDisplayName,
                  style: AppTypography.bodySmallStrong.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Semantics(
                container: true,
                label: 'التقييم ${review.rating} من 5',
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var star = 1; star <= 5; star++)
                        Icon(
                          star <= review.rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 16,
                          color: AppColors.brandPrimary,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              review.comment!,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (review.reply != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.brandPrimary.withValues(alpha: 0.08),
                borderRadius: AppRadius.mediumBorderRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'رد مقدم الخدمة',
                    style: AppTypography.captionRegular.copyWith(
                      color: AppColors.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    review.reply!.text,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (canReply) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onReply,
                icon: const Icon(Icons.reply_rounded),
                label: const Text('الرد على التقييم'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

