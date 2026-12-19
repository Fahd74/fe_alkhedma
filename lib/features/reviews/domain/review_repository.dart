import '../../../core/network/api_models.dart';
import 'review_models.dart';

abstract interface class ReviewRepository {
  Future<Review> submitReview({
    required String bookingId,
    required int rating,
    required String? comment,
    required String idempotencyKey,
  });

  Future<Review> submitProviderReply({
    required String reviewId,
    required String text,
    required String idempotencyKey,
  });

  Future<PaginatedResponse<Review>> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
  });
}
