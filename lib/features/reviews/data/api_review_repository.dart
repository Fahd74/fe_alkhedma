import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/review_models.dart';
import '../domain/review_repository.dart';

class ApiReviewRepository implements ReviewRepository {
  const ApiReviewRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Review> submitReview({
    required String bookingId,
    required int rating,
    required String? comment,
    required String idempotencyKey,
  }) async {
    _requireId(bookingId, 'bookingId');
    if (rating < 1 || rating > 5) {
      throw ArgumentError.value(rating, 'rating', 'Must be between 1 and 5.');
    }
    final cleanComment = comment?.trim();
    if (cleanComment != null && cleanComment.length > 1000) {
      throw ArgumentError.value(
        comment,
        'comment',
        'Must not exceed 1000 characters.',
      );
    }

    final response = await _apiClient.post(
      '/api/v1/bookings/${Uri.encodeComponent(bookingId)}/review',
      body: {
        'rating': rating,
        if (cleanComment != null && cleanComment.isNotEmpty)
          'comment': cleanComment,
      },
      options: RequestOptions(idempotencyKey: idempotencyKey),
    );
    return _reviewFromResponse(response);
  }

  @override
  Future<Review> submitProviderReply({
    required String reviewId,
    required String text,
    required String idempotencyKey,
  }) async {
    _requireId(reviewId, 'reviewId');
    final cleanText = text.trim();
    if (cleanText.isEmpty || cleanText.length > 1000) {
      throw ArgumentError.value(
        text,
        'text',
        'Must contain 1 to 1000 characters.',
      );
    }

    final response = await _apiClient.post(
      '/api/v1/reviews/${Uri.encodeComponent(reviewId)}/reply',
      body: {'text': cleanText},
      options: RequestOptions(idempotencyKey: idempotencyKey),
    );
    return _reviewFromResponse(response);
  }

  @override
  Future<PaginatedResponse<Review>> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
  }) async {
    _requireId(providerId, 'providerId');
    final response = await _apiClient.get(
      '/api/v1/providers/${Uri.encodeComponent(providerId)}/reviews',
      options: RequestOptions(
        queryParameters: {
          'limit': limit,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
      ),
    );
    if (response is! Map) {
      throw const FormatException('Review list response is invalid.');
    }
    return PaginatedResponse<Review>.fromJson(
      Map<String, dynamic>.from(response),
      Review.fromJson,
    );
  }

  Review _reviewFromResponse(Object? response) {
    if (response is! Map || response['data'] is! Map) {
      throw const FormatException('Review response is invalid.');
    }
    return Review.fromJson(Map<String, dynamic>.from(response['data'] as Map));
  }

  void _requireId(String value, String name) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, name, 'Must not be empty.');
    }
  }
}
