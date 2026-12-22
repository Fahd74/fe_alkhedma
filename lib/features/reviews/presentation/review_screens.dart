import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../booking/domain/booking_models.dart';
import '../application/review_cubit.dart';
import '../domain/review_models.dart';
import '../domain/review_repository.dart';

class CustomerReviewRouteArgs {
  const CustomerReviewRouteArgs({
    required this.bookingId,
    required this.bookingStatus,
    required this.providerName,
    this.existingReview,
  });

  final String bookingId;
  final BookingStatus bookingStatus;
  final String providerName;
  final Review? existingReview;
}

class ProviderReplyRouteArgs {
  const ProviderReplyRouteArgs({
    required this.reviewId,
    required this.customerName,
    this.existingReview,
  });

  final String reviewId;
  final String customerName;
  final Review? existingReview;
}

class CustomerReviewScreen extends StatelessWidget {
  const CustomerReviewScreen({
    required this.repository,
    required this.bookingId,
    required this.bookingStatus,
    required this.providerName,
    this.existingReview,
    super.key,
  });

  final ReviewRepository repository;
  final String bookingId;
  final BookingStatus bookingStatus;
  final String providerName;
  final Review? existingReview;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReviewCubit.customer(
        repository: repository,
        bookingId: bookingId,
        bookingStatus: bookingStatus,
        existingReview: existingReview,
      ),
      child: ReviewFormScreen(
        title: 'تقييم الخدمة',
        partyName: providerName,
        onDismiss: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

class ProviderReplyScreen extends StatelessWidget {
  const ProviderReplyScreen({
    required this.repository,
    required this.reviewId,
    required this.customerName,
    this.existingReview,
    super.key,
  });

  final ReviewRepository repository;
  final String reviewId;
  final String customerName;
  final Review? existingReview;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReviewCubit.providerReply(
        repository: repository,
        reviewId: reviewId,
        existingReview: existingReview,
      ),
      child: ReviewFormScreen(
        title: 'الرد على التقييم',
        partyName: customerName,
        onDismiss: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

class ReviewFormScreen extends StatefulWidget {
  const ReviewFormScreen({
    required this.title,
    required this.partyName,
    required this.onDismiss,
    super.key,
  });

  final String title;
  final String partyName;
  final VoidCallback onDismiss;

  @override
  State<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends State<ReviewFormScreen> {
  late final TextEditingController _commentController;
  late final TextEditingController _replyController;

  @override
  void initState() {
    super.initState();
    final state = context.read<ReviewCubit>().state;
    _commentController = TextEditingController(text: state.comment);
    _replyController = TextEditingController(text: state.replyText);
  }

  @override
  void dispose() {
    _commentController.dispose();
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), centerTitle: true),
      body: BlocBuilder<ReviewCubit, ReviewState>(
        builder: (context, state) {
          if (state.mode == ReviewMode.customer &&
              state.bookingStatus != BookingStatus.completed &&
              !state.isPublished) {
            return const AppErrorState(
              message: 'المراجعة متاحة بعد إتمام الحجز فقط.',
            );
          }
          if (state.isPublished) return _publishedContent(state);
          if (state.alreadyPublished) return _alreadyPublishedContent(state);
          return _formContent(context, state);
        },
      ),
    );
  }

  Widget _formContent(BuildContext context, ReviewState state) {
    final isCustomer = state.mode == ReviewMode.customer;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          isCustomer
              ? 'شاركينا رأيك في الخدمة'
              : 'اكتب ردًا مهذبًا على تقييم العميل',
          textAlign: TextAlign.center,
          style: AppTypography.headingSection,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          widget.partyName,
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (isCustomer) ...[
          Text(
            'التقييم',
            textAlign: TextAlign.right,
            style: AppTypography.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          _StarRating(
            value: state.rating,
            readOnly: state.isSubmitting,
            errorText: state.fieldErrors['rating'],
            onChanged: context.read<ReviewCubit>().selectRating,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _commentController,
            enabled: !state.isSubmitting,
            label: 'التعليق (اختياري)',
            hint: 'اكتبي تعليقًا عن تجربتك',
            minLines: 4,
            maxLines: 6,
            maxLength: 1000,
            errorText: state.fieldErrors['comment'],
            onChanged: context.read<ReviewCubit>().updateComment,
          ),
        ] else
          AppTextField(
            controller: _replyController,
            enabled: !state.isSubmitting,
            label: 'الرد على التقييم',
            hint: 'اكتب ردك هنا',
            minLines: 4,
            maxLines: 6,
            maxLength: 1000,
            errorText: state.fieldErrors['text'],
            onChanged: context.read<ReviewCubit>().updateReplyText,
          ),
        if (state.errorMessage != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            child: Text(
              state.errorMessage!,
              textAlign: TextAlign.center,
              style: AppTypography.captionRegular.copyWith(
                color: AppColors.statusDanger,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: isCustomer ? 'إرسال التقييم' : 'إرسال الرد',
          isLoading: state.isSubmitting,
          onPressed: state.isSubmitting
              ? null
              : context.read<ReviewCubit>().submit,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'لاحقًا',
          variant: AppButtonVariant.secondary,
          onPressed: state.isSubmitting ? null : widget.onDismiss,
        ),
      ],
    );
  }

  Widget _publishedContent(ReviewState state) {
    final review = state.publishedReview!;
    final isCustomer = state.mode == ReviewMode.customer;
    final text = isCustomer ? review.comment : review.reply?.text;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isCustomer ? 'تم نشر تقييمك' : 'تم نشر ردك',
                textAlign: TextAlign.center,
                style: AppTypography.headingSection,
              ),
              const SizedBox(height: AppSpacing.md),
              if (isCustomer) ...[
                _StarRating(value: review.rating, readOnly: true),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                text?.isNotEmpty == true ? text! : 'بدون تعليق',
                textAlign: TextAlign.right,
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'لا يمكن تعديل المحتوى المنشور أو حذفه.',
                textAlign: TextAlign.center,
                style: AppTypography.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'عودة',
                variant: AppButtonVariant.secondary,
                onPressed: widget.onDismiss,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _alreadyPublishedContent(ReviewState state) {
    final isCustomer = state.mode == ReviewMode.customer;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isCustomer ? 'تم التقييم' : 'تم الرد على التقييم',
                textAlign: TextAlign.center,
                style: AppTypography.headingSection,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                state.errorMessage ?? 'تم إرسال هذه المراجعة أو الرد من قبل.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'عودة',
                variant: AppButtonVariant.secondary,
                onPressed: widget.onDismiss,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StarRating extends StatelessWidget {
  const _StarRating({
    required this.value,
    this.onChanged,
    this.errorText,
    this.readOnly = false,
  });

  final int? value;
  final ValueChanged<int>? onChanged;
  final String? errorText;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          container: true,
          label: value == null ? 'لم يتم اختيار تقييم' : 'التقييم $value من 5',
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    key: ValueKey('review-star-$star'),
                    tooltip: 'تقييم $star من 5',
                    onPressed: readOnly ? null : () => onChanged?.call(star),
                    icon: Icon(
                      star <= (value ?? 0)
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.brandPrimary,
                      size: 36,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              errorText!,
              textAlign: TextAlign.center,
              style: AppTypography.captionRegular.copyWith(
                color: AppColors.statusDanger,
              ),
            ),
          ),
      ],
    );
  }
}
