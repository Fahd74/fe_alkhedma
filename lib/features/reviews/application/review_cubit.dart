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

// true = published; false = authoritatively eligible; null = uncertain.
typedef ReviewPublicationCheck = Future<bool?> Function();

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
    this.isDraftLoading = false,
    this.draftLoadFailed = false,
    this.requiresReconciliation = false,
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
  final bool isDraftLoading;
  final bool draftLoadFailed;
  final bool requiresReconciliation;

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
    bool? isDraftLoading,
    bool? draftLoadFailed,
    bool? requiresReconciliation,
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
      isDraftLoading: isDraftLoading ?? this.isDraftLoading,
      draftLoadFailed: draftLoadFailed ?? this.draftLoadFailed,
      requiresReconciliation:
          requiresReconciliation ?? this.requiresReconciliation,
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
    ReviewPublicationCheck? checkPublication,
    bool Function()? isSessionCurrent,
    DateTime Function()? now,
    String? bookingId,
    String? reviewId,
  }) : _repository = repository,
       _draftPersistence = draftPersistence,
       _ownerUid = ownerUid,
       _bookingId = bookingId,
       _reviewId = reviewId,
       _mode = mode,
       _checkPublication = checkPublication,
       _isSessionCurrent = isSessionCurrent ?? (() => true),
       _now = now ?? DateTime.now,
       super(initialState);

  factory ReviewCubit.customer({
    required ReviewRepository repository,
    required String bookingId,
    required BookingStatus bookingStatus,
    Review? existingReview,
    ReviewDraftPersistence? draftPersistence,
    String? ownerUid,
    ReviewPublicationCheck? checkPublication,
    bool Function()? isSessionCurrent,
    DateTime Function()? now,
  }) {
    return ReviewCubit._(
      repository: repository,
      mode: ReviewMode.customer,
      draftPersistence: draftPersistence,
      ownerUid: ownerUid,
      checkPublication: checkPublication,
      isSessionCurrent: isSessionCurrent,
      now: now,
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
    ReviewPublicationCheck? checkPublication,
    bool Function()? isSessionCurrent,
    DateTime Function()? now,
  }) {
    return ReviewCubit._(
      repository: repository,
      mode: ReviewMode.providerReply,
      draftPersistence: draftPersistence,
      ownerUid: ownerUid,
      checkPublication: checkPublication,
      isSessionCurrent: isSessionCurrent,
      now: now,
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
  final ReviewPublicationCheck? _checkPublication;
  final bool Function() _isSessionCurrent;
  final DateTime Function() _now;
  DateTime? _firstAttemptAt;

  bool get _needsReconciliation {
    final attempted = _firstAttemptAt;
    if (attempted == null) return false;
    final age = _now().toUtc().difference(attempted);
    return age.isNegative || age >= const Duration(hours: 24);
  }

  static const _reconcileMessage =
      'انتهت مدة إعادة المحاولة الآمنة. تحقق من حالة الإرسال قبل المحاولة مجددًا.';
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
        state.isPublished ||
        isClosed ||
        state.isDraftLoading ||
        !_isSessionCurrent()) {
      return;
    }
    emit(
      state.copyWith(
        isDraftLoading: true,
        draftLoadFailed: false,
        clearError: true,
      ),
    );
    final revision = _editRevision;
    ReviewDraft? draft;
    try {
      draft = await persistence.load(
        ownerUid: ownerUid,
        targetId: targetId,
        isReply: _mode == ReviewMode.providerReply,
      );
    } catch (_) {
      if (!isClosed && _isSessionCurrent()) {
        emit(
          state.copyWith(
            isDraftLoading: false,
            draftLoadFailed: true,
            errorMessage: 'تعذر تحميل المسودة المحمية. حاول مرة أخرى.',
          ),
        );
      }
      return;
    }
    if (isClosed || !_isSessionCurrent()) return;
    if (draft == null ||
        state.isPublished ||
        state.isSubmitting ||
        revision != _editRevision) {
      emit(state.copyWith(isDraftLoading: false));
      return;
    }

    _draftId = draft.draftId;
    _firstAttemptAt = draft.firstAttemptAt;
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
          isDraftLoading: false,
          requiresReconciliation: _needsReconciliation,
          errorMessage: _needsReconciliation ? _reconcileMessage : null,
        ),
      );
    } else {
      emit(
        state.copyWith(
          replyText: state.replyText.isNotEmpty
              ? state.replyText
              : draft.replyText,
          draftRevision: state.draftRevision + 1,
          isDraftLoading: false,
          requiresReconciliation: _needsReconciliation,
          errorMessage: _needsReconciliation ? _reconcileMessage : null,
        ),
      );
    }
  }

  void selectRating(int value) {
    if (isClosed ||
        !_isSessionCurrent() ||
        state.isDraftLoading ||
        state.draftLoadFailed ||
        state.isSubmitting ||
        _mode != ReviewMode.customer ||
        state.isPublished ||
        state.alreadyPublished ||
        value < 1 ||
        value > 5) {
      return;
    }
    if (_needsReconciliation) {
      emit(
        state.copyWith(
          requiresReconciliation: true,
          errorMessage: _reconcileMessage,
          draftRevision: state.draftRevision + 1,
        ),
      );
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
    if (isClosed ||
        !_isSessionCurrent() ||
        state.isDraftLoading ||
        state.draftLoadFailed ||
        state.isSubmitting ||
        _mode != ReviewMode.customer ||
        state.isPublished ||
        state.alreadyPublished) {
      return;
    }
    if (_needsReconciliation) {
      emit(
        state.copyWith(
          requiresReconciliation: true,
          errorMessage: _reconcileMessage,
          draftRevision: state.draftRevision + 1,
        ),
      );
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
    if (isClosed ||
        !_isSessionCurrent() ||
        state.isDraftLoading ||
        state.draftLoadFailed ||
        state.isSubmitting ||
        _mode != ReviewMode.providerReply ||
        state.isPublished ||
        state.alreadyPublished) {
      return;
    }
    if (_needsReconciliation) {
      emit(
        state.copyWith(
          requiresReconciliation: true,
          errorMessage: _reconcileMessage,
          draftRevision: state.draftRevision + 1,
        ),
      );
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
    if (persistence == null || state.isPublished) return true;
    if (ownerUid == null ||
        ownerUid.isEmpty ||
        targetId == null ||
        targetId.isEmpty) {
      if (!isClosed && _isSessionCurrent())
        emit(state.copyWith(errorMessage: 'تعذر تحديد مالك المسودة.'));
      return false;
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
      firstAttemptAt: _firstAttemptAt,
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
    final next = _draftWrites.then((_) {
      if (!_isSessionCurrent()) throw StateError('Review session changed');
      return write();
    });
    _draftWrites = next.catchError((Object _) {});
    try {
      await next;
      return true;
    } catch (_) {
      if (reportFailure && !isClosed && _isSessionCurrent()) {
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
    if (isClosed ||
        !_isSessionCurrent() ||
        state.isDraftLoading ||
        state.draftLoadFailed ||
        state.isSubmitting ||
        state.isPublished ||
        state.alreadyPublished) {
      return;
    }
    if (_needsReconciliation) {
      await _reconcileExpiredAttempt();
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
    _firstAttemptAt ??= _now().toUtc();
    final saved = await _persistDraft();
    if (isClosed || !_isSessionCurrent()) return;
    if (!saved) {
      emit(state.copyWith(isSubmitting: false));
      return;
    }
    if (_needsReconciliation) {
      emit(
        state.copyWith(
          isSubmitting: false,
          requiresReconciliation: true,
          errorMessage: _reconcileMessage,
        ),
      );
      return;
    }
    try {
      final review = await _repository.submitReview(
        bookingId: _bookingId!,
        rating: state.rating!,
        comment: comment.isEmpty ? null : comment,
        idempotencyKey: idempotencyKey,
      );
      if (!_isSessionCurrent()) return;
      await _deleteDraftIfExists();
      if (isClosed || !_isSessionCurrent()) return;
      _clearIdempotencyState();
      emit(
        state.copyWith(
          isSubmitting: false,
          publishedReview: review,
          clearError: true,
        ),
      );
    } on Object catch (error) {
      if (isClosed || !_isSessionCurrent()) return;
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
    _firstAttemptAt ??= _now().toUtc();
    final saved = await _persistDraft();
    if (isClosed || !_isSessionCurrent()) return;
    if (!saved) {
      emit(state.copyWith(isSubmitting: false));
      return;
    }
    if (_needsReconciliation) {
      emit(
        state.copyWith(
          isSubmitting: false,
          requiresReconciliation: true,
          errorMessage: _reconcileMessage,
        ),
      );
      return;
    }
    try {
      final review = await _repository.submitProviderReply(
        reviewId: _reviewId!,
        text: cleanText,
        idempotencyKey: idempotencyKey,
      );
      if (!_isSessionCurrent()) return;
      await _deleteDraftIfExists();
      if (isClosed || !_isSessionCurrent()) return;
      _clearIdempotencyState();
      emit(
        state.copyWith(
          isSubmitting: false,
          publishedReview: review,
          clearError: true,
        ),
      );
    } on Object catch (error) {
      if (isClosed || !_isSessionCurrent()) return;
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

  Future<void> _reconcileExpiredAttempt() async {
    final check = _checkPublication;
    emit(
      state.copyWith(
        isSubmitting: true,
        requiresReconciliation: true,
        errorMessage: _reconcileMessage,
      ),
    );
    bool? published;
    try {
      if (check != null) published = await check();
    } catch (_) {
      published = null;
    }
    if (isClosed || !_isSessionCurrent()) return;
    if (published == true) {
      // A fresh authoritative read confirmed publication; do not send again.
      await _deleteDraftIfExists();
      if (isClosed || !_isSessionCurrent()) return;
      _clearIdempotencyState();
      emit(
        state.copyWith(
          isSubmitting: false,
          alreadyPublished: true,
          requiresReconciliation: false,
          errorMessage: 'تم التأكد من نشر المحتوى.',
        ),
      );
    } else if (published == false) {
      // Do not issue a command on the reconciliation click. Save the new
      // unsent draft/key before the user explicitly confirms another send.
      final oldKey = _idempotencyKey;
      final oldPayload = _idempotencyPayload;
      final oldAttempt = _firstAttemptAt;
      _clearIdempotencyState();
      final saved = await _persistDraft();
      if (!saved) {
        _idempotencyKey = oldKey;
        _idempotencyPayload = oldPayload;
        _firstAttemptAt = oldAttempt;
      }
      if (isClosed || !_isSessionCurrent()) return;
      emit(
        state.copyWith(
          isSubmitting: false,
          requiresReconciliation: !saved,
          errorMessage: saved
              ? 'لم يتم نشر المحتوى. راجع بياناتك ثم اضغط إرسال للتأكيد.'
              : _reconcileMessage,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage:
              'تعذر التأكد من حالة الإرسال. المسودة محفوظة؛ حاول التحقق مرة أخرى.',
        ),
      );
    }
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
    if (_idempotencyPayload != payload || _idempotencyKey == null) {
      _firstAttemptAt = null;
      _idempotencyPayload = payload;
      _idempotencyKey = RequestOptions.generateIdempotencyKey();
    }
    return _idempotencyKey!;
  }

  void _clearIdempotencyState() {
    _idempotencyKey = null;
    _idempotencyPayload = null;
    _firstAttemptAt = null;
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
