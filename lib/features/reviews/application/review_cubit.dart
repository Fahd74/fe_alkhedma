import 'dart:convert';
// ignore_for_file: prefer_initializing_formals

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../../booking/domain/booking_models.dart';
import '../data/review_draft_persistence.dart';
import '../domain/review_draft.dart';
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
    this.draftRevision = 0,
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
  final int draftRevision;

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
    int? draftRevision,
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
      draftRevision: draftRevision ?? this.draftRevision,
    );
  }
}

class ReviewCubit extends Cubit<ReviewState> {
  ReviewCubit._({
    required ReviewRepository repository,
    required ReviewMode mode,
    required ReviewState initialState,
    ReviewDraftPersistence? draftPersistence,
    String? ownerUid,
    String? bookingId,
    String? reviewId,
  }) : _repository = repository,
       _draftPersistence = draftPersistence,
       _ownerUid = ownerUid,
       _bookingId = bookingId,
       _reviewId = reviewId,
       _mode = mode,
       super(initialState);

  factory ReviewCubit.customer({
    required ReviewRepository repository,
    required String bookingId,
    required BookingStatus bookingStatus,
    Review? existingReview,
    ReviewDraftPersistence? draftPersistence,
    String? ownerUid,
  }) {
    return ReviewCubit._(
      repository: repository,
      mode: ReviewMode.customer,
      draftPersistence: draftPersistence,
      ownerUid: ownerUid,
      bookingId: bookingId,
      initialState: ReviewState(
        mode: ReviewMode.customer,
        bookingStatus: bookingStatus,
        rating: existingReview?.rating,
        comment: existingReview?.comment ?? '',
        publishedReview: existingReview,
      ),
    );
  }

  factory ReviewCubit.providerReply({
    required ReviewRepository repository,
    required String reviewId,
    Review? existingReview,
    ReviewDraftPersistence? draftPersistence,
    String? ownerUid,
  }) {
    return ReviewCubit._(
      repository: repository,
      mode: ReviewMode.providerReply,
      draftPersistence: draftPersistence,
      ownerUid: ownerUid,
      reviewId: reviewId,
      initialState: ReviewState(
        mode: ReviewMode.providerReply,
        replyText: existingReview?.reply?.text ?? '',
        publishedReview: existingReview?.hasReply == true
            ? existingReview
            : null,
      ),
    );
  }

  final ReviewRepository _repository;
  final ReviewDraftPersistence? _draftPersistence;
  final String? _ownerUid;
  final String? _bookingId;
  final String? _reviewId;
  final ReviewMode _mode;
  String? _draftId;
  String? _idempotencyKey;
  String? _idempotencyPayload;
  Future<void> _draftWrites = Future<void>.value();
  int _editRevision = 0;

  String? get _targetId =>
      _mode == ReviewMode.customer ? _bookingId : _reviewId;

  Future<void> loadDraft() async {
    final persistence = _draftPersistence;
    final ownerUid = _ownerUid;
    final targetId = _targetId;
    if (persistence == null ||
        ownerUid == null ||
        ownerUid.isEmpty ||
        targetId == null ||
        targetId.isEmpty ||
        state.isPublished) {
      return;
    }

    final revision = _editRevision;
    final draft = await persistence.load(
      ownerUid: ownerUid,
      targetId: targetId,
      isReply: _mode == ReviewMode.providerReply,
    );
    if (draft == null ||
        isClosed ||
        state.isPublished ||
        state.isSubmitting ||
        revision != _editRevision) {
      return;
    }

    _draftId = draft.draftId;
    _idempotencyKey = draft.idempotencyKey;
    _idempotencyPayload = _mode == ReviewMode.customer
        ? _reviewPayload(draft.rating, draft.comment)
        : _replyPayload(draft.replyText);

    if (_mode == ReviewMode.customer) {
      emit(
        state.copyWith(
          rating: state.rating ?? draft.rating,
          comment: state.comment.isNotEmpty ? state.comment : draft.comment,
          draftRevision: state.draftRevision + 1,
        ),
      );
    } else {
      emit(
        state.copyWith(
          replyText: state.replyText.isNotEmpty
              ? state.replyText
              : draft.replyText,
          draftRevision: state.draftRevision + 1,
        ),
      );
    }
  }

  void selectRating(int value) {
    if (_mode != ReviewMode.customer ||
        state.isPublished ||
        state.alreadyPublished ||
        state.isSubmitting ||
        value < 1 ||
        value > 5) {
      return;
    }
    _editRevision++;
    emit(
      state.copyWith(
        rating: value,
        clearError: true,
        fieldErrors: _withoutField(state.fieldErrors, 'rating'),
      ),
    );
    _persistDraft();
  }

  void updateComment(String value) {
    if (_mode != ReviewMode.customer ||
        state.isPublished ||
        state.alreadyPublished ||
        state.isSubmitting) {
      return;
    }
    _editRevision++;
    emit(
      state.copyWith(
        comment: value,
        clearError: true,
        fieldErrors: _withoutField(state.fieldErrors, 'comment'),
      ),
    );
    _persistDraft();
  }

  void updateReplyText(String value) {
    if (_mode != ReviewMode.providerReply ||
        state.isPublished ||
        state.alreadyPublished ||
        state.isSubmitting) {
      return;
    }
    _editRevision++;
    emit(
      state.copyWith(
        replyText: value,
        clearError: true,
        fieldErrors: _withoutField(state.fieldErrors, 'text'),
      ),
    );
    _persistDraft();
  }

  Future<bool> _persistDraft() async {
    final persistence = _draftPersistence;
    final ownerUid = _ownerUid;
    final targetId = _targetId;
    if (persistence == null ||
        ownerUid == null ||
        ownerUid.isEmpty ||
        targetId == null ||
        targetId.isEmpty ||
        state.isPublished) {
      return true;
    }

    final isReply = _mode == ReviewMode.providerReply;
    final hasContent = isReply
        ? state.replyText.trim().isNotEmpty
        : (state.rating != null || state.comment.trim().isNotEmpty);

    if (!hasContent) {
      if (_draftId != null) {
        final draftId = _draftId!;
        _draftId = null;
        _clearIdempotencyState();
        return _queueDraftWrite(
          () => persistence.delete(ownerUid: ownerUid, draftId: draftId),
        );
      }
      return true;
    }

    _draftId ??= 'review_${isReply ? 'reply' : 'submit'}_$targetId';
    final payload = isReply
        ? _replyPayload(state.replyText)
        : _reviewPayload(state.rating, state.comment);
    final key = _keyForPayload(payload);
    final draft = ReviewDraft(
      draftId: _draftId!,
      rating: state.rating,
      comment: state.comment,
      replyText: state.replyText,
      idempotencyKey: key,
    );
    return _queueDraftWrite(
      () => persistence.save(
        ownerUid: ownerUid,
        targetId: targetId,
        isReply: isReply,
        draft: draft,
      ),
    );
  }

  Future<bool> _queueDraftWrite(
    Future<void> Function() write, {
    bool reportFailure = true,
  }) async {
    final next = _draftWrites.then((_) => write());
    _draftWrites = next.catchError((Object _) {});
    try {
      await next;
      return true;
    } catch (_) {
      if (reportFailure && !isClosed) {
        emit(state.copyWith(errorMessage: 'تعذر حفظ المسودة محليًا.'));
      }
      return false;
    }
  }

  String _reviewPayload(int? rating, String comment) => jsonEncode({
    'bookingId': _bookingId,
    'rating': rating,
    'comment': comment.trim().isEmpty ? null : comment.trim(),
  });

  String _replyPayload(String text) =>
      jsonEncode({'reviewId': _reviewId, 'text': text.trim()});

  Future<void> submit() async {
    if (state.isSubmitting || state.isPublished || state.alreadyPublished) {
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
    final idempotencyPayload = _reviewPayload(state.rating, comment);
    final idempotencyKey = _keyForPayload(idempotencyPayload);

    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    if (!await _persistDraft()) {
      emit(state.copyWith(isSubmitting: false));
      return;
    }
    try {
      final review = await _repository.submitReview(
        bookingId: _bookingId!,
        rating: state.rating!,
        comment: comment.isEmpty ? null : comment,
        idempotencyKey: idempotencyKey,
      );
      await _deleteDraftIfExists();
      _clearIdempotencyState();
      emit(
        state.copyWith(
          isSubmitting: false,
          publishedReview: review,
          clearError: true,
        ),
      );
    } on Object catch (error) {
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
    final idempotencyPayload = _replyPayload(cleanText);
    final idempotencyKey = _keyForPayload(idempotencyPayload);

    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    if (!await _persistDraft()) {
      emit(state.copyWith(isSubmitting: false));
      return;
    }
    try {
      final review = await _repository.submitProviderReply(
        reviewId: _reviewId!,
        text: cleanText,
        idempotencyKey: idempotencyKey,
      );
      await _deleteDraftIfExists();
      _clearIdempotencyState();
      emit(
        state.copyWith(
          isSubmitting: false,
          publishedReview: review,
          clearError: true,
        ),
      );
    } on Object catch (error) {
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

  Future<void> _deleteDraftIfExists() async {
    final persistence = _draftPersistence;
    final ownerUid = _ownerUid;
    final draftId = _draftId;
    if (persistence == null ||
        ownerUid == null ||
        ownerUid.isEmpty ||
        draftId == null) {
      return;
    }
    final deleted = await _queueDraftWrite(
      () => persistence.delete(ownerUid: ownerUid, draftId: draftId),
      reportFailure: false,
    );
    if (deleted) _draftId = null;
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
