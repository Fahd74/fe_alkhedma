import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../../booking/domain/booking_models.dart';
import '../domain/review_models.dart';
import '../domain/review_repository.dart';

enum ReviewMode { customer, providerReply }

class ReviewState {
  const ReviewState({
    required this.mode,
    this.bookingStatus,
    this.rating,
    this.comment = '',
    this.replyText = '',
    this.isSubmitting = false,
    this.publishedReview,
    this.alreadyPublished = false,
    this.errorMessage,
    this.fieldErrors = const {},
  });

  final ReviewMode mode;
  final BookingStatus? bookingStatus;
  final int? rating;
  final String comment;
  final String replyText;
  final bool isSubmitting;
  final Review? publishedReview;

  /// The Backend explicitly reported an existing Review (409
  /// DUPLICATE_REVIEW). The caller
  /// reloads after returning, which hides the entry.
  final bool alreadyPublished;
  final String? errorMessage;
  final Map<String, String> fieldErrors;

  bool get isPublished => publishedReview != null;

  ReviewState copyWith({
    int? rating,
    String? comment,
    String? replyText,
    bool? isSubmitting,
    Review? publishedReview,
    bool? alreadyPublished,
    String? errorMessage,
    bool clearError = false,
    Map<String, String>? fieldErrors,
  }) {
    return ReviewState(
      mode: mode,
      bookingStatus: bookingStatus,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      replyText: replyText ?? this.replyText,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      publishedReview: publishedReview ?? this.publishedReview,
      alreadyPublished: alreadyPublished ?? this.alreadyPublished,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }
}

class ReviewCubit extends Cubit<ReviewState> {
  ReviewCubit.customer({
    required ReviewRepository repository,
    required String bookingId,
    required BookingStatus bookingStatus,
    Review? existingReview,
  }) : _repository = repository,
       _bookingId = bookingId,
       _reviewId = null,
       _mode = ReviewMode.customer,
       super(
         ReviewState(
           mode: ReviewMode.customer,
           bookingStatus: bookingStatus,
           rating: existingReview?.rating,
           comment: existingReview?.comment ?? '',
           publishedReview: existingReview,
         ),
       );

  ReviewCubit.providerReply({
    required ReviewRepository repository,
    required String reviewId,
    Review? existingReview,
  }) : _repository = repository,
       _bookingId = null,
       _reviewId = reviewId,
       _mode = ReviewMode.providerReply,
       super(
         ReviewState(
           mode: ReviewMode.providerReply,
           replyText: existingReview?.reply?.text ?? '',
           publishedReview: existingReview?.hasReply == true
               ? existingReview
               : null,
         ),
       );

  final ReviewRepository _repository;
  final String? _bookingId;
  final String? _reviewId;
  final ReviewMode _mode;
  String? _idempotencyKey;
  String? _idempotencyPayload;

  void selectRating(int value) {
    if (isClosed ||
        state.isSubmitting ||
        _mode != ReviewMode.customer ||
        state.isPublished ||
        state.alreadyPublished ||
        value < 1 ||
        value > 5) {
      return;
    }
    emit(
      state.copyWith(
        rating: value,
        clearError: true,
        fieldErrors: _withoutField(state.fieldErrors, 'rating'),
      ),
    );
  }

  void updateComment(String value) {
    if (isClosed ||
        state.isSubmitting ||
        _mode != ReviewMode.customer ||
        state.isPublished ||
        state.alreadyPublished) {
      return;
    }
    emit(
      state.copyWith(
        comment: value,
        clearError: true,
        fieldErrors: _withoutField(state.fieldErrors, 'comment'),
      ),
    );
  }

  void updateReplyText(String value) {
    if (isClosed ||
        state.isSubmitting ||
        _mode != ReviewMode.providerReply ||
        state.isPublished ||
        state.alreadyPublished) {
      return;
    }
    emit(
      state.copyWith(
        replyText: value,
        clearError: true,
        fieldErrors: _withoutField(state.fieldErrors, 'text'),
      ),
    );
  }

  Future<void> submit() async {
    if (isClosed ||
        state.isSubmitting ||
        state.isPublished ||
        state.alreadyPublished) {
      return;
    }
    if (_mode == ReviewMode.customer) {
      await _submitReview();
    } else {
      await _submitReply();
    }
  }

  Future<void> retry() => submit();

  Future<void> _submitReview() async {
    final errors = <String, String>{};
    if (state.bookingStatus != BookingStatus.completed) {
      emit(
        state.copyWith(
          errorMessage: 'المراجعة متاحة بعد إتمام الحجز فقط.',
          fieldErrors: errors,
        ),
      );
      return;
    }
    if (state.rating == null || state.rating! < 1 || state.rating! > 5) {
      errors['rating'] = 'اختاري تقييمًا من نجمة إلى 5 نجوم.';
    }
    if (state.comment.length > 1000) {
      errors['comment'] = 'التعليق لا يمكن أن يتجاوز 1000 حرف.';
    }
    if (errors.isNotEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'راجعي البيانات المدخلة قبل الإرسال.',
          fieldErrors: errors,
        ),
      );
      return;
    }

    final comment = state.comment.trim();
    final idempotencyPayload = jsonEncode({
      'bookingId': _bookingId,
      'rating': state.rating,
      'comment': comment.isEmpty ? null : comment,
    });
    final idempotencyKey = _keyForPayload(idempotencyPayload);

    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    try {
      final review = await _repository.submitReview(
        bookingId: _bookingId!,
        rating: state.rating!,
        comment: comment.isEmpty ? null : comment,
        idempotencyKey: idempotencyKey,
      );
      if (isClosed) return;
      _clearIdempotencyState();
      emit(state.copyWith(isSubmitting: false, publishedReview: review));
    } on Object catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isSubmitting: false,
          alreadyPublished: _isAlreadyPublished(error),
          errorMessage: _friendlyMessage(error),
          fieldErrors: _fieldErrors(error),
        ),
      );
    }
  }

  Future<void> _submitReply() async {
    final text = state.replyText.trim();
    if (text.isEmpty || text.length > 1000) {
      emit(
        state.copyWith(
          errorMessage: 'اكتبي ردًا من 1 إلى 1000 حرف.',
          fieldErrors: {'text': 'الرد مطلوب ولا يتجاوز 1000 حرف.'},
        ),
      );
      return;
    }

    final cleanText = text;
    final idempotencyPayload = jsonEncode({
      'reviewId': _reviewId,
      'text': cleanText,
    });
    final idempotencyKey = _keyForPayload(idempotencyPayload);

    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    try {
      final review = await _repository.submitProviderReply(
        reviewId: _reviewId!,
        text: cleanText,
        idempotencyKey: idempotencyKey,
      );
      if (isClosed) return;
      _clearIdempotencyState();
      emit(state.copyWith(isSubmitting: false, publishedReview: review));
    } on Object catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isSubmitting: false,
          alreadyPublished: _isAlreadyPublished(error),
          errorMessage: _friendlyMessage(error),
          fieldErrors: _fieldErrors(error),
        ),
      );
    }
  }

  bool _isAlreadyPublished(Object error) {
    if (error is! ApiException || !error.isConflict) return false;
    if (_mode == ReviewMode.customer) {
      // STATE_CONFLICT here can also mean "not Completed yet" or an
      // in-flight duplicate, so only the explicit code is terminal.
      return error.code == 'DUPLICATE_REVIEW';
    }
    // STATE_CONFLICT can also mean the command is still in progress.
    // Keep the reply draft until the server confirms publication.
    return false;
  }

  String _keyForPayload(String payload) {
    if (_idempotencyPayload != payload) {
      _idempotencyPayload = payload;
      _idempotencyKey = RequestOptions.generateIdempotencyKey();
    }
    return _idempotencyKey!;
  }

  void _clearIdempotencyState() {
    _idempotencyKey = null;
    _idempotencyPayload = null;
  }

  Map<String, String> _fieldErrors(Object error) {
    if (error is! ApiException || error.fieldErrors == null) return const {};
    return {
      for (final entry in error.fieldErrors!.entries)
        entry.key: _firstError(entry.value),
    };
  }

  String _friendlyMessage(Object error) {
    if (error is ApiException) {
      if (error.isUnauthorized) return 'انتهت الجلسة. سجّلي الدخول مرة أخرى.';
      if (error.isForbidden) return 'هذا الحساب غير مسموح له بهذا الإجراء.';
      if (error.isConflict) {
        if (_isAlreadyPublished(error)) {
          return 'تم إرسال هذه المراجعة أو الرد من قبل.';
        }
        return 'تعذر تأكيد الإرسال بسبب تعارض. راجع الحالة الحالية قبل المحاولة مجددًا.';
      }
      return error.message.isNotEmpty ? error.message : 'تعذر إتمام الطلب.';
    }
    return 'تعذر إتمام الطلب. حاولي مرة أخرى.';
  }

  String _firstError(Object? value) {
    if (value is List && value.isNotEmpty && value.first is String) {
      return value.first as String;
    }
    if (value is String) return value;
    return 'البيانات المدخلة غير صحيحة.';
  }

  Map<String, String> _withoutField(Map<String, String> fields, String field) =>
      {
        for (final entry in fields.entries)
          if (entry.key != field) entry.key: entry.value,
      };
}
