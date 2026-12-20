import 'package:flutter_bloc/flutter_bloc.dart';

import '../../reviews/domain/review_models.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import 'discovery_cubit.dart' show discoveryErrorMessage;

enum ProviderDetailsStatus { initial, loading, populated, error }

class ProviderDetailsState {
  const ProviderDetailsState({
    this.status = ProviderDetailsStatus.initial,
    this.details,
    this.reviews = const [],
    this.reviewsNextCursor,
    this.reviewsHasMore = false,
    this.isLoadingMoreReviews = false,
    this.errorMessage,
    this.reviewsErrorMessage,
    this.isStale = false,
    this.lastSyncedAt,
  });

  final ProviderDetailsStatus status;
  final ProviderDetailsData? details;
  final List<Review> reviews;
  final String? reviewsNextCursor;
  final bool reviewsHasMore;
  final bool isLoadingMoreReviews;
  final String? errorMessage;
  final String? reviewsErrorMessage;
  final bool isStale;
  final DateTime? lastSyncedAt;

  ProviderDetailsState copyWith({
    ProviderDetailsStatus? status,
    ProviderDetailsData? details,
    List<Review>? reviews,
    String? reviewsNextCursor,
    bool clearReviewsCursor = false,
    bool? reviewsHasMore,
    bool? isLoadingMoreReviews,
    String? errorMessage,
    bool clearError = false,
    String? reviewsErrorMessage,
    bool clearReviewsError = false,
    bool? isStale,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
  }) {
    return ProviderDetailsState(
      status: status ?? this.status,
      details: details ?? this.details,
      reviews: reviews ?? this.reviews,
      reviewsNextCursor: clearReviewsCursor
          ? null
          : reviewsNextCursor ?? this.reviewsNextCursor,
      reviewsHasMore: reviewsHasMore ?? this.reviewsHasMore,
      isLoadingMoreReviews: isLoadingMoreReviews ?? this.isLoadingMoreReviews,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      reviewsErrorMessage: clearReviewsError
          ? null
          : reviewsErrorMessage ?? this.reviewsErrorMessage,
      isStale: isStale ?? this.isStale,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

class ProviderDetailsCubit extends Cubit<ProviderDetailsState> {
  ProviderDetailsCubit(this._repository, {required this.providerId})
    : super(const ProviderDetailsState());

  final DiscoveryRepository _repository;
  final String providerId;

  Future<void> load({bool forceRefresh = false}) async {
    emit(
      state.copyWith(
        status: ProviderDetailsStatus.loading,
        clearError: true,
        clearReviewsError: true,
      ),
    );
    ProviderDetailsResult? detailsResult;
    DiscoveryReviewsPage? reviewsPage;
    Object? detailsError;
    Object? reviewsError;
    await Future.wait([
      () async {
        try {
          detailsResult = await _repository.getProviderDetails(
            providerId,
            forceRefresh: forceRefresh,
          );
        } catch (error) {
          detailsError = error;
        }
      }(),
      () async {
        try {
          reviewsPage = await _repository.listProviderReviews(
            providerId: providerId,
            forceRefresh: forceRefresh,
          );
        } catch (error) {
          reviewsError = error;
        }
      }(),
    ]);
    if (isClosed) return;
    if (detailsResult == null) {
      emit(
        state.copyWith(
          status: ProviderDetailsStatus.error,
          errorMessage: discoveryErrorMessage(
            detailsError ?? StateError('details unavailable'),
          ),
          reviews: reviewsPage?.items ?? const [],
          reviewsNextCursor: reviewsPage?.nextCursor,
          clearReviewsCursor: reviewsPage?.nextCursor == null,
          reviewsHasMore: reviewsPage?.hasMore ?? false,
          isStale: false,
          clearLastSyncedAt: true,
        ),
      );
      return;
    }
    final syncedAt = detailsResult!.lastSyncedAt ?? reviewsPage?.lastSyncedAt;
    emit(
      state.copyWith(
        status: ProviderDetailsStatus.populated,
        details: detailsResult!.details,
        reviews: reviewsPage?.items ?? const [],
        reviewsNextCursor: reviewsPage?.nextCursor,
        clearReviewsCursor: reviewsPage?.nextCursor == null,
        reviewsHasMore: reviewsPage?.hasMore ?? false,
        reviewsErrorMessage: reviewsError == null
            ? null
            : discoveryErrorMessage(reviewsError!),
        clearReviewsError: reviewsError == null,
        isStale: detailsResult!.isStale || (reviewsPage?.isStale ?? false),
        lastSyncedAt: syncedAt,
        clearLastSyncedAt: syncedAt == null,
        clearError: true,
      ),
    );
  }

  Future<void> loadMoreReviews() async {
    final cursor = state.reviewsNextCursor;
    if (cursor == null || !state.reviewsHasMore || state.isLoadingMoreReviews) {
      return;
    }
    emit(state.copyWith(isLoadingMoreReviews: true, clearReviewsError: true));
    try {
      final page = await _repository.listProviderReviews(
        providerId: providerId,
        cursor: cursor,
      );
      if (isClosed) return;
      final seen = state.reviews.map((review) => review.reviewId).toSet();
      emit(
        state.copyWith(
          reviews: [
            ...state.reviews,
            ...page.items.where((review) => seen.add(review.reviewId)),
          ],
          reviewsNextCursor: page.nextCursor,
          clearReviewsCursor: page.nextCursor == null,
          reviewsHasMore: page.hasMore,
          isLoadingMoreReviews: false,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoadingMoreReviews: false,
          reviewsErrorMessage: discoveryErrorMessage(error),
        ),
      );
    }
  }
}
